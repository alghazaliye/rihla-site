package com.example

import com.example.core.network.ApiResult
import com.example.core.network.RetrofitProvider
import com.example.core.network.RihlaAuthCsrfInterceptor
import com.example.core.network.RihlaCookieJar
import com.example.core.security.SessionStorage
import com.example.data.remote.RihlaApiService
import com.example.data.repository.LoginOutcome
import com.example.data.repository.RihlaRepositoryImpl
import com.example.domain.model.AppLanguage
import com.example.domain.model.SeatOccupantGender
import com.example.domain.model.SeatStatus
import com.example.domain.model.ThemeMode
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

        val moshi = RetrofitProvider.createMoshi()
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

    @Test
    fun `searchTrips and tripDetail deserialize object and string gallery_images without Moshi errors`() = runTest {
        val (repo, _) = buildWireRepo { call ->
            200 to when (call.route) {
                "trips/search" -> """
                    {
                      "success": true,
                      "data": {
                        "items": [
                          {
                            "id": "27",
                            "company_name": "شركة المتصدار",
                            "origin_name": "صنعاء",
                            "destination_name": "جدة",
                            "departure_at": "2026-12-14 22:14:00",
                            "amount": 50000,
                            "currency_symbol": "ر.ي",
                            "available_seats": 40,
                            "gallery_images": [
                              {"id": 1, "image_path": "uploads/bus1.jpg", "caption": "منظر داخلي"},
                              {"url": "https://cdn.rihla.app/bus2.jpg"},
                              "uploads/bus3.jpg"
                            ]
                          }
                        ]
                      }
                    }
                """.trimIndent()
                "trips/27" -> """
                    {
                      "success": true,
                      "data": {
                        "item": {
                          "id": "27",
                          "company_name": "شركة المتصدار",
                          "origin_name": "صنعاء",
                          "destination_name": "جدة",
                          "departure_at": "2026-12-14 22:14:00",
                          "amount": 50000,
                          "currency_symbol": "ر.ي",
                          "available_seats": 40,
                          "gallery_images": [
                            {"path": "/uploads/detail1.jpg"}
                          ],
                          "amenities": [
                            {"name_ar": "تكييف مركزي"}
                          ],
                          "policies": [
                            {"title": "الحضور قبل الموعد بـ 30 دقيقة"}
                          ]
                        }
                      }
                    }
                """.trimIndent()
                else -> """{"success":true,"data":{}}"""
            }
        }

        val searchRes = repo.searchTrips("1", "2", "2026-12-14", 1)
        assertTrue(searchRes is ApiResult.Success)
        val trips = (searchRes as ApiResult.Success).data
        assertEquals(1, trips.size)
        assertEquals(3, trips[0].galleryImages.size)
        assertEquals("https://cdn.rihla.app/bus2.jpg", trips[0].galleryImages[1])

        val detailRes = repo.getTripDetail("27")
        assertTrue(detailRes is ApiResult.Success)
        val detail = (detailRes as ApiResult.Success).data
        assertEquals(1, detail.summary.galleryImages.size)
        assertEquals(listOf("تكييف مركزي"), detail.amenities)
        assertEquals(listOf("الحضور قبل الموعد بـ 30 دقيقة"), detail.policies)
    }

    @Test
    fun `getSeatMap deserializes numeric PHP booleans and string numbers without Moshi errors`() = runTest {
        val (repo, _) = buildWireRepo { call ->
            200 to when (call.route) {
                "trips/27/seats" -> """
                    {
                      "success": 1,
                      "data": {
                        "trip_id": 27,
                        "segment_id": 9,
                        "driver_on_left": 1,
                        "has_doors_metadata": 0,
                        "items": [
                          {
                            "id": 101,
                            "seat_code": "1",
                            "seat_row": "1",
                            "column_code": "L1",
                            "seat_type": "standard",
                            "seat_is_available": 1,
                            "is_booked": 0
                          },
                          {
                            "id": 102,
                            "seat_code": "2",
                            "seat_row": 1,
                            "column_code": "R1",
                            "seat_is_available": 0,
                            "is_booked": 1,
                            "seat_gender": "male"
                          },
                          {
                            "id": 103,
                            "seat_code": "3",
                            "seat_row": 1,
                            "column_code": "R2",
                            "seat_is_available": "0",
                            "is_booked": "0"
                          }
                        ]
                      }
                    }
                """.trimIndent()
                else -> """{"success":true,"data":{}}"""
            }
        }

        val res = repo.getSeatMap("27", "9")
        assertTrue(res is ApiResult.Success)
        val seatMap = (res as ApiResult.Success).data
        assertEquals(3, seatMap.seats.size)
        assertEquals(SeatStatus.AVAILABLE, seatMap.seats[0].status)
        assertEquals("101", seatMap.seats[0].id)
        assertEquals(1, seatMap.seats[0].row)
        assertEquals(SeatStatus.RESERVED, seatMap.seats[1].status)
        assertEquals(SeatOccupantGender.MALE, seatMap.seats[1].occupantGender)
        assertEquals(SeatStatus.UNAVAILABLE, seatMap.seats[2].status)
    }

    @Test
    fun `getNotifications deserializes numeric ids, reference_id, and null read_at cleanly`() = runTest {
        val (repo, _) = buildWireRepo { call ->
            200 to when (call.route) {
                "notifications" -> """
                    {
                      "success": true,
                      "data": {
                        "unread_count": 1,
                        "items": [
                          {
                            "id": 401,
                            "type": "booking_confirmed",
                            "title_ar": "تم تأكيد حجزك",
                            "body_ar": "الحجز رقم RHL-2026 مؤكد وجاهز.",
                            "reference_type": "booking",
                            "reference_id": 88,
                            "read_at": null,
                            "created_at": "2026-12-13 10:30:00"
                          },
                          {
                            "id": 402,
                            "type": "payment_received",
                            "title": "Payment verified",
                            "body": "Receipt accepted.",
                            "reference_type": "payment",
                            "reference_id": "89",
                            "read_at": "2026-12-13 11:00:00",
                            "created_at": "2026-12-13 10:45:00"
                          }
                        ]
                      }
                    }
                """.trimIndent()
                else -> """{"success":true,"data":{}}"""
            }
        }

        val res = repo.getNotifications()
        assertTrue(res is ApiResult.Success)
        val list = (res as ApiResult.Success).data
        assertEquals(2, list.size)
        assertEquals("401", list[0].id)
        assertEquals("booking_confirmed", list[0].type)
        assertEquals("booking", list[0].referenceType)
        assertEquals("88", list[0].referenceId)
        assertEquals(false, list[0].isRead)
        assertEquals("402", list[1].id)
        assertEquals(true, list[1].isRead)
    }

    @Test
    fun `getUpcomingTrips enriches trips missing galleryImages or logo from website companies catalog`() = runTest {
        val (repo, calls) = buildWireRepo { call ->
            200 to when (call.route) {
                "trips/upcoming" -> """
                    {
                      "success": true,
                      "data": {
                        "items": [
                          {
                            "id": "27",
                            "company_id": "5",
                            "company_name": "شركة المتصدار",
                            "origin_name": "صنعاء",
                            "destination_name": "جدة",
                            "departure_at": "2026-12-20 22:14:00",
                            "amount": 50000,
                            "currency_symbol": "ر.ي",
                            "available_seats": 40
                          }
                        ]
                      }
                    }
                """.trimIndent()
                "companies" -> """
                    {
                      "success": true,
                      "data": {
                        "items": [
                          {
                            "id": 5,
                            "trade_name": "شركة المتصدار",
                            "logo_path": "uploads/companies/logo5.png",
                            "cover_image_path": "uploads/companies/cover5.jpg",
                            "gallery_images": [
                              {"image_path": "uploads/companies/bus5.jpg"}
                            ]
                          }
                        ]
                      }
                    }
                """.trimIndent()
                else -> """{"success":true,"data":{}}"""
            }
        }

        val firstRes = repo.getUpcomingTrips(20)
        assertTrue(firstRes is ApiResult.Success)
        val firstTrip = (firstRes as ApiResult.Success).data.single()
        assertEquals(
            "http://100.88.166.4:8081/rihla-site/uploads/companies/logo5.png",
            firstTrip.carrierLogoUrl,
        )
        assertEquals(
            listOf(
                "http://100.88.166.4:8081/rihla-site/uploads/companies/bus5.jpg",
                "http://100.88.166.4:8081/rihla-site/uploads/companies/cover5.jpg",
            ),
            firstTrip.galleryImages,
        )

        // Second call uses cached companies without re-hitting GET companies
        val secondRes = repo.getUpcomingTrips(20)
        assertTrue(secondRes is ApiResult.Success)
        assertEquals(listOf("trips/upcoming", "companies", "trips/upcoming"), calls.map { it.route })
    }

    @Test
    fun `getCompanyRatings and submitBookingReview hit real endpoints cleanly`() = runTest {
        val (repo, calls) = buildWireRepo { call ->
            200 to when (call.route) {
                "companies" -> """
                    {
                      "success": 1,
                      "data": {
                        "items": [
                          {
                            "id": 7,
                            "trade_name": "شركة الأمانة",
                            "bus_types": ["tourist", "vip"],
                            "rating": 4.9,
                            "rating_count": 18,
                            "completed_trips_count": 12
                          }
                        ]
                      }
                    }
                """.trimIndent()
                "bookings/b-10/review" -> """
                    {
                      "success": 1,
                      "message": "تم حفظ تقييمك بنجاح",
                      "data": {
                        "review": {
                          "id": 51,
                          "trip_id": 27,
                          "rating": 5,
                          "company_rating": 5,
                          "agent_rating": 4,
                          "recommendation": 1
                        }
                      }
                    }
                """.trimIndent()
                else -> """{"success":1,"data":{}}"""
            }
        }

        val companiesRes = repo.getCompanyRatings()
        assertTrue(companiesRes is ApiResult.Success)
        val companies = (companiesRes as ApiResult.Success).data
        assertEquals(1, companies.size)
        assertEquals("7", companies[0].id)
        assertEquals(4.9, companies[0].rating!!, 0.01)
        assertEquals(18, companies[0].ratingCount)

        val reviewRes = repo.submitBookingReview(
            bookingId = "b-10",
            rating = 5,
            companyRating = 5,
            agentRating = 4,
            recommendation = true,
            comment = "خدمة ممتازة",
        )
        assertTrue(reviewRes is ApiResult.Success)
        val review = (reviewRes as ApiResult.Success).data
        assertEquals("51", review.id)
        assertEquals("27", review.tripId)
        assertEquals(5, review.rating)
        assertEquals(true, review.recommendation)
        assertEquals("bookings/b-10/review", calls.last().route)
        assertEquals("POST", calls.last().method)
        assertTrue(calls.last().bodyText.contains(""""company_rating":5"""))
    }
}
