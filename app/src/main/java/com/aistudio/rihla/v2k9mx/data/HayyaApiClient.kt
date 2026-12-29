package com.aistudio.rihla.v2k9mx.data

import kotlinx.coroutines.Dispatchers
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
    }

    private val cookieMap = ConcurrentHashMap<String, String>()
    @Volatile
    private var cookiesLoaded = false

    private val client = OkHttpClient.Builder()
        .connectTimeout(25, TimeUnit.SECONDS)
        .readTimeout(25, TimeUnit.SECONDS)
        .writeTimeout(25, TimeUnit.SECONDS)
        .build()

    private suspend fun ensureCookiesLoaded() {
        if (cookiesLoaded) return
        val saved = sessionStore.getCookieHeader()
        if (saved.isNotBlank()) {
            saved.split(";").forEach { part ->
                val idx = part.indexOf('=')
                if (idx > 0) {
                    cookieMap[part.substring(0, idx).trim()] = part.substring(idx + 1).trim()
                }
            }
        }
        cookiesLoaded = true
    }

    private suspend fun persistCookies(setCookieHeaders: List<String>) {
        if (setCookieHeaders.isEmpty()) return
        for (raw in setCookieHeaders) {
            val pair = raw.substringBefore(';').trim()
            val idx = pair.indexOf('=')
            if (idx > 0) {
                val name = pair.substring(0, idx).trim()
                val value = pair.substring(idx + 1).trim()
                if (value.isEmpty() || value == "deleted") {
                    cookieMap.remove(name)
                } else {
                    cookieMap[name] = value
                }
            }
        }
        val serialized = cookieMap.entries.joinToString("; ") { "${it.key}=${it.value}" }
        sessionStore.saveCookieHeader(serialized)
    }

    private suspend fun execute(
        method: String,
        route: String,
        query: Map<String, String> = emptyMap(),
        body: JSONObject? = null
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

            val bearer = sessionStore.getBearerToken()
            if (bearer.isNotBlank()) {
                requestBuilder.header("Authorization", "Bearer $bearer")
            }
            val csrf = sessionStore.getCsrfToken()
            if (csrf.isNotBlank() && method != "GET") {
                requestBuilder.header("X-CSRF-Token", csrf)
            }
            if (cookieMap.isNotEmpty()) {
                requestBuilder.header(
                    "Cookie",
                    cookieMap.entries.joinToString("; ") { "${it.key}=${it.value}" }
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
                val json = if (raw.startsWith("{")) {
                    JSONObject(raw)
                } else if (raw.startsWith("[")) {
                    JSONObject().put("items", JSONArray(raw))
                } else {
                    JSONObject()
                }

                val newCsrf = json.optString("csrf_token")
                if (newCsrf.isNotBlank()) sessionStore.saveCsrfToken(newCsrf)
                val newToken = json.optString("token").ifBlank { json.optString("access_token") }
                if (newToken.isNotBlank()) sessionStore.saveBearerToken(newToken)

                if (!response.isSuccessful && response.code != 202) {
                    val code = json.optString("code")
                        .ifBlank { json.optJSONObject("error")?.optString("code").orEmpty() }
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
            "DUPLICATE_EMAIL" -> "البريد الإلكتروني مسجّل مسبقًا."
            "DUPLICATE_PHONE" -> "رقم الهاتف مسجّل مسبقًا."
            "METHOD_REGISTRATION_DISABLED" -> "طريقة التسجيل هذه معطّلة حاليًا من لوحة التحكم."
            "GOOGLE_REGISTRATION_DISABLED" -> "التسجيل عبر Google معطّل حاليًا من لوحة التحكم."
            "GOOGLE_EMAIL_EXISTS_SIGN_IN_TO_LINK" -> "هذا البريد مرتبط بحساب حالي. سجّل دخولك أولاً لربط Google."
            "OTP_DISABLED" -> "التحقق عبر OTP غير مفعّل حاليًا لهذه الطريقة."
            "PASSWORD_POLICY_ERROR" -> serverMsg.ifBlank { "كلمة المرور لا تطابق سياسة الأمان المطلوبة." }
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
                val name = o.optString("name").ifBlank { o.optString("company_name") }
                if (name.isBlank()) continue
                val btArr = o.optJSONArray("bus_types")
                val types = buildList {
                    if (btArr != null) {
                        for (k in 0 until btArr.length()) {
                            val t = btArr.optString(k)
                            if (t.isNotBlank()) add(t)
                        }
                    }
                }
                add(
                    CompanyItem(
                        id = o.optString("id", i.toString()),
                        name = name,
                        logoUrl = resolveMediaUrl(o.optString("logo_url").ifBlank { o.optString("logo") }),
                        busTypes = types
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

    private fun parseTrips(arr: JSONArray): List<TripItem> = buildList {
        for (i in 0 until arr.length()) {
            val o = arr.optJSONObject(i) ?: continue
            val rawDep = o.optString("departure_at")
                .ifBlank { o.optString("departure_time") }
            val rawArr = o.optString("arrival_at")
                .ifBlank { o.optString("arrival_time") }
            val priceStr = o.optString("min_price")
                .ifBlank { o.optString("price_amount") }
                .ifBlank { o.optString("amount") }
                .ifBlank { o.optString("price") }
                .ifBlank { o.optString("fare", "0") }
            val rawRating = if (o.has("company_rating") && !o.isNull("company_rating")) {
                o.optDouble("company_rating", 0.0)
            } else if (o.has("rating") && !o.isNull("rating")) {
                o.optDouble("rating", 0.0)
            } else {
                0.0
            }
            add(
                TripItem(
                    id = o.optString("id").ifBlank { o.optString("trip_id", i.toString()) },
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
                    departureTime = formatShortTime(rawDep),
                    arrivalTime = formatShortTime(rawArr),
                    travelDate = o.optString("travel_date")
                        .ifBlank { o.optString("departure_date") }
                        .ifBlank { if (rawDep.length >= 10) rawDep.substring(0, 10) else "" },
                    durationText = o.optString("duration_text"),
                    busType = o.optString("bus_type")
                        .ifBlank { o.optString("bus_name") },
                    priceAmount = priceStr.toDoubleOrNull() ?: 0.0,
                    currency = o.optString("currency_code")
                        .ifBlank { o.optString("currency", "SAR") },
                    availableSeats = o.optInt("available_seats", o.optInt("seats_available", 0)),
                    totalSeats = o.optInt("seat_count", o.optInt("total_seats", 0)),
                    rating = if (rawRating > 0.0) rawRating else null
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
        val d = unwrapData((res as ApiResult.Success).data.second)
        val emailLogin = d.optBoolean("email_login_enabled", true)
        val phoneLogin = d.optBoolean("phone_login_enabled", true)
        val googleLogin = d.optBoolean("google_login_enabled", false)
        return ApiResult.Success(
            LoginMethodsConfig(
                emailLoginEnabled = emailLogin,
                phoneLoginEnabled = phoneLogin,
                googleLoginEnabled = googleLogin,
                emailRegisterEnabled = if (d.has("email_register_enabled")) d.optBoolean("email_register_enabled") else emailLogin,
                phoneRegisterEnabled = if (d.has("phone_register_enabled")) d.optBoolean("phone_register_enabled") else phoneLogin,
                googleRegisterEnabled = if (d.has("google_register_enabled")) d.optBoolean("google_register_enabled") else googleLogin,
                emailOtpEnabled = d.optBoolean("email_otp_enabled", true),
                phoneOtpEnabled = d.optBoolean("phone_otp_enabled", true)
            )
        )
    }

    suspend fun getRegistrationSettings(): ApiResult<RegistrationSettings> {
        val res = execute("GET", "settings/registration")
        if (res is ApiResult.Failure) return res
        val d = unwrapData((res as ApiResult.Success).data.second)
        val policy = d.optJSONObject("password_policy")
        return ApiResult.Success(
            RegistrationSettings(
                minLength = policy?.optInt("min_length", 8) ?: 8,
                policyCode = policy?.optString("policy").orEmpty().ifBlank { "normal" },
                policyDescription = policy?.optString("description").orEmpty().ifBlank { "8 أحرف على الأقل" }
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
        val body = JSONObject()
            .put("identifier", identifier.trim())
            .put("password", password)
            .put("otp_mode", true)
        val res = execute("POST", "auth/login", body = body)
        if (res is ApiResult.Failure) return res
        val (status, json) = (res as ApiResult.Success).data
        val d = unwrapData(json)
        val challengeId = d.optString("challenge_id")
        return if (d.optBoolean("otp_required") || (status == 202 && challengeId.isNotBlank())) {
            ApiResult.Success(
                LoginOutcome.OtpRequired(
                    OtpChallenge(
                        challengeId = challengeId,
                        purpose = d.optString("purpose", "login"),
                        destinationMasked = d.optString("destination_masked").ifBlank { identifier },
                        channel = d.optString("channel", "sms"),
                        expiresInSeconds = d.optInt("expires_in", 300)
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
        if (normalized == "phone") body.put("phone", phone.trim()) else body.put("email", email.trim())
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
                challengeId = d.optString("challenge_id"),
                purpose = "registration_identity",
                destinationMasked = d.optString("destination_masked").ifBlank { if (normalized == "phone") phone else email },
                channel = d.optString("channel", normalized),
                expiresInSeconds = d.optInt("expires_in", 300),
                otpSkipped = d.optBoolean("otp_skipped", false)
            )
        )
    }

    suspend fun verifyOtp(challengeId: String, code: String): ApiResult<UserProfile?> {
        val body = JSONObject()
            .put("challenge_id", challengeId)
            .put("code", code.trim())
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
        val body = JSONObject()
            .put("method", method)
            .put("full_name", fullName.trim())
            .put("email", if (isPhone) "" else verifiedIdentity.trim())
            .put("phone", if (isPhone) verifiedIdentity.trim() else optionalPhone.trim())
            .put("password", password)
            .put("password_confirmation", passwordConfirmation)
        val res = execute("POST", "auth/registration/complete", body = body)
        if (res is ApiResult.Failure) return res
        return ApiResult.Success(parseUser((res as ApiResult.Success).data.second))
    }

    suspend fun logout() {
        execute("POST", "auth/logout")
        cookieMap.clear()
        sessionStore.clearSession()
    }

    suspend fun getBookings(): ApiResult<List<BookingItem>> {
        val res = execute("GET", "bookings")
        if (res is ApiResult.Failure) return res
        val arr = extractArray((res as ApiResult.Success).data.second, listOf("items", "bookings"))
        val items = buildList {
            for (i in 0 until arr.length()) {
                val o = arr.optJSONObject(i) ?: continue
                add(
                    BookingItem(
                        id = o.optString("id", i.toString()),
                        bookingCode = o.optString("booking_code").ifBlank { o.optString("reference", "#${o.optString("id")}") },
                        status = o.optString("status", "pending"),
                        originCity = o.optString("origin_city").ifBlank { o.optString("from_city") },
                        destinationCity = o.optString("destination_city").ifBlank { o.optString("to_city") },
                        travelDate = o.optString("travel_date").ifBlank { o.optString("departure_date") },
                        departureTime = o.optString("departure_time").take(5),
                        companyName = o.optString("company_name"),
                        totalAmount = o.optString("total_amount").ifBlank { o.optString("amount", "0") },
                        currency = o.optString("currency", "YER"),
                        passengersCount = o.optInt("passengers_count", 1)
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
