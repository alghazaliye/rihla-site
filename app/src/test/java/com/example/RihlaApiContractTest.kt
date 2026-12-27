package com.example

import com.example.core.config.NetworkConfig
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
        val countryIdQuery: String? = null,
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
        var deviceIdentifier: String = "test-device-id"
        override suspend fun getDeviceIdentifier(): String = deviceIdentifier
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
                countryIdQuery = req.url.queryParameter("country_id"),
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
                    baseUrlProvider = { "https://hayyansaffer.mihosting.site/api/v1/" },
                    normalizedBaseProvider = { "https://hayyansaffer.mihosting.site/api/v1/" },
                ),
            )
            .addInterceptor(mockServerInterceptor)
            .build()

        val moshi = RetrofitProvider.createMoshi()
        val api = Retrofit.Builder()
            .baseUrl("https://hayyansaffer.mihosting.site/api/v1/")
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
        assertEquals(listOf("auth/otp/channels", "auth/login", "auth/token"), calls.map { it.route })
        val tokenCall = calls.first { it.route == "auth/token" }
        assertEquals("csrf-from-login", tokenCall.csrfHeader)
        assertTrue(tokenCall.bodyText.contains("تطبيق رحلة Android"))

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
            "https://hayyansaffer.mihosting.site/uploads/companies/logo5.png",
            firstTrip.carrierLogoUrl,
        )
        assertEquals(
            listOf(
                "https://hayyansaffer.mihosting.site/uploads/companies/bus5.jpg",
                "https://hayyansaffer.mihosting.site/uploads/companies/cover5.jpg",
            ),
            firstTrip.galleryImages,
        )

        // Second call uses cached companies without re-hitting GET companies
        val secondRes = repo.getUpcomingTrips(20)
        assertTrue(secondRes is ApiResult.Success)
        assertEquals(listOf("trips/upcoming", "companies", "trips/upcoming"), calls.map { it.route })
    }

    @Test
    fun `requestRegistrationOtp handles 202 challenge with available_channels and verifyOtp keeps user verified`() = runTest {
        val (repo, calls) = buildWireRepo { call ->
            when (call.route) {
                "auth/otp/registration/request" -> 202 to """
                    {
                      "success": true,
                      "data": {
                        "challenge_id": "ch-reg-9",
                        "purpose": "registration",
                        "channel": "whatsapp",
                        "masked_destination": "+96777***567",
                        "resend_after_seconds": 45,
                        "available_channels": [
                          {"id": "whatsapp", "label_ar": "واتساب", "enabled": true},
                          {"id": "email", "label_ar": "البريد الإلكتروني", "enabled": true}
                        ],
                        "expires_at": "2026-12-14 23:59:00"
                      }
                    }
                """.trimIndent()
                "auth/otp/verify" -> 200 to """
                    {
                      "success": true,
                      "data": {
                        "csrf_token": "csrf-post-otp",
                        "user": { "id": "u-9", "full_name": "ماجد", "email": "majid@rihla.test" }
                      }
                    }
                """.trimIndent()
                "auth/token" -> 200 to """{"success":true,"data":{"token":"tok-9"}}"""
                else -> 200 to """{"success":true,"data":{}}"""
            }
        }

        val challengeRes = repo.requestRegistrationOtp(
            fullName = "ماجد",
            phoneCountryCode = "+967",
            phone = "771234567",
            countryId = "1",
            cityId = "10",
            email = "majid@rihla.test",
            password = "Password123",
            channel = "whatsapp",
        )
        assertTrue(challengeRes is ApiResult.Success)
        val challenge = (challengeRes as ApiResult.Success).data
        assertEquals("ch-reg-9", challenge.challengeId)
        assertEquals(listOf("whatsapp", "email"), challenge.availableChannels.map { it.id })
        assertEquals("2026-12-14 23:59:00", challenge.expiresAt)

        val regCall = calls.first { it.route == "auth/otp/registration/request" }
        assertTrue(regCall.bodyText.contains(""""country_id":"1""""))
        assertTrue(regCall.bodyText.contains(""""city_id":"10""""))

        val verifyRes = repo.verifyOtp("ch-reg-9", "123456", com.example.domain.model.OtpPurpose.REGISTRATION)
        assertTrue(verifyRes is ApiResult.Success)
        assertEquals("u-9", (verifyRes as ApiResult.Success).data?.id)
    }

    @Test
    fun `csrf mismatch NEVER retries POST bookings or hosted payments`() = runTest {
        val (repo, calls) = buildWireRepo { call ->
            when (call.route) {
                "bookings" -> 403 to """{"success":false,"error_code":"CSRF_VALIDATION_FAILED","message":"CSRF invalid"}"""
                "bookings/b-5/payments/hosted" -> 403 to """{"success":false,"error_code":"CSRF_VALIDATION_FAILED","message":"CSRF invalid"}"""
                "health" -> 200 to """{"success":true,"data":{"csrf_token":"fresh"}}"""
                else -> 200 to """{"success":true,"data":{}}"""
            }
        }

        val bookingRes = repo.createBooking(
            tripId = "27",
            segmentId = "9",
            seatIds = listOf("1"),
            passengers = listOf(
                com.example.domain.model.PassengerForm(
                    seatId = "1",
                    seatNumber = "1",
                    fullNameAr = "أحمد",
                    gender = com.example.domain.model.PassengerGender.MALE,
                    phone = "771234567",
                    passportNumber = "P123",
                    birthDate = "1995-01-01",
                    birthPlace = "صنعاء",
                    passportIssueDate = "2022-01-01",
                    passportIssuePlace = "صنعاء",
                ),
            ),
            paymentChannelCode = "bank_transfer",
            bankAccountId = null,
            transferReference = null,
        )
        assertTrue(bookingRes is ApiResult.Error)
        assertEquals(1, calls.count { it.route == "bookings" })
        assertEquals(listOf("bookings", "health"), calls.map { it.route })

        calls.clear()
        val hostedRes = repo.createHostedPayment("b-5")
        assertTrue(hostedRes is ApiResult.Error)
        assertEquals(1, calls.count { it.route == "bookings/b-5/payments/hosted" })
        assertEquals(listOf("bookings/b-5/payments/hosted", "health"), calls.map { it.route })
    }

    @Test
    fun `hosted payment, booking review, fee policy, booking requests, QR verify, sessions, and CMS and support work end-to-end`() = runTest {
        val (repo, calls) = buildWireRepo { call ->
            200 to when (call.route) {
                "bookings/b-10/payments/hosted" -> """{"success":true,"data":{"attempt":{"id":"att-1","booking_id":10,"provider_code":"moyasar","state":"redirected","checkout_url":"https://pay.rihla.test/att-1","amount":50000,"currency_code":"YER"}}}"""
                "payments/attempts/att-1" -> """{"success":true,"data":{"attempt":{"id":"att-1","booking_id":10,"state":"paid","provider_status":"paid"}}}"""
                "bookings/b-10/review" -> """{"success":true,"message":"تم التقييم"}"""
                "fee-policy" -> """{"success":true,"data":{"cancellation_fee_percent":10,"cancellation_free_hours":24,"change_fee_percent":5,"notes":"سياسة مرنة"}}"""
                "booking-requests" -> if (call.method == "POST") {
                    """{"success":true,"data":{"item":{"id":77,"booking_id":10,"request_type":"modification","status":"pending","reason":"تغيير الموعد"}}}"""
                } else {
                    """{"success":true,"data":{"items":[{"id":77,"booking_id":10,"request_type":"modification","status":"pending","reason":"تغيير الموعد"}]}}"""
                }
                "tickets/verify/QR-TOKEN-77" -> """{"success":true,"data":{"ticket":{"id":99,"ticket_number":"TKT-77","booking_id":10,"qr_token":"QR-TOKEN-77","status":"active"}}}"""
                "auth/me/customer-profile" -> """{"success":true,"data":{"profile":{"full_name_ar":"سارة","passport_number":"P9988"}}}"""
                "auth/me/sessions" -> """{"success":true,"data":{"items":[{"id":"s1","device_name":"Pixel 8","ip_address":"10.0.0.1","is_current":true}]}}"""
                "cms/pages" -> """{"success":true,"data":{"items":[{"slug":"terms","title":"الشروط والأحكام","excerpt":"ملخص الشروط"}]}}"""
                "cms/pages/terms" -> """{"success":true,"data":{"item":{"slug":"terms","title":"الشروط والأحكام","content":"<p>نص الشروط</p>"}}}"""
                "contact-channels" -> """{"success":true,"data":{"items":[{"id":1,"type":"phone","label":"الدعم","value":"+967770000000"}]}}"""
                "contact-messages" -> """{"success":true,"message":"تم الإرسال"}"""
                else -> """{"success":true,"data":{}}"""
            }
        }

        val hosted = (repo.createHostedPayment("b-10") as ApiResult.Success).data
        assertEquals("att-1", hosted.id)
        assertEquals("https://pay.rihla.test/att-1", hosted.checkoutUrl)

        val polled = (repo.getPaymentAttempt("att-1") as ApiResult.Success).data
        assertTrue(polled.isPaid)

        assertTrue(repo.submitBookingReview("b-10", 5, "ممتازة") is ApiResult.Success)
        val fee = (repo.getFeePolicy() as ApiResult.Success).data
        assertEquals(10.0, fee.cancellationFeePercent, 0.01)
        assertEquals(24, fee.cancellationFreeHours)

        val createdReq = (repo.createBookingRequest("b-10", "modification", "تغيير الموعد") as ApiResult.Success).data
        assertEquals("modification", createdReq.requestType)
        assertEquals(1, (repo.getBookingRequests() as ApiResult.Success).data.size)

        val qrTicket = (repo.verifyTicketQr("QR-TOKEN-77") as ApiResult.Success).data
        assertEquals("TKT-77", qrTicket.ticketNumber)

        val savedProfile = (repo.getCustomerProfile() as ApiResult.Success).data
        assertEquals("سارة", savedProfile.fullNameAr)
        assertEquals(1, (repo.getSessions() as ApiResult.Success).data.size)
        assertEquals("terms", (repo.getCmsPages() as ApiResult.Success).data.single().slug)
        assertEquals("الشروط والأحكام", (repo.getCmsPage("terms") as ApiResult.Success).data.title)
        assertEquals("+967770000000", (repo.getContactChannels() as ApiResult.Success).data.single().value)
        assertTrue(repo.sendContactMessage("سارة", "sara@rihla.test", null, "استفسار", "مرحبا بكم") is ApiResult.Success)
        assertTrue(calls.any { it.route == "contact-messages" && it.method == "POST" })
    }

    @Test
    fun `getCities(null) queries countries first and fetches cities per country without hitting 422`() = runTest {
        val (repo, calls) = buildWireRepo { call ->
            when {
                call.route == "countries" -> 200 to """{"success":true,"data":{"items":[{"id":"1","name_ar":"اليمن","phone_code":"+967"},{"id":"2","name_ar":"السعودية","phone_code":"+966"}]}}"""
                call.route == "cities" && call.countryIdQuery == "1" ->
                    200 to """{"success":true,"data":{"items":[{"id":"10","country_id":"1","name_ar":"صنعاء"},{"id":"11","country_id":"1","name_ar":"عدن"}]}}"""
                call.route == "cities" && call.countryIdQuery == "2" ->
                    200 to """{"success":true,"data":{"items":[{"id":"20","country_id":"2","name_ar":"جدة"}]}}"""
                call.route == "cities" ->
                    422 to """{"success":false,"error_code":"VALIDATION_ERROR","message":"country_id required"}"""
                else -> 200 to """{"success":true,"data":{}}"""
            }
        }

        val res = repo.getCities(null)
        assertTrue(res is ApiResult.Success)
        val cities = (res as ApiResult.Success).data
        assertEquals(listOf("صنعاء", "عدن", "جدة"), cities.map { it.name })
        assertTrue(calls.none { it.route == "cities" && it.countryIdQuery.isNullOrBlank() })
    }

    @Test
    fun `production sequence health countries cities trips upcoming uses consistent routes, no GET Content-Type, 30s timeouts, and handles success false`() = runTest {
        assertTrue(NetworkConfig.CONNECT_TIMEOUT_SECONDS >= 30L)
        assertTrue(NetworkConfig.READ_TIMEOUT_SECONDS >= 30L)
        assertEquals("https://hayyansaffer.mihosting.site/api/v1/", NetworkConfig.normalizedBaseUrlForRetrofit())

        val (repo, calls) = buildWireRepo { call ->
            when {
                call.route == "health" ->
                    200 to """{"success":true,"message":"ok","data":{"status":"ok","csrf_token":"csrf-prod-1"}}"""
                call.route == "countries" ->
                    200 to """{"success":true,"data":{"items":[{"id":"1","name_ar":"اليمن","phone_code":"+967"},{"id":"2","name_ar":"السعودية","phone_code":"+966"}]}}"""
                call.route == "cities" && call.countryIdQuery == "1" ->
                    200 to """{"success":true,"data":{"items":[{"id":"10","country_id":"1","name_ar":"صنعاء"},{"id":"11","country_id":"1","name_ar":"عدن"}]}}"""
                call.route == "trips/upcoming" ->
                    200 to """{"success":false,"error_code":"SERVICE_NOTICE","message":"لا توجد رحلات متاحة"}"""
                else -> 404 to """{"success":false,"error_code":"NOT_FOUND","message":"Not found"}"""
            }
        }

        assertTrue(repo.checkHealth() is ApiResult.Success)
        val countries = (repo.getCountries() as ApiResult.Success).data
        assertEquals(listOf("اليمن", "السعودية"), countries.map { it.name })
        val cities = (repo.getCities("1") as ApiResult.Success).data
        assertEquals(listOf("صنعاء", "عدن"), cities.map { it.name })
        val tripsRes = repo.getUpcomingTrips(20)
        assertTrue(tripsRes is ApiResult.Error)
        assertEquals("لا توجد رحلات متاحة", (tripsRes as ApiResult.Error).error.userMessage)

        assertEquals(listOf("health", "countries", "cities", "trips/upcoming"), calls.map { it.route })
        assertTrue(calls.all { it.method == "GET" && it.contentType == null })
    }

    @Test
    fun `html security check challenge maps cleanly to rate limited error`() = runTest {
        val storage = FakeSessionStorage()
        val cookieJar = RihlaCookieJar(storage)
        val htmlInterceptor = Interceptor { chain ->
            Response.Builder()
                .request(chain.request())
                .protocol(Protocol.HTTP_1_1)
                .code(200)
                .message("OK")
                .body(
                    "<!doctype html><html><head><title>Security Check Required</title></head><body>nginx</body></html>"
                        .toResponseBody("text/html; charset=utf-8".toMediaType()),
                )
                .build()
        }
        val client = OkHttpClient.Builder()
            .cookieJar(cookieJar)
            .addInterceptor(RihlaAuthCsrfInterceptor(storage))
            .addInterceptor(htmlInterceptor)
            .build()
        val retrofit = Retrofit.Builder()
            .baseUrl("https://hayyansaffer.mihosting.site/api/v1/")
            .client(client)
            .addConverterFactory(MoshiConverterFactory.create(RetrofitProvider.createMoshi()))
            .build()
        val repo = RihlaRepositoryImpl(
            api = retrofit.create(RihlaApiService::class.java),
            sessionStorage = storage,
            cookieJar = cookieJar,
            isConfiguredProvider = { true },
        )

        val result = repo.checkHealth()
        assertTrue(result is ApiResult.Error)
        val err = (result as ApiResult.Error).error
        assertTrue(err is com.example.core.network.ApiError.RateLimited)
        assertTrue(err.userMessage.contains("للتحقق الأمني"))
    }

    @Test
    fun `getSeatMap resolves missing segmentId from trip detail before calling seats endpoint`() = runTest {
        val (repo, calls) = buildWireRepo { call ->
            when (call.route) {
                "trips/77" -> 200 to """
                    {
                      "success": true,
                      "data": {
                        "item": {
                          "id": 77,
                          "route_subroute_id": 2,
                          "trip_number": "TR-000038",
                          "company_name": "شركة المتصدار",
                          "segments": [{"id": 2, "origin_station": "صنعاء", "destination_station": "جدة", "amount": 50000}]
                        }
                      }
                    }
                """.trimIndent()
                "trips/77/seats" -> 200 to """
                    {
                      "success": true,
                      "data": {
                        "items": [
                          {"id": 32, "seat_code": "V001", "seat_row": 1, "column_code": "A", "seat_is_available": 1, "is_booked": 0}
                        ]
                      }
                    }
                """.trimIndent()
                else -> 404 to """{"success":false,"error_code":"NOT_FOUND"}"""
            }
        }

        val res = repo.getSeatMap(tripId = "77", segmentId = null)
        assertTrue(res is ApiResult.Success)
        assertEquals(1, (res as ApiResult.Success).data.seats.size)
        assertEquals(listOf("trips/77", "trips/77/seats"), calls.map { it.route })
    }
}
