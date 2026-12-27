package com.example.core.network

import com.example.BuildConfig
import com.example.core.config.NetworkConfig
import com.example.core.security.SessionStorage
import com.squareup.moshi.JsonAdapter
import com.squareup.moshi.JsonReader
import com.squareup.moshi.JsonWriter
import com.squareup.moshi.Moshi
import com.squareup.moshi.kotlin.reflect.KotlinJsonAdapterFactory
import kotlinx.coroutines.runBlocking
import java.lang.reflect.Type
import okhttp3.Cookie
import okhttp3.CookieJar
import okhttp3.HttpUrl
import okhttp3.HttpUrl.Companion.toHttpUrlOrNull
import okhttp3.Interceptor
import okhttp3.OkHttpClient
import okhttp3.Response
import okhttp3.logging.HttpLoggingInterceptor
import retrofit2.Retrofit
import retrofit2.converter.moshi.MoshiConverterFactory
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.TimeUnit

class RihlaCookieJar(
    private val sessionStorage: SessionStorage,
) : CookieJar {
    private val cookieStore = ConcurrentHashMap<String, MutableList<Cookie>>()

    override fun saveFromResponse(url: HttpUrl, cookies: List<Cookie>) {
        if (cookies.isEmpty()) return
        val host = url.host
        val current = cookieStore.getOrPut(host) { mutableListOf() }
        synchronized(current) {
            for (incoming in cookies) {
                current.removeAll { it.name == incoming.name && it.path == incoming.path }
                if (incoming.expiresAt > System.currentTimeMillis()) {
                    current.add(incoming)
                }
            }
            val header = current.joinToString("; ") { "${it.name}=${it.value}" }
            runBlocking { sessionStorage.saveCookieHeader(header.ifBlank { null }) }
        }
    }

    override fun loadForRequest(url: HttpUrl): List<Cookie> {
        val now = System.currentTimeMillis()
        val host = url.host
        val current = cookieStore[host]
        if (current != null) {
            synchronized(current) {
                current.removeAll { it.expiresAt <= now }
                if (current.isNotEmpty()) return current.toList()
            }
        }
        val persistedHeader = runBlocking { sessionStorage.getCookieHeader() } ?: return emptyList()
        val hydrated = persistedHeader.split(";").mapNotNull { pair ->
            val idx = pair.indexOf('=')
            if (idx <= 0) return@mapNotNull null
            val name = pair.substring(0, idx).trim()
            val value = pair.substring(idx + 1).trim()
            Cookie.Builder().name(name).value(value).domain(host).build()
        }.toMutableList()
        if (hydrated.isNotEmpty()) {
            cookieStore.putIfAbsent(host, hydrated)
        }
        return hydrated.toList()
    }

    fun clear() {
        cookieStore.clear()
    }
}

class RihlaAuthCsrfInterceptor(
    private val sessionStorage: SessionStorage,
    private val baseUrlProvider: () -> String = { NetworkConfig.rawBaseUrl },
    private val normalizedBaseProvider: () -> String = { NetworkConfig.normalizedBaseUrlForRetrofit() },
) : Interceptor {

    private val mutatingMethods = setOf("POST", "PUT", "PATCH", "DELETE")

    override fun intercept(chain: Interceptor.Chain): Response {
        val original = chain.request()
        val normalizedBase = normalizedBaseProvider()
        val requestUrl = rewriteToIndexRoute(original.url, normalizedBase)

        val bearerToken = runBlocking { sessionStorage.getBearerToken() }
        val csrf = runBlocking { sessionStorage.getCsrfToken() }
        val deviceIdentifier = runBlocking { sessionStorage.getDeviceIdentifier() }

        val built = buildRequestWithHeaders(
            original = original,
            requestUrl = requestUrl,
            bearerToken = bearerToken,
            csrfToken = csrf,
            deviceIdentifier = deviceIdentifier,
        )
        val connectSec = NetworkConfig.connectTimeoutSeconds.coerceIn(5L, 120L).toInt()
        val readSec = NetworkConfig.responseTimeoutSeconds.coerceIn(5L, 300L).toInt()
        val configuredChain = chain
            .withConnectTimeout(connectSec, TimeUnit.SECONDS)
            .withReadTimeout(readSec, TimeUnit.SECONDS)
            .withWriteTimeout(readSec, TimeUnit.SECONDS)

        val route = requestUrl.queryParameter("route").orEmpty()
        val maxRetries = if (isSafeForTransientGetRetry(built.method, route)) {
            NetworkConfig.retryMaxAttempts.coerceIn(0, 3)
        } else {
            0
        }
        var attempt = 0
        var response: Response
        while (true) {
            try {
                response = configuredChain.proceed(built)
                if (attempt < maxRetries && response.code in TRANSIENT_HTTP_CODES) {
                    response.close()
                    attempt++
                    continue
                }
                break
            } catch (io: java.io.IOException) {
                if (attempt < maxRetries && io !is HostingSecurityChallengeException) {
                    attempt++
                    continue
                }
                RihlaNetLog.e("${built.method} $requestUrl failed: ${io::class.java.simpleName}: ${io.message}", io)
                throw io
            } catch (t: Throwable) {
                RihlaNetLog.e("${built.method} $requestUrl failed: ${t::class.java.simpleName}: ${t.message}", t)
                throw t
            }
        }
        val contentType = response.body?.contentType()
        val isHtmlResponse = contentType?.subtype.equals("html", ignoreCase = true)
        if (isHtmlResponse) {
            val htmlSnippet = runCatching { response.peekBody(1024).string() }.getOrDefault("")
            val isSecurityChallenge = htmlSnippet.contains("Security Check Required", ignoreCase = true) ||
                htmlSnippet.contains("405 Not Allowed", ignoreCase = true) ||
                htmlSnippet.contains("nginx", ignoreCase = true)
            if (isSecurityChallenge) {
                RihlaNetLog.w("Hosting security challenge/HTML intercepted on ${built.method} $requestUrl (HTTP ${response.code})")
                response.close()
                throw HostingSecurityChallengeException("Hosting WAF returned HTML challenge (HTTP ${response.code})")
            }
        }
        captureCsrfFromResponse(response)

        if (!response.isSuccessful || route.equals("health", ignoreCase = true)) {
            val snippet = runCatching { response.peekBody(1024).string() }.getOrDefault("")
            val safeSnippet = snippet.replace(CSRF_BODY_REGEX, "\"csrf_token\":\"[REDACTED]\"")
            RihlaNetLog.d("${built.method} $requestUrl -> HTTP ${response.code} body=${safeSnippet.take(500)}")
        }

        if (response.code == 403 && route != "health") {
            val bodySnippet = runCatching { response.peekBody(4096).string() }.getOrDefault("")
            if (bodySnippet.contains("CSRF_VALIDATION_FAILED", ignoreCase = true)) {
                val refreshedCsrf = refreshCsrfFromHealth(configuredChain, bearerToken, deviceIdentifier)
                // NEVER automatically retry high-risk payment or booking creation mutations.
                if (!refreshedCsrf.isNullOrBlank() && isSafeForCsrfRetry(original.method, route)) {
                    response.close()
                    val retried = buildRequestWithHeaders(
                        original = original,
                        requestUrl = requestUrl,
                        bearerToken = bearerToken,
                        csrfToken = refreshedCsrf,
                        deviceIdentifier = deviceIdentifier,
                    )
                    val retryResponse = configuredChain.proceed(retried)
                    captureCsrfFromResponse(retryResponse)
                    return retryResponse
                }
            }
        }
        return response
    }

    private fun buildRequestWithHeaders(
        original: okhttp3.Request,
        requestUrl: HttpUrl,
        bearerToken: String?,
        csrfToken: String?,
        deviceIdentifier: String,
    ): okhttp3.Request {
        val builder = original.newBuilder()
            .url(requestUrl)
            .header("Accept", "application/json")

        val hasBody = original.body != null
        val isMultipart = original.body is okhttp3.MultipartBody
        if (hasBody && !isMultipart && original.header("Content-Type").isNullOrBlank()) {
            builder.header("Content-Type", "application/json")
        }

        if (!bearerToken.isNullOrBlank()) {
            builder.header("Authorization", "Bearer $bearerToken")
        }

        if (deviceIdentifier.isNotBlank()) {
            builder.header("X-Device-Id", deviceIdentifier)
        }

        if (original.method.uppercase() in mutatingMethods && !csrfToken.isNullOrBlank()) {
            builder.header("X-CSRF-Token", csrfToken)
        }
        return builder.build()
    }

    private fun captureCsrfFromResponse(response: Response) {
        val headerCsrf = response.header("X-CSRF-Token") ?: response.header("x-csrf-token")
        if (!headerCsrf.isNullOrBlank()) {
            runBlocking { sessionStorage.saveCsrfToken(headerCsrf) }
            return
        }
        if (response.isSuccessful) {
            val snippet = runCatching { response.peekBody(8192).string() }.getOrNull().orEmpty()
            val bodyCsrf = CSRF_BODY_REGEX.find(snippet)?.groupValues?.getOrNull(1)
            if (!bodyCsrf.isNullOrBlank()) {
                runBlocking { sessionStorage.saveCsrfToken(bodyCsrf) }
            }
        }
    }

    private fun refreshCsrfFromHealth(
        chain: Interceptor.Chain,
        bearerToken: String?,
        deviceIdentifier: String,
    ): String? {
        val healthBase = normalizedBaseProvider().toHttpUrlOrNull() ?: return null
        val healthUrl = healthBase.newBuilder()
            .addPathSegment("index.php")
            .query(null)
            .addQueryParameter("route", "health")
            .build()
        val reqBuilder = okhttp3.Request.Builder()
            .url(healthUrl)
            .get()
            .header("Accept", "application/json")
        if (!bearerToken.isNullOrBlank()) {
            reqBuilder.header("Authorization", "Bearer $bearerToken")
        }
        if (deviceIdentifier.isNotBlank()) {
            reqBuilder.header("X-Device-Id", deviceIdentifier)
        }
        return runCatching {
            val healthResp = chain.proceed(reqBuilder.build())
            healthResp.use { resp ->
                val headerToken = resp.header("X-CSRF-Token") ?: resp.header("x-csrf-token")
                val bodyToken = CSRF_BODY_REGEX
                    .find(resp.body?.string().orEmpty())
                    ?.groupValues
                    ?.getOrNull(1)
                val token = headerToken?.takeIf { it.isNotBlank() } ?: bodyToken
                if (!token.isNullOrBlank()) {
                    runBlocking { sessionStorage.saveCsrfToken(token) }
                }
                token
            }
        }.getOrNull()
    }

    companion object {
        private val CSRF_BODY_REGEX = Regex(""""csrf_token"\s*:\s*"([^"]+)"""")
        private val TRANSIENT_HTTP_CODES = setOf(502, 503, 504)

        fun isSafeForTransientGetRetry(method: String, route: String): Boolean {
            val upper = method.uppercase()
            if (upper != "GET" && upper != "HEAD") return false
            val normalizedRoute = route.trim().trimStart('/').lowercase()
            if (normalizedRoute.startsWith("payments/")) return false
            return true
        }

        fun isSafeForCsrfRetry(method: String, route: String): Boolean {
            if (method.uppercase() == "GET" || method.uppercase() == "HEAD") return true
            val normalizedRoute = route.trim().trimStart('/').lowercase()
            if (normalizedRoute == "bookings") return false
            if (normalizedRoute.contains("/payments/")) return false
            return true
        }

        fun rewriteToIndexRoute(originalUrl: HttpUrl, normalizedBaseUrl: String): HttpUrl {
            if (originalUrl.encodedPath.endsWith("/index.php", ignoreCase = true) &&
                !originalUrl.queryParameter("route").isNullOrBlank()
            ) {
                return originalUrl
            }
            val ensuredBase = if (normalizedBaseUrl.endsWith("/")) normalizedBaseUrl else "$normalizedBaseUrl/"
            val full = originalUrl.toString()
            val relativeAndQuery = if (full.startsWith(ensuredBase, ignoreCase = true)) {
                full.substring(ensuredBase.length)
            } else {
                originalUrl.encodedPath.trimStart('/')
            }
            val routePath = relativeAndQuery
                .substringBefore("?")
                .trimStart('/')
                .removePrefix("api/v1/")
                .removePrefix("API/V1/")
            val baseBuilder = ensuredBase.toHttpUrlOrNull()?.newBuilder()
                ?: originalUrl.newBuilder().query(null)

            val rewritten = baseBuilder
                .addPathSegment("index.php")
                .query(null)
                .addQueryParameter("route", routePath)

            for (i in 0 until originalUrl.querySize) {
                val key = originalUrl.queryParameterName(i)
                val value = originalUrl.queryParameterValue(i)
                if (key != "route") {
                    rewritten.addQueryParameter(key, value)
                }
            }
            return rewritten.build()
        }
    }
}

object RetrofitProvider {
    fun createMoshi(): Moshi = Moshi.Builder()
        .add(PhpLenientPrimitivesFactory())
        .addLast(KotlinJsonAdapterFactory())
        .build()

    fun createOkHttpClient(
        cookieJar: RihlaCookieJar,
        sessionStorage: SessionStorage,
    ): OkHttpClient {
        val logging = HttpLoggingInterceptor().apply {
            level = if (BuildConfig.DEBUG) {
                HttpLoggingInterceptor.Level.BASIC
            } else {
                HttpLoggingInterceptor.Level.NONE
            }
            redactHeader("Authorization")
            redactHeader("Cookie")
            redactHeader("Set-Cookie")
            redactHeader("X-CSRF-Token")
        }

        return OkHttpClient.Builder()
            .cookieJar(cookieJar)
            .addInterceptor(RihlaAuthCsrfInterceptor(sessionStorage))
            .addInterceptor(logging)
            .connectTimeout(NetworkConfig.CONNECT_TIMEOUT_SECONDS, TimeUnit.SECONDS)
            .readTimeout(NetworkConfig.READ_TIMEOUT_SECONDS, TimeUnit.SECONDS)
            .writeTimeout(NetworkConfig.WRITE_TIMEOUT_SECONDS, TimeUnit.SECONDS)
            // Prevent automatic retry of mutating requests such as POST bookings on timeout
            .retryOnConnectionFailure(false)
            .build()
    }

    fun createMediaOkHttpClient(cookieJar: RihlaCookieJar): OkHttpClient {
        val logging = HttpLoggingInterceptor().apply {
            level = if (BuildConfig.DEBUG) {
                HttpLoggingInterceptor.Level.BASIC
            } else {
                HttpLoggingInterceptor.Level.NONE
            }
            redactHeader("Authorization")
            redactHeader("Cookie")
            redactHeader("Set-Cookie")
        }

        return OkHttpClient.Builder()
            .cookieJar(cookieJar)
            .addInterceptor { chain ->
                val req = chain.request().newBuilder()
                    .header("Accept", "image/*,*/*;q=0.8")
                    .build()
                chain.proceed(req)
            }
            .addInterceptor(logging)
            .connectTimeout(NetworkConfig.CONNECT_TIMEOUT_SECONDS, TimeUnit.SECONDS)
            .readTimeout(NetworkConfig.READ_TIMEOUT_SECONDS, TimeUnit.SECONDS)
            .followRedirects(true)
            .followSslRedirects(true)
            .build()
    }

    fun createRetrofit(okHttpClient: OkHttpClient, moshi: Moshi): Retrofit {
        return Retrofit.Builder()
            .baseUrl(NetworkConfig.normalizedBaseUrlForRetrofit())
            .client(okHttpClient)
            .addConverterFactory(MoshiConverterFactory.create(moshi))
            .build()
    }
}

private class PhpLenientPrimitivesFactory : JsonAdapter.Factory {
    override fun create(
        type: Type,
        annotations: MutableSet<out Annotation>,
        moshi: Moshi,
    ): JsonAdapter<*>? {
        if (annotations.isNotEmpty()) return null
        return when (type) {
            String::class.java -> LenientStringAdapter()
            Boolean::class.javaPrimitiveType -> LenientBooleanAdapter(nullable = false)
            Boolean::class.javaObjectType -> LenientBooleanAdapter(nullable = true)
            Int::class.javaPrimitiveType -> LenientIntAdapter(nullable = false)
            Int::class.javaObjectType -> LenientIntAdapter(nullable = true)
            Long::class.javaPrimitiveType -> LenientLongAdapter(nullable = false)
            Long::class.javaObjectType -> LenientLongAdapter(nullable = true)
            Double::class.javaPrimitiveType -> LenientDoubleAdapter(nullable = false)
            Double::class.javaObjectType -> LenientDoubleAdapter(nullable = true)
            else -> null
        }
    }

    private class LenientStringAdapter : JsonAdapter<String?>() {
        override fun fromJson(reader: JsonReader): String? {
            return when (reader.peek()) {
                JsonReader.Token.NULL -> {
                    reader.nextNull<Any?>()
                    null
                }
                JsonReader.Token.STRING, JsonReader.Token.NUMBER -> reader.nextString()
                JsonReader.Token.BOOLEAN -> reader.nextBoolean().toString()
                else -> {
                    reader.skipValue()
                    null
                }
            }
        }

        override fun toJson(writer: JsonWriter, value: String?) {
            if (value == null) writer.nullValue() else writer.value(value)
        }
    }

    private class LenientBooleanAdapter(private val nullable: Boolean) : JsonAdapter<Boolean?>() {
        override fun fromJson(reader: JsonReader): Boolean? {
            return when (reader.peek()) {
                JsonReader.Token.NULL -> {
                    reader.nextNull<Any?>()
                    if (nullable) null else false
                }
                JsonReader.Token.BOOLEAN -> reader.nextBoolean()
                JsonReader.Token.NUMBER -> reader.nextDouble() != 0.0
                JsonReader.Token.STRING -> {
                    val s = reader.nextString().trim().lowercase()
                    when {
                        s.isEmpty() && nullable -> null
                        s in setOf("1", "true", "yes", "on") -> true
                        s in setOf("0", "false", "no", "off", "") -> false
                        else -> s.toDoubleOrNull()?.let { it != 0.0 } ?: false
                    }
                }
                else -> {
                    reader.skipValue()
                    if (nullable) null else false
                }
            }
        }

        override fun toJson(writer: JsonWriter, value: Boolean?) {
            if (value == null) writer.nullValue() else writer.value(value)
        }
    }

    private class LenientIntAdapter(private val nullable: Boolean) : JsonAdapter<Int?>() {
        override fun fromJson(reader: JsonReader): Int? {
            return when (reader.peek()) {
                JsonReader.Token.NULL -> {
                    reader.nextNull<Any?>()
                    if (nullable) null else 0
                }
                JsonReader.Token.NUMBER -> {
                    val raw = reader.nextString().trim()
                    raw.toIntOrNull() ?: raw.toDoubleOrNull()?.toInt() ?: if (nullable) null else 0
                }
                JsonReader.Token.STRING -> {
                    val raw = reader.nextString().trim()
                    if (raw.isEmpty() && nullable) null
                    else raw.toIntOrNull() ?: raw.toDoubleOrNull()?.toInt() ?: if (nullable) null else 0
                }
                JsonReader.Token.BOOLEAN -> if (reader.nextBoolean()) 1 else 0
                else -> {
                    reader.skipValue()
                    if (nullable) null else 0
                }
            }
        }

        override fun toJson(writer: JsonWriter, value: Int?) {
            if (value == null) writer.nullValue() else writer.value(value)
        }
    }

    private class LenientLongAdapter(private val nullable: Boolean) : JsonAdapter<Long?>() {
        override fun fromJson(reader: JsonReader): Long? {
            return when (reader.peek()) {
                JsonReader.Token.NULL -> {
                    reader.nextNull<Any?>()
                    if (nullable) null else 0L
                }
                JsonReader.Token.NUMBER -> {
                    val raw = reader.nextString().trim()
                    raw.toLongOrNull() ?: raw.toDoubleOrNull()?.toLong() ?: if (nullable) null else 0L
                }
                JsonReader.Token.STRING -> {
                    val raw = reader.nextString().trim()
                    if (raw.isEmpty() && nullable) null
                    else raw.toLongOrNull() ?: raw.toDoubleOrNull()?.toLong() ?: if (nullable) null else 0L
                }
                JsonReader.Token.BOOLEAN -> if (reader.nextBoolean()) 1L else 0L
                else -> {
                    reader.skipValue()
                    if (nullable) null else 0L
                }
            }
        }

        override fun toJson(writer: JsonWriter, value: Long?) {
            if (value == null) writer.nullValue() else writer.value(value)
        }
    }

    private class LenientDoubleAdapter(private val nullable: Boolean) : JsonAdapter<Double?>() {
        override fun fromJson(reader: JsonReader): Double? {
            return when (reader.peek()) {
                JsonReader.Token.NULL -> {
                    reader.nextNull<Any?>()
                    if (nullable) null else 0.0
                }
                JsonReader.Token.NUMBER -> reader.nextDouble()
                JsonReader.Token.STRING -> {
                    val raw = reader.nextString().trim()
                    if (raw.isEmpty() && nullable) null
                    else raw.toDoubleOrNull() ?: if (nullable) null else 0.0
                }
                JsonReader.Token.BOOLEAN -> if (reader.nextBoolean()) 1.0 else 0.0
                else -> {
                    reader.skipValue()
                    if (nullable) null else 0.0
                }
            }
        }

        override fun toJson(writer: JsonWriter, value: Double?) {
            if (value == null) writer.nullValue() else writer.value(value)
        }
    }
}
