package com.example

import com.example.core.network.ApiResult
import com.example.core.network.RihlaAuthCsrfInterceptor
import com.example.core.network.RihlaCookieJar
import com.example.core.security.SessionStorage
import com.example.data.remote.RihlaApiService
import com.example.data.repository.LoginOutcome
import com.example.data.repository.RihlaRepositoryImpl
import com.example.domain.model.AppLanguage
import com.example.domain.model.ThemeMode
import com.squareup.moshi.Moshi
import com.squareup.moshi.kotlin.reflect.KotlinJsonAdapterFactory
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.test.runTest
import okhttp3.Interceptor
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Protocol
import okhttp3.Response
import okhttp3.ResponseBody.Companion.toResponseBody
import okio.Buffer
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import retrofit2.Retrofit
import retrofit2.converter.moshi.MoshiConverterFactory

class RihlaApiContractTest {

    private data class RecordedCall(
        val method: String,
        val route: String?,
        val authorization: String?,
        val csrfHeader: String?,
        val contentType: String?,
        val bodyText: String,
    )

    private class FakeSessionStorage : SessionStorage {
        private val lang = MutableStateFlow(AppLanguage.ARABIC)
        private val theme = MutableStateFlow(ThemeMode.SYSTEM)
        var bearerToken: String? = null
        var csrfToken: String? = null
        var cookieHeader: String? = null

        override val languageFlow: Flow<AppLanguage> = lang
        override suspend fun getLanguage(): AppLanguage = lang.value
        override suspend fun setLanguage(language: AppLanguage) { lang.value = language }
        override val themeModeFlow: Flow<ThemeMode> = theme
        override suspend fun setThemeMode(mode: ThemeMode) { theme.value = mode }
        override suspend fun saveBearerToken(token: String?) { bearerToken = token }
        override suspend fun getBearerToken(): String? = bearerToken
        override suspend fun saveCsrfToken(token: String?) { csrfToken = token }
        override suspend fun getCsrfToken(): String? = csrfToken
        override suspend fun saveCookieHeader(cookieHeader: String?) { this.cookieHeader = cookieHeader }
        override suspend fun getCookieHeader(): String? = cookieHeader
        override suspend fun clearSession() {
            bearerToken = null
            csrfToken = null
            cookieHeader = null
        }
    }

    private fun buildWireRepo(
        handler: (RecordedCall) -> Pair<Int, String>,
    ): Pair<RihlaRepositoryImpl, MutableList<RecordedCall>> {
        val calls = mutableListOf<RecordedCall>()
        val storage = FakeSessionStorage()
        val cookieJar = RihlaCookieJar(storage)

        val mockServerInterceptor = Interceptor { chain ->
            val req = chain.request()
            val bodyBuf = Buffer()
            req.body?.writeTo(bodyBuf)
            val recorded = RecordedCall(
                method = req.method,
                route = req.url.queryParameter("route"),
                authorization = req.header("Authorization"),
                csrfHeader = req.header("X-CSRF-Token"),
                contentType = req.header("Content-Type") ?: req.body?.contentType()?.toString(),
                bodyText = bodyBuf.readUtf8(),
            )
            calls.add(recorded)
            val (code, json) = handler(recorded)
            Response.Builder()
                .request(req)
                .protocol(Protocol.HTTP_1_1)
                .code(code)
                .message(if (code in 200..299) "OK" else "ERR")
                .body(json.toResponseBody("application/json".toMediaType()))
                .build()
        }

        val client = OkHttpClient.Builder()
            .cookieJar(cookieJar)
            .addInterceptor(
                RihlaAuthCsrfInterceptor(
                    sessionStorage = storage,
                    baseUrlProvider = { "http://100.88.166.4:8081/rihla-site/api/v1/index.php" },
                    normalizedBaseProvider = { "http://100.88.166.4:8081/rihla-site/api/v1/" },
                ),
            )
            .addInterceptor(mockServerInterceptor)
            .build()

        val moshi = Moshi.Builder().addLast(KotlinJsonAdapterFactory()).build()
        val api = Retrofit.Builder()
            .baseUrl("http://100.88.166.4:8081/rihla-site/api/v1/")
            .client(client)
            .addConverterFactory(MoshiConverterFactory.create(moshi))
            .build()
            .create(RihlaApiService::class.java)

        return RihlaRepositoryImpl(
            api = api,
            sessionStorage = storage,
            cookieJar = cookieJar,
            isConfiguredProvider = { true },
        ) to calls
    }

    @Test
    fun `login triggers POST auth token with csrf and unwraps real php envelopes for profile, receipt, and cancel`() = runTest {
        val (repo, calls) = buildWireRepo { call ->
            200 to when (call.route) {
                "auth/login" -> """
                    {
                      "success": true,
                      "data": {
                        "csrf_token": "csrf-from-login",
                        "user": { "id": "u1", "full_name": "سارة خالد", "email": "sara@rihla.test" }
                      }
                    }
                """.trimIndent()
                "auth/token" -> """
                    {
                      "success": true,
                      "data": {
                        "token": "bearer-30-days",
                        "expires_at": "2027-01-07"
                      }
                    }
                """.trimIndent()
                "notifications/n-1/read" -> """{"success":true,"data":null}"""
                "auth/me/profile-image" -> """{"success":true,"data":{"media":{"id":"m1","path":"uploads/u1.jpg"},"user":{"id":"u1","full_name":"سارة خالد","email":"sara@rihla.test","profile_image_path":"uploads/u1.jpg"}}}"""
                "bookings/b-1/receipt" -> """{"success":true,"data":{"media":{"id":"m2","path":"uploads/receipt.jpg"}}}"""
                "bookings/b-1" -> """{"success":true,"data":{"booking":{"id":"b-1","booking_number":"RHL-1","status":"pending","status_label":"قيد المراجعة"}}}"""
                "bookings/b-1/cancel" -> """{"success":true,"data":{"booking":{"id":"b-1","booking_number":"RHL-1","status":"cancelled","status_label":"ملغي"}}}"""
                else -> """{"success":true,"data":{}}"""
            }
        }

        val loginRes = repo.login("sara@rihla.test", "Password123")
        assertTrue(loginRes is ApiResult.Success && loginRes.data is LoginOutcome.Authenticated)
        assertEquals(listOf("auth/login", "auth/token"), calls.map { it.route })
        assertEquals("csrf-from-login", calls[1].csrfHeader)
        assertTrue(calls[1].bodyText.contains("تطبيق رحلة Android"))

        val readRes = repo.markNotificationRead("n-1")
        assertTrue(readRes is ApiResult.Success)
        val notifCall = calls.last()
        assertEquals("PUT", notifCall.method)
        assertEquals("notifications/n-1/read", notifCall.route)
        assertEquals("Bearer bearer-30-days", notifCall.authorization)
        assertEquals("csrf-from-login", notifCall.csrfHeader)
        assertTrue(notifCall.contentType?.contains("application/json") == true)

        val avatarRes = repo.uploadProfileImage(byteArrayOf(1, 2, 3), "avatar.jpg", "image/jpeg")
        assertTrue(avatarRes is ApiResult.Success)
        val avatarCall = calls.last()
        assertEquals("POST", avatarCall.method)
        assertEquals("auth/me/profile-image", avatarCall.route)
        assertTrue(avatarCall.bodyText.contains("""name="file""""))

        val receiptRes = repo.submitPaymentProof(
            bookingId = "b-1",
            paymentChannelCode = "bank_transfer",
            bankAccountId = "bank-1",
            transferReference = "TRF-99",
            receiptBytes = byteArrayOf(4, 5, 6),
            receiptFileName = "receipt.jpg",
            receiptMimeType = "image/jpeg",
        )
        assertTrue(receiptRes is ApiResult.Success)
        val receiptCall = calls[calls.size - 2]
        assertEquals("POST", receiptCall.method)
        assertEquals("bookings/b-1/receipt", receiptCall.route)
        assertTrue(receiptCall.bodyText.contains("""name="file""""))
        assertTrue(receiptCall.bodyText.contains("""name="bank_id""""))
        assertTrue(receiptCall.bodyText.contains("""name="reference_number""""))
        assertEquals("bookings/b-1", calls.last().route)

        val cancelRes = repo.cancelBooking("b-1", "تغيير الخطة")
        assertTrue(cancelRes is ApiResult.Success)
        val cancelCall = calls.last()
        assertEquals("POST", cancelCall.method)
        assertEquals("bookings/b-1/cancel", cancelCall.route)
        assertTrue(cancelCall.bodyText.contains("تغيير الخطة"))
    }

    @Test
    fun `csrf mismatch retries via health once and resetPassword sends password key`() = runTest {
        var resetAttempt = 0
        val (repo, calls) = buildWireRepo { call ->
            when (call.route) {
                "auth/password/reset" -> {
                    resetAttempt++
                    if (resetAttempt == 1) {
                        403 to """{"success":false,"error_code":"CSRF_VALIDATION_FAILED","message":"CSRF invalid"}"""
                    } else {
                        200 to """{"success":true,"message":"تم تغيير كلمة المرور"}"""
                    }
                }
                "health" -> 200 to """{"success":true,"data":{"status":"ok","csrf_token":"fresh-csrf-77"}}"""
                else -> 200 to """{"success":true,"data":{}}"""
            }
        }

        val res = repo.resetPassword(challengeId = "ch-1", newPassword = "NewPassword123")
        assertTrue(res is ApiResult.Success)
        assertEquals(listOf("auth/password/reset", "health", "auth/password/reset"), calls.map { it.route })
        assertEquals("fresh-csrf-77", calls.last().csrfHeader)
        assertTrue(calls.last().bodyText.contains(""""password":"NewPassword123""""))
    }
}
