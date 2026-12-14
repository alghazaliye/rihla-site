package com.example.core.network

import com.example.BuildConfig
import com.example.core.config.NetworkConfig
import com.example.core.security.SessionStorage
import com.squareup.moshi.Moshi
import com.squareup.moshi.kotlin.reflect.KotlinJsonAdapterFactory
import kotlinx.coroutines.runBlocking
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
        val rawBase = baseUrlProvider()
        val requestUrl = if (rawBase.contains("index.php", ignoreCase = true) ||
            !rawBase.contains("YOUR_DOMAIN", ignoreCase = true)
        ) {
            rewriteToIndexRoute(original.url, normalizedBaseProvider())
        } else {
            original.url
        }

        val bearerToken = runBlocking { sessionStorage.getBearerToken() }
        val csrf = runBlocking { sessionStorage.getCsrfToken() }

        val built = buildRequestWithHeaders(
            original = original,
            requestUrl = requestUrl,
            bearerToken = bearerToken,
            csrfToken = csrf,
        )
        val response = chain.proceed(built)
        captureCsrfHeader(response)

        val route = requestUrl.queryParameter("route").orEmpty()
        if (response.code == 403 && route != "health") {
            val bodySnippet = runCatching { response.peekBody(4096).string() }.getOrDefault("")
            if (bodySnippet.contains("CSRF_VALIDATION_FAILED", ignoreCase = true)) {
                val refreshedCsrf = refreshCsrfFromHealth(chain, bearerToken)
                if (!refreshedCsrf.isNullOrBlank()) {
                    response.close()
                    val retried = buildRequestWithHeaders(
                        original = original,
                        requestUrl = requestUrl,
                        bearerToken = bearerToken,
                        csrfToken = refreshedCsrf,
                    )
                    val retryResponse = chain.proceed(retried)
                    captureCsrfHeader(retryResponse)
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
    ): okhttp3.Request {
        val builder = original.newBuilder()
            .url(requestUrl)
            .header("Accept", "application/json")

        val isMultipart = original.body is okhttp3.MultipartBody
        if (!isMultipart && original.header("Content-Type").isNullOrBlank()) {
            builder.header("Content-Type", "application/json")
        }

        if (!bearerToken.isNullOrBlank()) {
            builder.header("Authorization", "Bearer $bearerToken")
        }

        if (original.method.uppercase() in mutatingMethods && !csrfToken.isNullOrBlank()) {
            builder.header("X-CSRF-Token", csrfToken)
        }
        return builder.build()
    }

    private fun captureCsrfHeader(response: Response) {
        val newCsrf = response.header("X-CSRF-Token") ?: response.header("x-csrf-token")
        if (!newCsrf.isNullOrBlank()) {
            runBlocking { sessionStorage.saveCsrfToken(newCsrf) }
        }
    }

    private fun refreshCsrfFromHealth(chain: Interceptor.Chain, bearerToken: String?): String? {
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
        return runCatching {
            val healthResp = chain.proceed(reqBuilder.build())
            healthResp.use { resp ->
                val headerToken = resp.header("X-CSRF-Token") ?: resp.header("x-csrf-token")
                val bodyToken = Regex(""""csrf_token"\s*:\s*"([^"]+)"""")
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
        fun rewriteToIndexRoute(originalUrl: HttpUrl, normalizedBaseUrl: String): HttpUrl {
            val full = originalUrl.toString()
            val relativeAndQuery = full.removePrefix(normalizedBaseUrl)
            val routePath = relativeAndQuery.substringBefore("?").trimStart('/')
            val baseBuilder = normalizedBaseUrl.toHttpUrlOrNull()?.newBuilder()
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

    fun createRetrofit(okHttpClient: OkHttpClient, moshi: Moshi): Retrofit {
        return Retrofit.Builder()
            .baseUrl(NetworkConfig.normalizedBaseUrlForRetrofit())
            .client(okHttpClient)
            .addConverterFactory(MoshiConverterFactory.create(moshi))
            .build()
    }
}
