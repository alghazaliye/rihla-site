package com.aistudio.rihla.v2k9mx.data

import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext
import okhttp3.HttpUrl.Companion.toHttpUrlOrNull
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import org.json.JSONArray
import org.json.JSONObject
import java.io.IOException
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.TimeUnit

class HayyaApiClient(private val sessionStore: SessionStore) {
    companion object {
        const val API_BASE_URL = "https://hayyansaffer.mihosting.site/api/v1/"
        const val SITE_ROOT = "https://hayyansaffer.mihosting.site/"
        private val JSON_MEDIA = "application/json; charset=utf-8".toMediaType()
        private val sharedCookieMap = ConcurrentHashMap<String, String>()
        private val cookieMutex = Mutex()
        private val csrfRegex = Regex(""""csrf_token"\s*:\s*"([^"]+)"""")
        @Volatile
        private var cookiesLoaded = false

        private fun isSafeForCsrfRetry(method: String, route: String): Boolean {
            val upper = method.uppercase()
            if (upper == "GET" || upper == "HEAD") return true
            val norm = route.trim().trimStart('/').lowercase()
            if (norm == "bookings") return false
            if (norm.contains("/payments/")) return false
            return true
        }

        private fun jsonBool(obj: JSONObject, key: String, default: Boolean): Boolean {
            if (!obj.has(key) || obj.isNull(key)) return default
            return when (val v = obj.opt(key)) {
                is Boolean -> v
                is Number -> v.toInt() != 0
                is String -> when (v.trim().lowercase()) {
                    "1", "true", "yes", "on" -> true
                    "0", "false", "no", "off", "" -> false
                    else -> default
                }
                else -> default
            }
        }
    }

    private val client = OkHttpClient.Builder()
        .connectTimeout(25, TimeUnit.SECONDS)
        .readTimeout(25, TimeUnit.SECONDS)
        .writeTimeout(25, TimeUnit.SECONDS)
        .build()

    private suspend fun ensureCookiesLoaded() {
        if (cookiesLoaded) return
        cookieMutex.withLock {
            if (cookiesLoaded) return
            val saved = sessionStore.getCookieHeader()
            if (saved.isNotBlank()) {
                saved.split(";").forEach { part ->
                    val idx = part.indexOf('=')
                    if (idx > 0) {
                        sharedCookieMap[part.substring(0, idx).trim()] = part.substring(idx + 1).trim()
                    }
                }
            }
            cookiesLoaded = true
        }
    }

    private suspend fun persistCookies(setCookieHeaders: List<String>) {
        if (setCookieHeaders.isEmpty()) return
        cookieMutex.withLock {
            for (raw in setCookieHeaders) {
                val pair = raw.substringBefore(';').trim()
                val idx = pair.indexOf('=')
                if (idx > 0) {
                    val name = pair.substring(0, idx).trim()
                    val value = pair.substring(idx + 1).trim()
                    if (value.isEmpty() || value == "deleted") {
                        sharedCookieMap.remove(name)
                    } else {
                        sharedCookieMap[name] = value
                    }
                }
            }
            val serialized = sharedCookieMap.entries.joinToString("; ") { "${it.key}=${it.value}" }
            sessionStore.saveCookieHeader(serialized)
        }
    }

    private suspend fun clearCookies() {
        cookieMutex.withLock {
            sharedCookieMap.clear()
        }
    }

    private suspend fun captureAuthTokens(
        headerCsrf: String?,
        rawBody: String,
        json: JSONObject
    ) {
        val dataObj = json.optJSONObject("data")
        val newCsrf = headerCsrf?.trim().orEmpty()
            .ifBlank { dataObj?.optString("csrf_token").orEmpty().trim() }
            .ifBlank { json.optString("csrf_token").trim() }
            .ifBlank { csrfRegex.find(rawBody)?.groupValues?.getOrNull(1)?.trim().orEmpty() }
        if (newCsrf.isNotBlank()) {
            sessionStore.saveCsrfToken(newCsrf)
        }
        val newToken = dataObj?.optString("token").orEmpty().trim()
            .ifBlank { dataObj?.optString("access_token").orEmpty().trim() }
            .ifBlank { json.optString("token").trim() }
            .ifBlank { json.optString("access_token").trim() }
        if (newToken.isNotBlank()) {
            sessionStore.saveBearerToken(newToken)
        }
    }

    private suspend fun execute(
        method: String,
        route: String,
        query: Map<String, String> = emptyMap(),
        body: JSONObject? = null,
        csrfRetried: Boolean = false
    ): ApiResult<Pair<Int, JSONObject>> = withContext(Dispatchers.IO) {
        try {
            ensureCookiesLoaded()
            val baseUrl = "${API_BASE_URL}index.php".toHttpUrlOrNull()
                ?: return@withContext ApiResult.Failure("رابط الخادم غير صالح.")
            val urlBuilder = baseUrl.newBuilder().addQueryParameter("route", route)
            query.forEach { (k, v) -> if (v.isNotBlank()) urlBuilder.addQueryParameter(k, v) }

            val requestBuilder = Request.Builder()
                .url(urlBuilder.build())
                .header("Accept", "application/json")
                .header("Accept-Language", "ar")
                .header("X-Device-Id", sessionStore.getOrCreateDeviceId())

            val bearer = sessionStore.getBearerToken()
            if (bearer.isNotBlank()) {
                requestBuilder.header("Authorization", "Bearer $bearer")
            }
            var csrf = sessionStore.getCsrfToken()
            if (method != "GET" && method != "HEAD" && csrf.isBlank() && route != "health" && !csrfRetried) {
                // Ensure PHP session cookie and CSRF token exist before mutating auth requests.
                execute(method = "GET", route = "health", csrfRetried = true)
                csrf = sessionStore.getCsrfToken()
            }
            if (csrf.isNotBlank() && method != "GET" && method != "HEAD") {
                requestBuilder.header("X-CSRF-Token", csrf)
            }
            if (sharedCookieMap.isNotEmpty()) {
                requestBuilder.header(
                    "Cookie",
                    sharedCookieMap.entries.joinToString("; ") { "${it.key}=${it.value}" }
                )
            }

            when (method) {
                "POST" -> requestBuilder.post((body?.toString() ?: "{}").toRequestBody(JSON_MEDIA))
                "PUT" -> requestBuilder.put((body?.toString() ?: "{}").toRequestBody(JSON_MEDIA))
                "DELETE" -> requestBuilder.delete((body?.toString() ?: "{}").toRequestBody(JSON_MEDIA))
                else -> requestBuilder.get()
            }

            client.newCall(requestBuilder.build()).execute().use { response ->
                persistCookies(response.headers("Set-Cookie"))
                val raw = response.body?.string().orEmpty().trim()
                val contentType = response.header("Content-Type").orEmpty().lowercase()
                if (contentType.contains("text/html") && (
                        raw.contains("Security Check Required", ignoreCase = true) ||
                            raw.contains("405 Not Allowed", ignoreCase = true) ||
                            raw.contains("nginx", ignoreCase = true)
                        )
                ) {
                    return@withContext ApiResult.Failure(
                        "يخضع الاتصال حاليًا للتحقق الأمني من الاستضافة. يرجى الانتظار قليلًا ثم إعادة المحاولة.",
                        "WAF_CHALLENGE",
                        response.code
                    )
                }

                val json = if (raw.startsWith("{")) {
                    JSONObject(raw)
                } else if (raw.startsWith("[")) {
                    JSONObject().put("items", JSONArray(raw))
                } else {
                    JSONObject()
                }

                val isSuccessHttp = response.isSuccessful || response.code == 202
                if (isSuccessHttp) {
                    captureAuthTokens(response.header("X-CSRF-Token"), raw, json)
                } else {
                    response.header("X-CSRF-Token")?.trim()?.takeIf { it.isNotBlank() }?.let {
                        sessionStore.saveCsrfToken(it)
                    }
                }

                val logicalFailure = json.has("success") && !jsonBool(json, "success", true)
                if (!isSuccessHttp || logicalFailure) {
                    val code = json.optString("error_code")
                        .ifBlank { json.optString("code") }
                        .ifBlank { json.optJSONObject("error")?.optString("code").orEmpty() }
                        .ifBlank { json.optJSONObject("data")?.optString("error_code").orEmpty() }

                    if (response.code == 403 &&
                        route != "health" &&
                        !csrfRetried &&
                        (code.equals("CSRF_VALIDATION_FAILED", ignoreCase = true) ||
                            raw.contains("CSRF_VALIDATION_FAILED", ignoreCase = true)) &&
                        isSafeForCsrfRetry(method, route)
                    ) {
                        val healthRes = execute(method = "GET", route = "health", csrfRetried = true)
                        if (healthRes is ApiResult.Success && sessionStore.getCsrfToken().isNotBlank()) {
                            return@withContext execute(method, route, query, body, csrfRetried = true)
                        }
                    }

                    val serverMsg = json.optString("message")
                        .ifBlank { json.optJSONObject("error")?.optString("message").orEmpty() }
                    val finalMsg = mapFriendlyError(code, serverMsg, response.code)
                    return@withContext ApiResult.Failure(finalMsg, code, response.code)
                }

                ApiResult.Success(response.code to json)
            }
        } catch (_: IOException) {
            ApiResult.Failure("تعذّر الاتصال بالخادم. تحقّق من الإنترنت وحاول مجدداً.", "NETWORK_ERROR")
        } catch (_: Exception) {
            ApiResult.Failure("حدث خطأ غير متوقع أثناء معالجة البيانات.", "PARSE_ERROR")
        }
    }

    private fun mapFriendlyError(code: String, serverMsg: String, status: Int): String =
        when (code.uppercase()) {
            "DUPLICATE_EMAIL" -> serverMsg.ifBlank { "البريد الإلكتروني مسجّل مسبقًا." }
            "DUPLICATE_PHONE" -> serverMsg.ifBlank { "رقم الهاتف مسجّل مسبقًا." }
            "METHOD_REGISTRATION_DISABLED" -> serverMsg.ifBlank { "طريقة التسجيل هذه معطّلة حاليًا من لوحة التحكم." }
            "GOOGLE_REGISTRATION_DISABLED" -> serverMsg.ifBlank { "التسجيل عبر Google معطّل حاليًا من لوحة التحكم." }
            "GOOGLE_EMAIL_EXISTS_SIGN_IN_TO_LINK" -> serverMsg.ifBlank { "هذا البريد مرتبط بحساب حالي. سجّل دخولك أولاً لربط Google." }
            "OTP_DISABLED" -> serverMsg.ifBlank { "التحقق عبر OTP غير مفعّل حاليًا لهذه الطريقة." }
            "CSRF_VALIDATION_FAILED" -> serverMsg.ifBlank { "انتهت جلسة الحماية. أعد المحاولة الآن." }
            "PASSWORD_POLICY_ERROR" -> serverMsg.ifBlank { "كلمة المرور لا تطابق سياسة الأمان المطلوبة." }
            "INVALID_CREDENTIALS" -> serverMsg.ifBlank { "بيانات الدخول غير صحيحة." }
            "RATE_LIMITED" -> serverMsg.ifBlank { "تم تجاوز عدد المحاولات. يرجى الانتظار قليلًا ثم المحاولة مجددًا." }
            else -> serverMsg.ifBlank {
                if (status == 401) "يرجى تسجيل الدخول للمتابعة."
                else "تعذّر إتمام الطلب (رمز $status)."
            }
        }

    fun resolveMediaUrl(rawPath: String?): String? {
        val cleaned = rawPath?.trim().orEmpty().replace("\\", "/")
        if (cleaned.isEmpty() || cleaned == "null" || cleaned.contains("..")) return null
        val lower = cleaned.lowercase()
        if (lower.startsWith("javascript:") || lower.startsWith("data:") || lower.startsWith("file:")) return null
        if (lower.startsWith("https://") || lower.startsWith("http://")) return cleaned
        return "$SITE_ROOT${cleaned.trimStart('/')}"
    }

    private fun extractArray(obj: JSONObject, keys: List<String>): JSONArray {
        val dataObj = obj.optJSONObject("data")
        for (k in keys) {
            obj.optJSONArray(k)?.let { return it }
            dataObj?.optJSONArray(k)?.let { return it }
        }
        return JSONArray()
    }

    private fun unwrapData(obj: JSONObject): JSONObject = obj.optJSONObject("data") ?: obj

    suspend fun getBanners(): ApiResult<List<BannerItem>> {
        val res = execute("GET", "settings/android-app/home")
        if (res is ApiResult.Failure) return res
        val (_, json) = (res as ApiResult.Success).data
        val arr = extractArray(json, listOf("items", "elements", "banners"))
        val items = buildList {
            for (i in 0 until arr.length()) {
                val o = arr.optJSONObject(i) ?: continue
                add(
                    BannerItem(
                        id = o.optString("id", i.toString()),
                        title = o.optString("title"),
                        subtitle = o.optString("subtitle").ifBlank { o.optString("description") },
                        ctaText = o.optString("cta_text").ifBlank { "لا تلف.. قارن واحجز" },
                        imageUrl = resolveMediaUrl(o.optString("image_url").ifBlank { o.optString("image") }),
                        sortOrder = o.optInt("sort_order", i)
                    )
                )
            }
        }.sortedBy { it.sortOrder }
        return ApiResult.Success(items)
    }

    suspend fun getCities(): ApiResult<List<CityItem>> {
        val countriesRes = execute("GET", "countries")
        if (countriesRes is ApiResult.Failure) return countriesRes
        val countriesArr = extractArray((countriesRes as ApiResult.Success).data.second, listOf("items", "countries"))
        val all = mutableListOf<CityItem>()
        for (i in 0 until countriesArr.length()) {
            val cid = countriesArr.optJSONObject(i)?.optString("id").orEmpty()
            if (cid.isBlank()) continue
            val cityRes = execute("GET", "cities", mapOf("country_id" to cid))
            if (cityRes is ApiResult.Success) {
                val arr = extractArray(cityRes.data.second, listOf("items", "cities"))
                for (j in 0 until arr.length()) {
                    val o = arr.optJSONObject(j) ?: continue
                    all.add(
                        CityItem(
                            id = o.optString("id"),
                            nameAr = o.optString("name_ar").ifBlank { o.optString("name") },
                            nameEn = o.optString("name_en"),
                            countryId = cid
                        )
                    )
                }
            }
        }
        return ApiResult.Success(all)
    }

    suspend fun getCompanies(): ApiResult<List<CompanyItem>> {
        val res = execute("GET", "companies")
        if (res is ApiResult.Failure) return res
        val arr = extractArray((res as ApiResult.Success).data.second, listOf("items", "companies"))
        val list = buildList {
            for (i in 0 until arr.length()) {
                val o = arr.optJSONObject(i) ?: continue
                val name = o.optString("trade_name")
                    .ifBlank { o.optString("company_name") }
                    .ifBlank { o.optString("name") }
                    .ifBlank { o.optString("legal_name") }
                if (name.isBlank()) continue
                val types = LinkedHashSet<String>()
                val btArr = o.optJSONArray("bus_types")
                if (btArr != null) {
                    for (k in 0 until btArr.length()) {
                        val t = btArr.optString(k).trim()
                        if (t.isNotBlank() && t != "null") types.add(t)
                    }
                } else {
                    val btStr = o.optString("bus_types").trim()
                    if (btStr.isNotBlank() && btStr != "null") {
                        btStr.split("|", ",").forEach { part ->
                            val t = part.trim()
                            if (t.isNotBlank() && t != "null") types.add(t)
                        }
                    }
                }
                add(
                    CompanyItem(
                        id = o.optString("id", i.toString()),
                        name = name,
                        logoUrl = resolveMediaUrl(
                            o.optString("logo_path")
                                .ifBlank { o.optString("logo_url") }
                                .ifBlank { o.optString("company_logo") }
                                .ifBlank { o.optString("logo") }
                        ),
                        busTypes = types.toList()
                    )
                )
            }
        }
        return ApiResult.Success(list)
    }

    private fun formatShortTime(raw: String): String {
        val trimmed = raw.trim()
        if (trimmed.length >= 16 && (trimmed.contains(' ') || trimmed.contains('T'))) {
            val sep = if (trimmed.contains('T')) 'T' else ' '
            val timePart = trimmed.substringAfterLast(sep)
            return if (timePart.length >= 5) timePart.substring(0, 5) else timePart
        }
        return if (trimmed.length >= 5) trimmed.substring(0, 5) else trimmed
    }

    private fun subtractMinutes(hhmm: String, minutes: Int): String {
        val parts = hhmm.split(":")
        if (parts.size < 2) return ""
        val h = parts[0].toIntOrNull() ?: return ""
        val m = parts[1].toIntOrNull() ?: return ""
        val total = ((h * 60 + m - minutes) % 1440 + 1440) % 1440
        return String.format(java.util.Locale.US, "%02d:%02d", total / 60, total % 60)
    }

    private fun extractTripGallery(o: JSONObject): List<String> {
        val out = LinkedHashSet<String>()
        val gallery = o.optJSONArray("gallery_images")
        if (gallery != null) {
            for (k in 0 until gallery.length()) {
                val item = gallery.opt(k)
                val path = when (item) {
                    is String -> item
                    is JSONObject -> item.optString("image_path").ifBlank { item.optString("url") }
                    else -> ""
                }
                resolveMediaUrl(path)?.let { out.add(it) }
            }
        }
        listOf("cover_image_path", "exterior_image_path", "interior_image_path", "logo_path", "company_logo")
            .forEach { key -> resolveMediaUrl(o.optString(key))?.let { out.add(it) } }
        return out.toList().take(3)
    }

    private fun parseTrips(arr: JSONArray): List<TripItem> = buildList {
        for (i in 0 until arr.length()) {
            val o = arr.optJSONObject(i) ?: continue
            val rawDep = o.optString("departure_at")
                .ifBlank { o.optString("departure_time") }
            val rawArr = o.optString("arrival_at")
                .ifBlank { o.optString("arrival_time") }
            val depTime = formatShortTime(rawDep)
            val arrTime = formatShortTime(rawArr)
            val rawAttendance = o.optString("attendance_time")
            val attendance = if (rawAttendance.isNotBlank() && rawAttendance != "null") {
                formatShortTime(rawAttendance)
            } else {
                subtractMinutes(depTime, 30)
            }
            val priceStr = o.optString("min_price")
                .ifBlank { o.optString("price_amount") }
                .ifBlank { o.optString("amount") }
                .ifBlank { o.optString("price") }
                .ifBlank { o.optString("fare", "0") }
            val rawRating = if (o.has("rating") && !o.isNull("rating")) {
                o.optDouble("rating", 0.0)
            } else if (o.has("company_rating") && !o.isNull("company_rating")) {
                o.optDouble("company_rating", 0.0)
            } else {
                0.0
            }
            val ratingCount = o.optInt("rating_count", o.optInt("company_rating_count", 0))
            val prevPrice = if (o.has("price_previous_amount") && !o.isNull("price_previous_amount")) {
                o.optString("price_previous_amount").toDoubleOrNull()?.takeIf { it > 0.0 }
            } else null

            add(
                TripItem(
                    id = o.optString("id").ifBlank { o.optString("trip_id", i.toString()) },
                    segmentId = o.optString("default_segment_id").ifBlank { o.optString("segment_id") },
                    companyName = o.optString("company_name")
                        .ifBlank { o.optString("carrier_name") }
                        .ifBlank { o.optString("operator_name", "شركة نقل") },
                    companyLogoUrl = resolveMediaUrl(
                        o.optString("logo_path")
                            .ifBlank { o.optString("company_logo") }
                            .ifBlank { o.optString("logo_url") }
                    ),
                    originCity = o.optString("origin_city_name")
                        .ifBlank { o.optString("origin_city") }
                        .ifBlank { o.optString("origin_name") }
                        .ifBlank { o.optString("from_city") },
                    destinationCity = o.optString("destination_city_name")
                        .ifBlank { o.optString("destination_city") }
                        .ifBlank { o.optString("destination_name") }
                        .ifBlank { o.optString("to_city") },
                    departureTime = depTime,
                    arrivalTime = arrTime,
                    travelDate = o.optString("travel_date")
                        .ifBlank { o.optString("departure_date") }
                        .ifBlank { if (rawDep.length >= 10) rawDep.substring(0, 10) else "" },
                    attendanceTime = attendance,
                    durationText = o.optString("duration_text"),
                    tripNumber = o.optString("trip_number"),
                    busType = o.optString("bus_type"),
                    busName = o.optString("bus_name"),
                    modelYear = o.optString("model_year"),
                    routeType = o.optString("route_type"),
                    journeyType = o.optString("journey_type"),
                    tripType = o.optString("trip_type"),
                    priceAmount = priceStr.toDoubleOrNull() ?: 0.0,
                    currency = o.optString("currency_code")
                        .ifBlank { o.optString("currency", "SAR") },
                    pricePreviousAmount = prevPrice,
                    priceChangeType = o.optString("price_change_type"),
                    availableSeats = o.optInt("available_seats", o.optInt("seats_available", 0)),
                    totalSeats = o.optInt("seat_count", o.optInt("total_seats", 0)),
                    rating = if (rawRating > 0.0) rawRating else null,
                    ratingCount = ratingCount,
                    recommendationPercent = o.optInt("recommendation_percent", 0),
                    galleryImages = extractTripGallery(o)
                )
            )
        }
    }

    suspend fun getUpcomingTrips(limit: Int = 15): ApiResult<List<TripItem>> {
        val res = execute("GET", "trips/upcoming", mapOf("limit" to limit.toString()))
        if (res is ApiResult.Failure) return res
        return ApiResult.Success(parseTrips(extractArray((res as ApiResult.Success).data.second, listOf("items", "trips"))))
    }

    suspend fun searchTrips(
        originCityId: String,
        destinationCityId: String,
        date: String,
        busType: String?
    ): ApiResult<List<TripItem>> {
        val query = mutableMapOf(
            "origin_city_id" to originCityId,
            "destination_city_id" to destinationCityId,
            "date" to date
        )
        if (!busType.isNullOrBlank()) query["bus_type"] = busType
        val res = execute("GET", "trips/search", query)
        if (res is ApiResult.Failure) return res
        return ApiResult.Success(parseTrips(extractArray((res as ApiResult.Success).data.second, listOf("items", "trips"))))
    }

    suspend fun getLoginMethods(): ApiResult<LoginMethodsConfig> {
        val res = execute("GET", "settings/login-methods")
        if (res is ApiResult.Failure) return res
        val raw = unwrapData((res as ApiResult.Success).data.second)
        val d = raw.optJSONObject("settings") ?: raw
        val emailLogin = jsonBool(d, "email_login_enabled", true)
        val phoneLogin = jsonBool(d, "phone_login_enabled", true)
        val googleLogin = jsonBool(d, "google_login_enabled", false)
        return ApiResult.Success(
            LoginMethodsConfig(
                emailLoginEnabled = emailLogin,
                phoneLoginEnabled = phoneLogin,
                googleLoginEnabled = googleLogin,
                emailRegisterEnabled = if (d.has("email_register_enabled")) jsonBool(d, "email_register_enabled", emailLogin) else emailLogin,
                phoneRegisterEnabled = if (d.has("phone_register_enabled")) jsonBool(d, "phone_register_enabled", phoneLogin) else phoneLogin,
                googleRegisterEnabled = if (d.has("google_register_enabled")) jsonBool(d, "google_register_enabled", googleLogin) else googleLogin,
                emailOtpEnabled = jsonBool(d, "email_otp_enabled", true),
                phoneOtpEnabled = jsonBool(d, "phone_otp_enabled", true)
            )
        )
    }

    suspend fun getRegistrationSettings(): ApiResult<RegistrationSettings> {
        val res = execute("GET", "settings/registration")
        if (res is ApiResult.Failure) return res
        val raw = unwrapData((res as ApiResult.Success).data.second)
        val d = raw.optJSONObject("settings") ?: raw
        val policy = d.optJSONObject("password_policy")
        val policyCode = policy?.optString("code")
            ?.ifBlank { policy.optString("policy") }
            ?.ifBlank { "medium" }
            ?: "medium"
        val defaultMin = when (policyCode.lowercase()) {
            "normal" -> 8
            "complex" -> 12
            "numeric", "optional" -> 0
            else -> 10
        }
        val minLen = if (policy != null && policy.has("min_length") && !policy.isNull("min_length")) {
            policy.optInt("min_length", defaultMin)
        } else defaultMin
        return ApiResult.Success(
            RegistrationSettings(
                minLength = minLen,
                policyCode = policyCode,
                policyDescription = policy?.optString("description").orEmpty()
                    .ifBlank { "10 أحرف على الأقل مع حروف وأرقام." }
            )
        )
    }

    suspend fun getPhoneCountries(): ApiResult<List<PhoneCountry>> {
        val res = execute("GET", "settings/phone-countries")
        if (res is ApiResult.Failure) return res
        val arr = extractArray((res as ApiResult.Success).data.second, listOf("items", "countries"))
        val items = buildList {
            for (i in 0 until arr.length()) {
                val o = arr.optJSONObject(i) ?: continue
                val dial = o.optString("dial_code").ifBlank { o.optString("calling_code") }
                if (dial.isBlank()) continue
                add(
                    PhoneCountry(
                        code = o.optString("code", o.optString("iso2")),
                        dialCode = if (dial.startsWith("+")) dial else "+$dial",
                        nameAr = o.optString("name_ar").ifBlank { o.optString("name") },
                        nameEn = o.optString("name_en"),
                        flag = o.optString("flag").ifBlank { "🌐" }
                    )
                )
            }
        }
        return ApiResult.Success(items.ifEmpty { DefaultPhoneCountries })
    }

    suspend fun checkHealth() {
        execute("GET", "health")
    }

    private fun parseUser(obj: JSONObject): UserProfile {
        val d = unwrapData(obj)
        val u = d.optJSONObject("user") ?: d
        return UserProfile(
            id = u.optString("id"),
            fullName = u.optString("full_name").ifBlank { u.optString("name") },
            email = u.optString("email"),
            phone = u.optString("phone_e164").ifBlank { u.optString("phone") },
            avatarUrl = resolveMediaUrl(u.optString("avatar_url").ifBlank { u.optString("profile_image") }),
            emailVerified = u.optString("email_verified_at").isNotBlank() && u.optString("email_verified_at") != "null",
            phoneVerified = u.optString("phone_verified_at").isNotBlank() && u.optString("phone_verified_at") != "null"
        )
    }

    suspend fun getCurrentUser(): ApiResult<UserProfile> {
        val res = execute("GET", "auth/me")
        if (res is ApiResult.Failure) return res
        return ApiResult.Success(parseUser((res as ApiResult.Success).data.second))
    }

    suspend fun login(identifier: String, password: String): ApiResult<LoginOutcome> {
        val cleanIdentifier = identifier.trim().toAsciiDigits()
        val body = JSONObject()
            .put("identifier", cleanIdentifier)
            .put("password", password)
            .put("otp_mode", true)
        val res = execute("POST", "auth/login", body = body)
        if (res is ApiResult.Failure) return res
        val (status, json) = (res as ApiResult.Success).data
        val d = unwrapData(json)
        val challengeId = d.optString("challenge_id").trim()
        val otpRequired = jsonBool(d, "otp_required", false) ||
            (status == 202 && challengeId.isNotBlank()) ||
            challengeId.isNotBlank()
        return if (otpRequired) {
            ApiResult.Success(
                LoginOutcome.OtpRequired(
                    OtpChallenge(
                        challengeId = challengeId,
                        purpose = d.optString("purpose", "login"),
                        destinationMasked = d.optString("destination_masked")
                            .ifBlank { d.optString("destination") }
                            .ifBlank { cleanIdentifier },
                        channel = d.optString("channel", "sms"),
                        expiresInSeconds = d.optInt("expires_in", d.optInt("resend_after_seconds", 300))
                    )
                )
            )
        } else {
            ApiResult.Success(LoginOutcome.Authenticated(parseUser(json)))
        }
    }

    suspend fun startRegistrationIdentity(
        method: String,
        email: String = "",
        phone: String = ""
    ): ApiResult<OtpChallenge> {
        val normalized = if (method == "phone") "phone" else "email"
        val body = JSONObject().put("method", normalized)
        if (normalized == "phone") {
            body.put("phone", phone.trim().toAsciiDigits())
        } else {
            body.put("email", email.trim())
        }
        val res = execute("POST", "auth/registration/identity", body = body)
        if (res is ApiResult.Failure) {
            if (res.code.equals("OTP_DISABLED", ignoreCase = true)) {
                return ApiResult.Success(
                    OtpChallenge(
                        challengeId = "",
                        purpose = "registration_identity",
                        destinationMasked = if (normalized == "phone") phone else email,
                        channel = normalized,
                        otpSkipped = true
                    )
                )
            }
            return res
        }
        val d = unwrapData((res as ApiResult.Success).data.second)
        return ApiResult.Success(
            OtpChallenge(
                challengeId = d.optString("challenge_id").trim(),
                purpose = "registration_identity",
                destinationMasked = d.optString("destination_masked")
                    .ifBlank { d.optString("destination") }
                    .ifBlank { if (normalized == "phone") phone else email },
                channel = d.optString("channel", normalized),
                expiresInSeconds = d.optInt("expires_in", d.optInt("resend_after_seconds", 300)),
                otpSkipped = jsonBool(d, "otp_skipped", false)
            )
        )
    }

    suspend fun verifyOtp(challengeId: String, code: String): ApiResult<UserProfile?> {
        val body = JSONObject()
            .put("challenge_id", challengeId.trim())
            .put("code", code.trim().toAsciiDigits())
        val res = execute("POST", "auth/otp/verify", body = body)
        if (res is ApiResult.Failure) return res
        val d = unwrapData((res as ApiResult.Success).data.second)
        val user = if (d.has("user") && d.optJSONObject("user") != null) parseUser(d) else null
        return ApiResult.Success(user)
    }

    suspend fun completeRegistration(
        method: String,
        fullName: String,
        verifiedIdentity: String,
        optionalPhone: String,
        password: String,
        passwordConfirmation: String
    ): ApiResult<UserProfile> {
        val isPhone = method == "phone"
        val cleanOptionalPhone = optionalPhone.trim().toAsciiDigits()
        val body = JSONObject()
            .put("method", method)
            .put("full_name", fullName.trim())
            .put("email", if (isPhone) "" else verifiedIdentity.trim())
            .put("phone", if (isPhone) verifiedIdentity.trim().toAsciiDigits() else cleanOptionalPhone)
            .put("password", password)
            .put("password_confirmation", passwordConfirmation)
        val res = execute("POST", "auth/registration/complete", body = body)
        if (res is ApiResult.Failure) return res
        return ApiResult.Success(parseUser((res as ApiResult.Success).data.second))
    }

    suspend fun logout() {
        execute("POST", "auth/logout")
        clearCookies()
        sessionStore.clearSession()
    }

    suspend fun getBookings(): ApiResult<List<BookingItem>> {
        val res = execute("GET", "bookings")
        if (res is ApiResult.Failure) return res
        val arr = extractArray((res as ApiResult.Success).data.second, listOf("items", "bookings"))
        val items = buildList {
            for (i in 0 until arr.length()) {
                val o = arr.optJSONObject(i) ?: continue
                val rawDep = o.optString("departure_at").ifBlank { o.optString("departure_time") }
                add(
                    BookingItem(
                        id = o.optString("id", i.toString()),
                        bookingCode = o.optString("booking_code")
                            .ifBlank { o.optString("booking_number") }
                            .ifBlank { o.optString("reference", "#${o.optString("id")}") },
                        status = o.optString("status", "pending"),
                        paymentStatus = o.optString("payment_status"),
                        paymentChannel = o.optString("payment_channel"),
                        originCity = o.optString("origin_city_name")
                            .ifBlank { o.optString("origin_city") }
                            .ifBlank { o.optString("from_city") },
                        destinationCity = o.optString("destination_city_name")
                            .ifBlank { o.optString("destination_city") }
                            .ifBlank { o.optString("to_city") },
                        travelDate = o.optString("travel_date")
                            .ifBlank { o.optString("departure_date") }
                            .ifBlank { if (rawDep.length >= 10) rawDep.substring(0, 10) else "" },
                        departureTime = formatShortTime(rawDep),
                        companyName = o.optString("company_name"),
                        totalAmount = o.optString("total_amount")
                            .ifBlank { o.optString("amount", "0") },
                        currency = o.optString("currency_code")
                            .ifBlank { o.optString("currency", "SAR") },
                        passengersCount = o.optInt("passengers_count", o.optInt("seat_count", 1))
                    )
                )
            }
        }
        return ApiResult.Success(items)
    }

    suspend fun getTripSeats(tripId: String, segmentId: String): ApiResult<SeatMapData> {
        var resolvedSegment = segmentId.trim()
        if (resolvedSegment.isBlank()) {
            val detail = execute("GET", "trips/$tripId")
            if (detail is ApiResult.Success) {
                val d = unwrapData(detail.data.second)
                val item = d.optJSONObject("item") ?: d
                resolvedSegment = item.optString("default_segment_id").ifBlank { item.optString("segment_id") }
                if (resolvedSegment.isBlank()) {
                    val segs = item.optJSONArray("segments")
                    if (segs != null && segs.length() > 0) {
                        resolvedSegment = segs.optJSONObject(0)?.optString("id").orEmpty()
                    }
                }
            }
        }
        val query = if (resolvedSegment.isNotBlank()) mapOf("segment_id" to resolvedSegment) else emptyMap()
        val res = execute("GET", "trips/$tripId/seats", query)
        if (res is ApiResult.Failure) return res
        val d = unwrapData((res as ApiResult.Success).data.second)
        val arr = extractArray(res.data.second, listOf("seats", "items"))
        val seats = buildList {
            for (i in 0 until arr.length()) {
                val o = arr.optJSONObject(i) ?: continue
                val isBooked = o.optBoolean("is_booked", false) || o.optInt("is_booked", 0) == 1
                val hasAvail = o.has("seat_is_available") || o.has("is_available")
                val availFlag = o.optBoolean("seat_is_available", o.optBoolean("is_available", false)) ||
                    o.optInt("seat_is_available", o.optInt("is_available", 0)) == 1
                val rawStatus = o.optString("status")
                    .ifBlank {
                        when {
                            isBooked -> "reserved"
                            hasAvail -> if (availFlag) "available" else "unavailable"
                            else -> "reserved"
                        }
                    }.lowercase()
                val status = when (rawStatus) {
                    "available", "free" -> "available"
                    "unavailable", "blocked", "disabled" -> "unavailable"
                    else -> "reserved"
                }
                val rawType = o.optString("seat_type").ifBlank { o.optString("type", "regular") }.lowercase()
                val type = when (rawType) {
                    "vip" -> "vip"
                    "ladies", "female", "female_only" -> "ladies"
                    "accessible", "disabled" -> "accessible"
                    "driver" -> "driver"
                    "aisle" -> "aisle"
                    "door" -> "door"
                    "empty" -> "empty"
                    else -> "standard"
                }
                val colCode = o.optString("column_code").trim().uppercase()
                val col = when {
                    o.has("col_index") -> o.optInt("col_index", 0)
                    o.has("column") -> o.optInt("column", 0)
                    colCode.length == 1 && colCode[0] in 'A'..'Z' -> colCode[0] - 'A'
                    else -> i % 4
                }
                val code = o.optString("seat_code")
                    .ifBlank { o.optString("seat_number") }
                    .ifBlank { o.optString("label") }
                    .ifBlank { o.optString("code", (i + 1).toString()) }
                val priceRaw = o.optString("price").ifBlank { o.optString("price_amount") }.toDoubleOrNull()
                val rawGender = o.optString("seat_gender")
                    .ifBlank { o.optString("occupant_gender") }
                    .ifBlank { o.optString("gender") }
                    .trim()
                    .lowercase()
                val normalizedGender = when (rawGender) {
                    "male", "m", "ذكر" -> "male"
                    "female", "f", "أنثى", "انثى" -> "female"
                    else -> ""
                }
                add(
                    BusSeat(
                        id = o.optString("id").ifBlank { o.optString("seat_id", code) },
                        seatNumber = code,
                        row = o.optInt("seat_row", o.optInt("row_index", o.optInt("row", i / 4))),
                        column = col,
                        status = status,
                        type = type,
                        occupantGender = normalizedGender,
                        priceAmount = priceRaw
                    )
                )
            }
        }
        return ApiResult.Success(
            SeatMapData(
                tripId = tripId,
                segmentId = resolvedSegment,
                columns = d.optInt("columns", 4).coerceIn(2, 6),
                currencyCode = d.optString("currency_code", "SAR"),
                seats = seats
            )
        )
    }

    suspend fun getPaymentOptions(): ApiResult<List<PaymentChannelOption>> {
        val res = execute("GET", "payment-options")
        if (res is ApiResult.Failure) return res
        val root = (res as ApiResult.Success).data.second
        val d = unwrapData(root)
        val banksArr = extractArray(root, listOf("banks", "bank_accounts"))
        val banks = buildList {
            for (i in 0 until banksArr.length()) {
                val b = banksArr.optJSONObject(i) ?: continue
                add(
                    BankAccountOption(
                        id = b.optString("id"),
                        bankName = b.optString("name_ar").ifBlank { b.optString("bank_name") }.ifBlank { b.optString("name") },
                        accountHolder = b.optString("account_name_ar").ifBlank { b.optString("account_holder") }.ifBlank { b.optString("account_name") },
                        accountNumber = b.optString("account_number"),
                        iban = b.optString("iban")
                    )
                )
            }
        }
        val channelsArr = extractArray(root, listOf("channels", "items", "payment_options"))
        if (channelsArr.length() > 0) {
            val list = buildList {
                for (i in 0 until channelsArr.length()) {
                    val c = channelsArr.optJSONObject(i) ?: continue
                    val code = c.optString("code").ifBlank { c.optString("channel", "bank_transfer") }
                    val isBank = code.lowercase().contains("bank")
                    add(
                        PaymentChannelOption(
                            code = code,
                            name = c.optString("name_ar").ifBlank { c.optString("name", code) },
                            requiresReceiptUpload = c.optBoolean("requires_receipt_upload", isBank),
                            requiresTransferReference = c.optBoolean("requires_transfer_reference", isBank),
                            bankAccounts = if (isBank) banks else emptyList()
                        )
                    )
                }
            }
            return ApiResult.Success(list)
        }
        val settings = d.optJSONObject("settings") ?: JSONObject()
        val gateway = d.optJSONObject("gateway") ?: JSONObject()
        val providers = gateway.optJSONArray("providers")
        val synthesized = mutableListOf<PaymentChannelOption>()
        if (providers != null && providers.length() > 0) {
            val first = providers.optJSONObject(0)
            synthesized.add(
                PaymentChannelOption(
                    code = "gateway",
                    name = first?.optString("display_name_ar").orEmpty()
                        .ifBlank { first?.optString("provider_name").orEmpty() }
                        .ifBlank { "الدفع الإلكتروني" }
                )
            )
        }
        if (settings.optBoolean("allow_bank_transfer", false) || settings.optInt("allow_bank_transfer", 0) == 1 || banks.isNotEmpty()) {
            synthesized.add(
                PaymentChannelOption(
                    code = "bank_transfer",
                    name = "تحويل بنكي",
                    requiresReceiptUpload = true,
                    requiresTransferReference = true,
                    bankAccounts = banks
                )
            )
        }
        if (settings.optBoolean("allow_company_payment", false) || settings.optInt("allow_company_payment", 0) == 1) {
            synthesized.add(PaymentChannelOption(code = "company", name = "الدفع لدى الشركة"))
        }
        if (settings.optBoolean("allow_agent_payment", false) || settings.optInt("allow_agent_payment", 0) == 1) {
            synthesized.add(PaymentChannelOption(code = "agent", name = "الدفع عبر الوكيل"))
        }
        return ApiResult.Success(synthesized)
    }

    suspend fun createBooking(
        tripId: String,
        segmentId: String,
        seats: List<String>,
        passengers: List<PassengerDraft>,
        paymentChannel: String,
        bankId: String?,
        referenceNumber: String?
    ): ApiResult<BookingItem> {
        val seatsJson = JSONArray().apply { seats.forEach { put(it) } }
        val passengersJson = JSONArray().apply {
            passengers.forEach { p ->
                val obj = JSONObject()
                    .put("seat_id", p.seatId)
                    .put("seat_number", p.seatNumber)
                    .put("full_name_ar", p.fullNameAr.trim())
                    .put("gender", p.gender)
                    .put("phone_country_code", p.phoneCountryCode.trim())
                    .put("phone", p.phone.trim())
                    .put("consent_save", p.consentSave)
                if (p.passportNumber.isNotBlank()) obj.put("passport_number", p.passportNumber.trim())
                if (p.birthDate.isNotBlank()) obj.put("birth_date", p.birthDate.trim())
                if (p.nationalityCode.isNotBlank()) obj.put("nationality_code", p.nationalityCode.trim())
                put(obj)
            }
        }
        val body = JSONObject()
            .put("trip_id", tripId.toIntOrNull() ?: tripId)
            .put("segment_id", segmentId.toIntOrNull() ?: segmentId)
            .put("seats", seatsJson)
            .put("passengers", passengersJson)
            .put("payment_channel", paymentChannel)
        if (!bankId.isNullOrBlank()) body.put("bank_id", bankId.toIntOrNull() ?: bankId)
        if (!referenceNumber.isNullOrBlank()) body.put("reference_number", referenceNumber.trim())

        val res = execute("POST", "bookings", body = body)
        if (res is ApiResult.Failure) return res
        val d = unwrapData((res as ApiResult.Success).data.second)
        val b = d.optJSONObject("booking") ?: d
        return ApiResult.Success(
            BookingItem(
                id = b.optString("id"),
                bookingCode = b.optString("booking_code").ifBlank { b.optString("booking_number", "#${b.optString("id")}") },
                status = b.optString("status", "pending"),
                paymentStatus = b.optString("payment_status"),
                paymentChannel = b.optString("payment_channel", paymentChannel),
                originCity = b.optString("origin_city_name").ifBlank { b.optString("origin_city") },
                destinationCity = b.optString("destination_city_name").ifBlank { b.optString("destination_city") },
                travelDate = b.optString("travel_date").ifBlank { b.optString("departure_date") },
                departureTime = formatShortTime(b.optString("departure_at").ifBlank { b.optString("departure_time") }),
                companyName = b.optString("company_name"),
                totalAmount = b.optString("total_amount").ifBlank { b.optString("amount", "0") },
                currency = b.optString("currency_code").ifBlank { b.optString("currency", "SAR") },
                passengersCount = passengers.size
            )
        )
    }

    suspend fun startHostedPayment(bookingId: String): ApiResult<String> {
        val res = execute("POST", "bookings/$bookingId/payments/hosted")
        if (res is ApiResult.Failure) return res
        val d = unwrapData((res as ApiResult.Success).data.second)
        val attempt = d.optJSONObject("attempt") ?: d
        return ApiResult.Success(attempt.optString("checkout_url"))
    }

    suspend fun cancelBooking(bookingId: String, reason: String): ApiResult<Boolean> {
        val body = JSONObject().put("reason", reason.trim())
        val res = execute("POST", "bookings/$bookingId/cancel", body = body)
        return if (res is ApiResult.Failure) res else ApiResult.Success(true)
    }

    suspend fun submitBookingReview(bookingId: String, rating: Int, comment: String): ApiResult<Boolean> {
        val body = JSONObject().put("rating", rating.coerceIn(1, 5)).put("comment", comment.trim())
        val res = execute("POST", "bookings/$bookingId/review", body = body)
        return if (res is ApiResult.Failure) res else ApiResult.Success(true)
    }

    suspend fun getTickets(): ApiResult<List<TicketItem>> {
        val res = execute("GET", "tickets")
        if (res is ApiResult.Failure) return res
        val arr = extractArray((res as ApiResult.Success).data.second, listOf("items", "tickets"))
        val items = buildList {
            for (i in 0 until arr.length()) {
                val o = arr.optJSONObject(i) ?: continue
                val rawDep = o.optString("departure_at").ifBlank { o.optString("departure_time") }
                add(
                    TicketItem(
                        id = o.optString("id", i.toString()),
                        ticketCode = o.optString("ticket_number").ifBlank { o.optString("ticket_code", "#${o.optString("id")}") },
                        status = o.optString("status", "active"),
                        passengerName = o.optString("passenger_name").ifBlank { o.optString("full_name_ar") },
                        seatNumber = o.optString("seat_number").ifBlank { o.optString("seat_code") },
                        originCity = o.optString("origin_city_name").ifBlank { o.optString("origin_city") },
                        destinationCity = o.optString("destination_city_name").ifBlank { o.optString("destination_city") },
                        travelDate = o.optString("travel_date").ifBlank { if (rawDep.length >= 10) rawDep.substring(0, 10) else "" },
                        departureTime = formatShortTime(rawDep),
                        companyName = o.optString("company_name"),
                        qrToken = o.optString("qr_token").ifBlank { o.optString("ticket_code") }
                    )
                )
            }
        }
        return ApiResult.Success(items)
    }

    suspend fun updateProfile(fullName: String, phone: String): ApiResult<UserProfile> {
        val body = JSONObject().put("full_name", fullName.trim()).put("phone", phone.trim())
        val res = execute("PUT", "auth/me", body = body)
        if (res is ApiResult.Failure) return res
        return ApiResult.Success(parseUser((res as ApiResult.Success).data.second))
    }

    suspend fun getContactChannels(): ApiResult<List<ContactChannel>> {
        val res = execute("GET", "contact-channels")
        if (res is ApiResult.Failure) return res
        val arr = extractArray((res as ApiResult.Success).data.second, listOf("items", "channels"))
        val items = buildList {
            for (i in 0 until arr.length()) {
                val o = arr.optJSONObject(i) ?: continue
                val value = o.optString("value").ifBlank { o.optString("url") }.ifBlank { o.optString("phone") }
                if (value.isBlank()) continue
                add(
                    ContactChannel(
                        id = o.optString("id", i.toString()),
                        label = o.optString("label_ar").ifBlank { o.optString("label") }.ifBlank { o.optString("name", "تواصل") },
                        value = value,
                        type = o.optString("channel_type").ifBlank { o.optString("type", "phone") }
                    )
                )
            }
        }
        return ApiResult.Success(items)
    }

    suspend fun sendContactMessage(name: String, contact: String, message: String): ApiResult<Boolean> {
        val body = JSONObject()
            .put("name", name.trim())
            .put("email", contact.trim())
            .put("message", message.trim())
        val res = execute("POST", "contact-messages", body = body)
        return if (res is ApiResult.Failure) res else ApiResult.Success(true)
    }

    suspend fun getCmsPages(): ApiResult<List<CmsPageItem>> {
        val res = execute("GET", "cms/pages")
        if (res is ApiResult.Failure) return res
        val arr = extractArray((res as ApiResult.Success).data.second, listOf("items", "pages"))
        val items = buildList {
            for (i in 0 until arr.length()) {
                val o = arr.optJSONObject(i) ?: continue
                add(
                    CmsPageItem(
                        slug = o.optString("slug"),
                        title = o.optString("title"),
                        excerpt = o.optString("excerpt"),
                        content = o.optString("content").ifBlank { o.optString("body") }
                    )
                )
            }
        }
        return ApiResult.Success(items)
    }

    suspend fun getNotifications(): ApiResult<List<NotificationItem>> {
        val res = execute("GET", "notifications")
        if (res is ApiResult.Failure) return res
        val arr = extractArray((res as ApiResult.Success).data.second, listOf("items", "notifications"))
        val items = buildList {
            for (i in 0 until arr.length()) {
                val o = arr.optJSONObject(i) ?: continue
                add(
                    NotificationItem(
                        id = o.optString("id", i.toString()),
                        title = o.optString("title", "إشعار"),
                        message = o.optString("message").ifBlank { o.optString("body") },
                        isRead = o.optInt("is_read", 0) == 1 || o.optBoolean("is_read", false),
                        createdAt = o.optString("created_at")
                    )
                )
            }
        }
        return ApiResult.Success(items)
    }
}
