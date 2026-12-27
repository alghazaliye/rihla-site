package com.example

import com.example.core.config.NetworkConfig
import com.example.core.network.ApiError
import com.example.core.network.ApiErrorMapper
import com.example.core.network.RetrofitProvider
import com.example.core.network.RihlaAuthCsrfInterceptor
import com.example.core.validation.CoachSlot
import com.example.core.validation.SeatLayoutCalculator
import com.example.core.validation.Validators
import com.example.data.remote.dto.ApiEnvelope
import com.example.data.remote.dto.BookingDto
import com.example.data.remote.dto.BookingPassengerItemDto
import com.example.data.remote.dto.BookingSegmentItemDto
import com.example.data.remote.dto.BookingTicketRefDto
import com.example.data.remote.dto.BusSeatDto
import com.example.data.remote.dto.ItemsPayloadDto
import com.example.data.remote.dto.NotificationDto
import com.example.data.remote.dto.SeatMapDto
import com.example.data.remote.dto.TicketDto
import com.example.data.remote.dto.TripDetailDto
import com.example.data.remote.dto.TripDetailItemDto
import com.example.data.remote.dto.TripSummaryDto
import com.example.data.repository.PaymentOptionsParser
import com.squareup.moshi.Types
import com.example.domain.model.BookingStatus
import com.example.domain.model.PassengerForm
import com.example.domain.model.PassengerGender
import com.example.domain.model.SeatLayoutType
import com.example.domain.model.SeatNumberingMode
import com.example.domain.model.SeatOccupantGender
import com.example.domain.model.SeatStatus
import com.example.domain.model.SeatType
import com.example.ui.components.TripCardFormatters
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import okhttp3.HttpUrl.Companion.toHttpUrl
import java.net.SocketTimeoutException
import java.net.UnknownHostException

class RihlaDomainAndMappingTest {

    @Test
    fun `dto mapping converts trip summary, seat map, and booking accurately`() {
        val tripDto = TripSummaryDto(
            id = "t-10",
            carrierName = "النقل السريع",
            originCityName = "الرياض",
            originStationName = "المحطة المركزية",
            destinationCityName = "جدة",
            destinationStationName = "محطة جدة",
            departureTime = "08:30",
            arrivalTime = "18:00",
            durationText = "9س 30د",
            price = 185.0,
            currency = "SAR",
            availableSeats = 14,
            busClassLabel = "VIP",
        )
        val trip = tripDto.toDomain()
        assertEquals("t-10", trip.id)
        assertEquals("النقل السريع", trip.carrierName)
        assertEquals(185.0, trip.priceAmount, 0.01)
        assertEquals("SAR", trip.currencyCode)
        assertEquals(14, trip.availableSeats)

        val seatMapDto = SeatMapDto(
            tripId = "t-10",
            segmentId = "seg-1",
            rows = 2,
            columns = 2,
            aisleAfterColumn = 1,
            seats = listOf(
                BusSeatDto(id = "s1", seatNumber = "1A", row = 1, column = 1, status = "available", type = "vip"),
                BusSeatDto(id = "s2", seatNumber = "1B", row = 1, column = 2, status = "reserved", type = "ladies"),
                BusSeatDto(id = "s3", seatNumber = "2A", row = 2, column = 1, status = "available", type = "accessible"),
            ),
            currency = "SAR",
        )
        val seatMap = seatMapDto.toDomain()
        assertEquals(2, seatMap.rows)
        assertEquals(2, seatMap.columns)
        assertEquals(SeatType.VIP, seatMap.seats[0].type)
        assertEquals(SeatStatus.AVAILABLE, seatMap.seats[0].status)
        assertEquals(SeatType.LADIES, seatMap.seats[1].type)
        assertEquals(SeatStatus.RESERVED, seatMap.seats[1].status)
        assertEquals(SeatType.ACCESSIBLE, seatMap.seats[2].type)

        val booking = BookingDto(
            id = "b-1",
            bookingNumber = "RHL-2026-99",
            status = "awaiting_payment",
            statusLabel = "قيد الانتظار",
            totalAmount = 370.0,
            currency = "SAR",
            segments = listOf(BookingSegmentItemDto(originNameAr = "الرياض", destinationNameAr = "جدة")),
            passengers = listOf(BookingPassengerItemDto(fullNameAr = "سارة خالد", seatCode = "1A")),
            tickets = listOf(BookingTicketRefDto(id = "tk-1")),
        ).toDomain()
        assertEquals(BookingStatus.PENDING, booking.status)
        assertEquals("RHL-2026-99", booking.bookingNumber)
        assertEquals("الرياض ← جدة", booking.routeSummary)
        assertEquals(listOf("1A"), booking.seatNumbers)
        assertEquals(listOf("سارة خالد"), booking.passengerNames)
        assertEquals("tk-1", booking.ticketId)
    }

    @Test
    fun `php native dtos map item detail, seat flags, ticket qr_token, and read_at notification`() {
        val detail = TripDetailDto(
            item = TripDetailItemDto(
                id = "t-55",
                companyName = "نقل رِحلة",
                originName = "صنعاء",
                destinationName = "عدن",
                departureAt = "2026-12-20 07:00",
                arrivalAt = "2026-12-20 15:00",
                amount = 25000.0,
                currencySymbol = "ر.ي",
                availableSeats = 18,
                segmentId = "seg-55",
                isAirConditioned = 1,
                hasWifi = 1,
            ),
        ).toDomain()
        assertEquals("t-55", detail.summary.id)
        assertEquals("seg-55", detail.summary.defaultSegmentId)
        assertEquals(listOf("تكييف", "واي فاي"), detail.amenities)

        val seatMap = SeatMapDto(
            tripId = "t-55",
            items = listOf(
                BusSeatDto(id = "11", seatCode = "1A", seatRow = 1, columnCode = "A", seatType = "vip", seatIsAvailable = true, isBooked = false),
                BusSeatDto(id = "12", seatCode = "1B", seatRow = 1, columnCode = "B", seatType = "female_only", seatIsAvailable = false, isBooked = true),
            ),
        ).toDomain()
        assertEquals(2, seatMap.seats.size)
        assertEquals(1, seatMap.seats[0].column)
        assertEquals(SeatStatus.AVAILABLE, seatMap.seats[0].status)
        assertEquals(2, seatMap.seats[1].column)
        assertEquals(SeatType.LADIES, seatMap.seats[1].type)
        assertEquals(SeatStatus.RESERVED, seatMap.seats[1].status)

        val ticket = TicketDto(
            id = "tk-9",
            ticketNumber = "TKT-9",
            bookingId = "b-9",
            qrToken = "QR-SECURE-999",
            fullNameAr = "أحمد صالح",
            seatCode = "1A",
            routeLabel = "صنعاء ← عدن",
            departureAt = "2026-12-20 07:00",
        ).toDomain()
        assertEquals("QR-SECURE-999", ticket.qrPayload)
        assertEquals("أحمد صالح", ticket.passengerName)
        assertEquals("1A", ticket.seatNumber)

        val unreadNotif = NotificationDto(id = "n1", titleAr = "تأكيد", bodyAr = "تم تأكيد الحجز", readAt = null).toDomain()
        val readNotif = NotificationDto(id = "n2", titleAr = "تذكير", bodyAr = "موعد الرحلة غدًا", readAt = "2026-12-19 10:00").toDomain()
        assertFalse(unreadNotif.isRead)
        assertTrue(readNotif.isRead)
    }

    @Test
    fun `seat grid and selection enforce availability and max passenger count`() {
        val seatMap = SeatMapDto(
            tripId = "t1",
            rows = 2,
            columns = 2,
            seats = listOf(
                BusSeatDto(id = "s1", seatNumber = "1A", row = 1, column = 1, status = "available", type = "standard"),
                BusSeatDto(id = "s2", seatNumber = "1B", row = 1, column = 2, status = "reserved", type = "standard"),
                BusSeatDto(id = "s3", seatNumber = "2A", row = 2, column = 1, status = "available", type = "ladies"),
                BusSeatDto(id = "s4", seatNumber = "2B", row = 2, column = 2, status = "available", type = "driver"),
            ),
        ).toDomain()

        val grid = SeatLayoutCalculator.buildGrid(seatMap)
        assertEquals(2, grid.size)
        assertEquals("1A", grid[0][0]?.seatNumber)
        assertEquals("1B", grid[0][1]?.seatNumber)

        val s1 = seatMap.seats[0]
        val s2 = seatMap.seats[1]
        val s3 = seatMap.seats[2]
        val driver = seatMap.seats[3]

        assertTrue(SeatLayoutCalculator.isSelectable(s1))
        assertFalse(SeatLayoutCalculator.isSelectable(s2))
        assertTrue(SeatLayoutCalculator.isSelectable(s3))
        assertFalse(SeatLayoutCalculator.isSelectable(driver))

        var selected = SeatLayoutCalculator.toggleSelection(emptyList(), s1, maxPassengers = 1)
        assertEquals(1, selected.size)
        selected = SeatLayoutCalculator.toggleSelection(selected, s3, maxPassengers = 1)
        assertEquals(1, selected.size)
        selected = SeatLayoutCalculator.toggleSelection(selected, s1, maxPassengers = 1)
        assertEquals(0, selected.size)
    }

    @Test
    fun `validators catch matching cities, invalid passenger fields, and unsupported receipt files`() {
        val sameCityError = Validators.validateSearchRoute("c1", "c1", "2026-12-20", isArabic = true)
        assertNotNull(sameCityError)

        val validRoute = Validators.validateSearchRoute("c1", "c2", "2026-12-20", isArabic = true)
        assertNull(validRoute)

        val invalidPassenger = PassengerForm(
            seatId = "s1",
            seatNumber = "1A",
            fullNameAr = "أ",
            gender = null,
            phone = "123",
            passportNumber = "12",
            birthDate = "invalid",
            birthPlace = "",
            passportIssueDate = "",
            passportIssuePlace = "",
        )
        val fieldErrors = Validators.validatePassengerForm(invalidPassenger, isArabic = true)
        assertTrue(fieldErrors.hasErrors)
        assertNotNull(fieldErrors.fullNameAr)
        assertNotNull(fieldErrors.gender)
        assertNotNull(fieldErrors.phone)
        assertNotNull(fieldErrors.passportNumber)

        val validPassenger = PassengerForm(
            seatId = "s1",
            seatNumber = "1A",
            fullNameAr = "محمد أحمد الغزالي",
            gender = PassengerGender.MALE,
            phoneCountryCode = "+966",
            phone = "501234567",
            passportNumber = "P1234567",
            birthDate = "1994-05-10",
            birthPlace = "الرياض",
            passportIssueDate = "2022-01-15",
            passportIssuePlace = "الرياض",
        )
        assertFalse(Validators.validatePassengerForm(validPassenger, isArabic = true).hasErrors)

        val unsupportedMime = Validators.validateReceiptAttachment(
            mimeType = "application/pdf",
            sizeBytes = 1024L,
            allowedMimeTypes = listOf("image/jpeg", "image/png"),
            maxBytes = 5_000_000L,
            isArabic = true,
        )
        assertNotNull(unsupportedMime)

        val oversized = Validators.validateReceiptAttachment(
            mimeType = "image/jpeg",
            sizeBytes = 10_000_000L,
            allowedMimeTypes = listOf("image/jpeg", "image/png"),
            maxBytes = 5_000_000L,
            isArabic = true,
        )
        assertNotNull(oversized)
    }

    @Test
    fun `api error mapper maps http status codes, seat conflicts, and network errors safely`() {
        assertTrue(ApiErrorMapper.fromHttp(401, """{"message":"expired"}""") is ApiError.SessionExpired)
        assertTrue(ApiErrorMapper.fromHttp(403, null) is ApiError.Forbidden)
        assertTrue(ApiErrorMapper.fromHttp(404, null) is ApiError.NotFound)
        assertTrue(ApiErrorMapper.fromHttp(429, null) is ApiError.RateLimited)
        assertTrue(ApiErrorMapper.fromHttp(503, null) is ApiError.ServerError)

        val validation = ApiErrorMapper.fromHttp(
            422,
            """{"message":"تحقق من البيانات","errors":{"email":"البريد مستخدم مسبقًا"}}""",
        ) as ApiError.ValidationError
        assertEquals("البريد مستخدم مسبقًا", validation.fieldErrors["email"])

        val seatConflict = ApiErrorMapper.fromHttp(
            409,
            """{"code":"SEAT_CONFLICT","message":"Seat already booked"}""",
        ) as ApiError.SeatConflict
        assertEquals("SEAT_CONFLICT", seatConflict.code)

        assertTrue(ApiErrorMapper.fromException(UnknownHostException()) is ApiError.NetworkUnavailable)
        assertTrue(ApiErrorMapper.fromException(SocketTimeoutException()) is ApiError.Timeout)
    }

    @Test
    fun `release https validator rejects placeholder and cleartext http in release`() {
        assertFalse(NetworkConfig.isHttpsValidForRelease("https://YOUR_DOMAIN/api/v1/", isDebugBuild = false))
        assertFalse(NetworkConfig.isHttpsValidForRelease("http://api.example.com/api/v1/", isDebugBuild = false))
        assertFalse(NetworkConfig.isHttpsValidForRelease("http://hayyansaffer.mihosting.site/api/v1/", isDebugBuild = false))
        assertTrue(NetworkConfig.isHttpsValidForRelease("https://hayyansaffer.mihosting.site/api/v1/", isDebugBuild = false))
        assertTrue(NetworkConfig.isHttpsValidForRelease("http://hayyansaffer.mihosting.site/api/v1/", isDebugBuild = true))
        assertEquals(
            "https://hayyansaffer.mihosting.site/api/v1/",
            NetworkConfig.normalizedBaseUrlForRetrofit(),
        )
        assertEquals(
            "https://hayyansaffer.mihosting.site/api/v1/",
            NetworkConfig.sanitizeBaseUrl("http://100.88.166.4:8081/rihla-site/api/v1"),
        )
        assertEquals(
            "https://hayyansaffer.mihosting.site/api/v1/",
            NetworkConfig.sanitizeBaseUrl("http://10.0.2.2:8081/rihla-site/api/v1/"),
        )
        assertEquals(
            "https://hayyansaffer.mihosting.site/api/v1/",
            NetworkConfig.sanitizeBaseUrl("https://rihla.kesug.com/api/v1/"),
        )
        assertEquals(
            "https://hayyansaffer.mihosting.site/api/v1/",
            NetworkConfig.sanitizeBaseUrl("http://hayyansaffer.mihosting.site/api/v1/"),
        )
        assertEquals(
            "https://hayyansaffer.mihosting.site/api/v1/",
            NetworkConfig.sanitizeBaseUrl("https://hayyansaffer.mihosting.site/api/v1"),
        )
        assertEquals(
            "https://custom.example.com/api/v1/",
            NetworkConfig.sanitizeBaseUrl("https://custom.example.com/api/v1"),
        )
    }

    @Test
    fun `semantic colors guarantee dark QR on white surface in both light and dark modes`() {
        val light = com.example.ui.theme.rihlaSemanticColorsForTheme(darkTheme = false)
        val dark = com.example.ui.theme.rihlaSemanticColorsForTheme(darkTheme = true)
        assertEquals(androidx.compose.ui.graphics.Color(0xFFFFFFFF), light.qrSurface)
        assertEquals(androidx.compose.ui.graphics.Color(0xFFFFFFFF), dark.qrSurface)
        assertEquals(androidx.compose.ui.graphics.Color(0xFF11181A), light.qrInk)
        assertEquals(androidx.compose.ui.graphics.Color(0xFF11181A), dark.qrInk)
    }

    @Test
    fun `index php route rewriter preserves route path and existing query params`() {
        val normalizedBase = "https://hayyansaffer.mihosting.site/api/v1/"
        val rewrittenHealth = RihlaAuthCsrfInterceptor.rewriteToIndexRoute(
            originalUrl = "https://hayyansaffer.mihosting.site/api/v1/health".toHttpUrl(),
            normalizedBaseUrl = normalizedBase,
        )
        assertEquals("/api/v1/index.php", rewrittenHealth.encodedPath)
        assertEquals("health", rewrittenHealth.queryParameter("route"))

        val rewrittenSearch = RihlaAuthCsrfInterceptor.rewriteToIndexRoute(
            originalUrl = "https://hayyansaffer.mihosting.site/api/v1/trips/search?origin_city_id=1&destination_city_id=2&date=2026-12-20".toHttpUrl(),
            normalizedBaseUrl = normalizedBase,
        )
        assertEquals("/api/v1/index.php", rewrittenSearch.encodedPath)
        assertEquals("trips/search", rewrittenSearch.queryParameter("route"))
        assertEquals("1", rewrittenSearch.queryParameter("origin_city_id"))
        assertEquals("2", rewrittenSearch.queryParameter("destination_city_id"))
        assertEquals("2026-12-20", rewrittenSearch.queryParameter("date"))

        // Idempotent guard: never double-rewrite an already rewritten URL
        assertEquals(
            rewrittenHealth,
            RihlaAuthCsrfInterceptor.rewriteToIndexRoute(rewrittenHealth, normalizedBase),
        )
    }

    @Test
    fun `payment options parser handles both array and object payloads`() {
        val objectJson = """
            {
              "success": true,
              "data": {
                "methods": [
                  {
                    "id": "m1",
                    "code": "bank_transfer",
                    "name": "تحويل بنكي",
                    "requires_transfer_reference": true,
                    "requires_receipt_upload": true
                  }
                ],
                "banks": [
                  {
                    "id": "b1",
                    "bank_name": "مصرف الراجحي",
                    "account_holder": "شركة رحلة",
                    "account_number": "1234567890"
                  }
                ]
              }
            }
        """.trimIndent()
        val parsedObj = PaymentOptionsParser.parse(objectJson)
        assertEquals(1, parsedObj.size)
        assertEquals("bank_transfer", parsedObj.first().code)
        assertEquals(1, parsedObj.first().bankAccounts.size)
        assertEquals("مصرف الراجحي", parsedObj.first().bankAccounts.first().bankName)

        val arrayJson = """
            {
              "success": true,
              "data": [
                {
                  "id": "c1",
                  "code": "hosted_card",
                  "name": "بطاقة إلكترونية",
                  "requires_transfer_reference": false,
                  "requires_receipt_upload": false
                }
              ]
            }
        """.trimIndent()
        val parsedArr = PaymentOptionsParser.parse(arrayJson)
        assertEquals(1, parsedArr.size)
        assertEquals("hosted_card", parsedArr.first().code)

        val phpSettingsJson = """
            {
              "success": true,
              "data": {
                "settings": {
                  "allow_bank_transfer": 1,
                  "allow_company_payment": 1,
                  "allow_agent_payment": 0
                },
                "banks": [
                  {
                    "id": 4,
                    "name_ar": "بنك الكريمي",
                    "account_name_ar": "شركة رِحلة",
                    "account_number": "300112233",
                    "iban": "YE00KRM300112233"
                  }
                ],
                "gateway": {
                  "providers": [
                    {
                      "code": "moyasar",
                      "display_name_ar": "الدفع الإلكتروني"
                    }
                  ]
                }
              }
            }
        """.trimIndent()
        val parsedPhp = PaymentOptionsParser.parse(phpSettingsJson)
        assertEquals(listOf("bank_transfer", "company", "gateway"), parsedPhp.map { it.code })
        assertEquals("بنك الكريمي", parsedPhp.first().bankAccounts.first().bankName)
        assertEquals("شركة رِحلة", parsedPhp.first().bankAccounts.first().accountHolder)
    }

    @Test
    fun `trip showcase media url resolution, dto fields, and card formatters match specification`() {
        val base = "https://hayyansaffer.mihosting.site/api/v1/"
        assertEquals(
            "https://hayyansaffer.mihosting.site/uploads/buses/int.jpg",
            NetworkConfig.resolveMediaUrl("uploads/buses/int.jpg", base),
        )
        assertEquals(
            "https://hayyansaffer.mihosting.site/uploads/logo.png",
            NetworkConfig.resolveMediaUrl("/uploads/logo.png", base),
        )
        assertEquals(
            "https://cdn.rihla.app/bus.jpg",
            NetworkConfig.resolveMediaUrl("https://cdn.rihla.app/bus.jpg", base),
        )
        assertEquals(
            "https://hayyansaffer.mihosting.site/uploads/buses/1.jpg",
            NetworkConfig.resolveMediaUrl("http://localhost:8081/uploads/buses/1.jpg", base),
        )
        assertEquals(
            "https://hayyansaffer.mihosting.site/uploads/buses/2.jpg",
            NetworkConfig.resolveMediaUrl("http://127.0.0.1/uploads/buses/2.jpg", base),
        )
        assertEquals(
            "https://hayyansaffer.mihosting.site/uploads/buses/my%20bus.jpg",
            NetworkConfig.resolveMediaUrl("uploads\\buses\\my bus.jpg", base),
        )
        assertEquals(
            "https://cdn.rihla.app/logo.png",
            NetworkConfig.resolveMediaUrl("//cdn.rihla.app/logo.png", base),
        )

        val trip = TripSummaryDto(
            id = "27",
            tripNumber = "TR-000027",
            routeType = "indirect",
            companyName = "شركة المتصدار",
            logoPath = "uploads/logo.png",
            galleryImages = listOf("uploads/1.jpg", "uploads/2.jpg"),
            originName = "صنعاء",
            destinationName = "جدة",
            attendanceTime = "21:44:00",
            departureAt = "2026-12-13 22:14:00",
            amount = 50000.0,
            currencySymbol = "ر.ي",
            availableSeats = 40,
            totalSeats = 40,
            busType = "سياحي",
            rating = null,
            ratingCount = 0,
        ).toDomain()

        assertEquals("TR-000027", trip.tripNumber)
        assertEquals("indirect", trip.routeType)
        assertEquals("سياحي", trip.busClassLabel)
        assertEquals(40, trip.totalSeats)
        assertEquals(2, trip.galleryImages.size)
        assertEquals("https://hayyansaffer.mihosting.site/uploads/logo.png", trip.carrierLogoUrl)

        assertEquals("09:44 مساءً", TripCardFormatters.formatTime12h(trip.attendanceTime, isArabic = true))
        assertEquals("10:14 مساءً", TripCardFormatters.formatTime12h(trip.departureTime, isArabic = true))
        val center = TripCardFormatters.computeCenterMetric(
            attendanceRaw = trip.attendanceTime,
            departureRaw = trip.departureTime,
            arrivalRaw = trip.arrivalTime,
            fallbackDuration = trip.durationText,
            isArabic = true,
        )
        assertEquals("مدة الانتظار" to "30 د", center)
        assertEquals("غير مباشر", TripCardFormatters.routeTypeLabel(trip.routeType, isArabic = true))
        assertEquals("مباشر", TripCardFormatters.routeTypeLabel("direct", isArabic = true))
        assertEquals("مباشر", TripCardFormatters.routeTypeLabel("normal", isArabic = true))
        assertEquals("غير مباشر", TripCardFormatters.routeTypeLabel("stopover", isArabic = true))
        assertEquals("سياحي", TripCardFormatters.busTypeLabel("tourist", isArabic = true))
        assertEquals("سياحي", TripCardFormatters.busTypeLabel("vip", isArabic = true))
        assertEquals("إقتصادي", TripCardFormatters.busTypeLabel("economy", isArabic = true))
        assertEquals("إقتصادي", TripCardFormatters.busTypeLabel("economic", isArabic = true))
        assertEquals("إقتصادي", TripCardFormatters.busTypeLabel("standard", isArabic = true))
        assertEquals("Tourist", TripCardFormatters.busTypeLabel("tourist", isArabic = false))
        assertEquals("Tourist", TripCardFormatters.busTypeLabel("vip", isArabic = false))
        assertEquals("Economy", TripCardFormatters.busTypeLabel("economy", isArabic = false))
        assertEquals("لا توجد تقييمات بعد", TripCardFormatters.ratingLabel(trip.rating, trip.ratingCount, isArabic = true))
        assertEquals("4.8 (12)", TripCardFormatters.ratingLabel(4.8, 12, isArabic = true))
        assertEquals("50,000 ر.ي", TripCardFormatters.formatPrice(trip.priceAmount, trip.currencyCode))
    }

    @Test
    fun `seat gender, unavailable state, and coach 2 plus 2 layout with 5 seat back row map accurately`() {
        val seatMap = SeatMapDto(
            tripId = "t-88",
            rows = 3,
            columns = 4,
            seats = listOf(
                BusSeatDto(id = "1", seatCode = "1", seatRow = 1, columnCode = "A", seatIsAvailable = true, isBooked = false),
                BusSeatDto(id = "2", seatCode = "2", seatRow = 1, columnCode = "C", seatIsAvailable = false, isBooked = true, seatGender = "male"),
                BusSeatDto(id = "3", seatCode = "3", seatRow = 1, columnCode = "D", seatIsAvailable = false, isBooked = true, seatGender = "female"),
                BusSeatDto(id = "4", seatCode = "4", seatRow = 2, columnCode = "D", seatIsAvailable = false, isBooked = false),
                BusSeatDto(id = "5", seatCode = "5", seatRow = 2, columnCode = "C", seatIsAvailable = false, isBooked = true),
                BusSeatDto(id = "48", seatCode = "48", seatRow = 3, columnCode = "1", seatIsAvailable = true, isBooked = false),
                BusSeatDto(id = "49", seatCode = "49", seatRow = 3, columnCode = "2", seatIsAvailable = true, isBooked = false),
                BusSeatDto(id = "50", seatCode = "50", seatRow = 3, columnCode = "3", seatIsAvailable = true, isBooked = false),
                BusSeatDto(id = "51", seatCode = "51", seatRow = 3, columnCode = "4", seatIsAvailable = true, isBooked = false),
                BusSeatDto(id = "52", seatCode = "52", seatRow = 3, columnCode = "5", seatIsAvailable = true, isBooked = false),
            ),
        ).toDomain()

        assertEquals(SeatStatus.AVAILABLE, seatMap.seats[0].status)
        assertNull(seatMap.seats[0].occupantGender)
        assertEquals(SeatOccupantGender.MALE, seatMap.seats[1].occupantGender)
        assertEquals(SeatStatus.RESERVED, seatMap.seats[1].status)
        assertEquals(SeatOccupantGender.FEMALE, seatMap.seats[2].occupantGender)
        assertEquals(SeatStatus.UNAVAILABLE, seatMap.seats[3].status)
        assertEquals(SeatStatus.RESERVED, seatMap.seats[4].status)
        assertNull(seatMap.seats[4].occupantGender)

        val coachRows = SeatLayoutCalculator.buildCoachRows(seatMap)
        assertEquals(3, coachRows.size)

        // Row 1: col 1 = seat 1, col 2 = Empty, Aisle, col 3 = seat 2, col 4 = seat 3
        val r1 = coachRows[0]
        assertEquals(5, r1.size)
        assertEquals("1", (r1[0] as CoachSlot.Seat).seat.seatNumber)
        assertTrue(r1[1] is CoachSlot.Empty)
        assertTrue(r1[2] is CoachSlot.Aisle)
        assertEquals("2", (r1[3] as CoachSlot.Seat).seat.seatNumber)
        assertEquals("3", (r1[4] as CoachSlot.Seat).seat.seatNumber)

        // Row 3: 5 seats across the back row with no aisle gap
        val r3 = coachRows[2]
        assertEquals(5, r3.size)
        assertTrue(r3.all { it is CoachSlot.Seat })

        // Verify A/B/D/E 5-column bus layout where column C (3) is the aisle
        val fiveColMap = SeatMapDto(
            tripId = "t-89",
            rows = 2,
            columns = 5,
            seats = listOf(
                BusSeatDto(id = "1", seatCode = "1", seatRow = 1, columnCode = "A", seatIsAvailable = true, isBooked = false),
                BusSeatDto(id = "2", seatCode = "2", seatRow = 1, columnCode = "D", seatIsAvailable = true, isBooked = false),
                BusSeatDto(id = "3", seatCode = "3", seatRow = 1, columnCode = "E", seatIsAvailable = true, isBooked = false),
                BusSeatDto(id = "4", seatCode = "4", seatRow = 2, columnCode = "L1", seatIsAvailable = true, isBooked = false),
                BusSeatDto(id = "5", seatCode = "5", seatRow = 2, columnCode = "L2", seatIsAvailable = true, isBooked = false),
            ),
        ).toDomain()
        val fiveColRows = SeatLayoutCalculator.buildCoachRows(fiveColMap)
        assertTrue(fiveColRows[0][2] is CoachSlot.Aisle)
        assertEquals("2", (fiveColRows[0][3] as CoachSlot.Seat).seat.seatNumber)
        assertEquals("3", (fiveColRows[0][4] as CoachSlot.Seat).seat.seatNumber)
        assertEquals("4", (fiveColRows[1][0] as CoachSlot.Seat).seat.seatNumber)
        assertEquals("5", (fiveColRows[1][1] as CoachSlot.Seat).seat.seatNumber)

        // Verify 5-seat back row using L1(1), L2(2), R1(3), R2(4), M(5) centers M between L2 and R1
        val backRowMMap = SeatMapDto(
            tripId = "t-90",
            rows = 1,
            columns = 5,
            seats = listOf(
                BusSeatDto(id = "48", seatCode = "48", seatRow = 1, columnCode = "R2", seatIsAvailable = true, isBooked = false),
                BusSeatDto(id = "49", seatCode = "49", seatRow = 1, columnCode = "R1", seatIsAvailable = true, isBooked = false),
                BusSeatDto(id = "50", seatCode = "50", seatRow = 1, columnCode = "M", seatIsAvailable = true, isBooked = false),
                BusSeatDto(id = "51", seatCode = "51", seatRow = 1, columnCode = "L2", seatIsAvailable = true, isBooked = false),
                BusSeatDto(id = "52", seatCode = "52", seatRow = 1, columnCode = "L1", seatIsAvailable = true, isBooked = false),
            ),
        ).toDomain()
        val backRowSlots = SeatLayoutCalculator.buildCoachRows(backRowMMap).first()
        assertEquals(listOf("52", "51", "50", "49", "48"), backRowSlots.map { (it as CoachSlot.Seat).seat.seatNumber })

        // Verify exact 52-seat coach layout (Row 1: [1, Empty, Aisle, 2, 3]; Rows 2..12: [7,6|5,4]..[47,46|45,44]; Row 13: [52..48])
        val seats52 = (1..52).map { n ->
            BusSeatDto(id = "$n", seatCode = "$n", seatRow = 1, columnCode = "A", seatIsAvailable = true, isBooked = false)
        }
        val rows52 = SeatLayoutCalculator.buildCoachRows(SeatMapDto(tripId = "t-52", seats = seats52).toDomain())
        assertEquals(13, rows52.size)
        assertEquals("1", (rows52[0][0] as CoachSlot.Seat).seat.seatNumber)
        assertTrue(rows52[0][1] is CoachSlot.Empty)
        assertTrue(rows52[0][2] is CoachSlot.Aisle)
        assertEquals("2", (rows52[0][3] as CoachSlot.Seat).seat.seatNumber)
        assertEquals("3", (rows52[0][4] as CoachSlot.Seat).seat.seatNumber)
        assertEquals("7", (rows52[1][0] as CoachSlot.Seat).seat.seatNumber)
        assertEquals("6", (rows52[1][1] as CoachSlot.Seat).seat.seatNumber)
        assertTrue(rows52[1][2] is CoachSlot.Aisle)
        assertEquals("5", (rows52[1][3] as CoachSlot.Seat).seat.seatNumber)
        assertEquals("4", (rows52[1][4] as CoachSlot.Seat).seat.seatNumber)
        assertEquals("47", (rows52[11][0] as CoachSlot.Seat).seat.seatNumber)
        assertEquals("46", (rows52[11][1] as CoachSlot.Seat).seat.seatNumber)
        assertEquals("45", (rows52[11][3] as CoachSlot.Seat).seat.seatNumber)
        assertEquals("44", (rows52[11][4] as CoachSlot.Seat).seat.seatNumber)
        assertEquals(listOf("52", "51", "50", "49", "48"), rows52[12].map { (it as CoachSlot.Seat).seat.seatNumber })
        assertEquals("٥٢", SeatLayoutCalculator.formatSeatDisplay("52", isArabic = true))

        // Verify offset backend IDs/codes like 101, 102, 103 display sequentially as 1, 2, 3
        // while keeping raw seatNumber/id untouched for server booking submission
        val offsetSeatMap = SeatMapDto(
            tripId = "t-offset",
            rows = 1,
            columns = 4,
            seats = listOf(
                BusSeatDto(id = "101", seatCode = "101", seatRow = 1, columnCode = "A", seatIsAvailable = true),
                BusSeatDto(id = "102", seatCode = "102", seatRow = 1, columnCode = "C", seatIsAvailable = true),
                BusSeatDto(id = "103", seatCode = "103", seatRow = 1, columnCode = "D", seatIsAvailable = true),
            ),
        ).toDomain()
        assertEquals(listOf("1", "2", "3"), offsetSeatMap.seats.map { it.displayNumber })
        assertEquals(listOf("101", "102", "103"), offsetSeatMap.seats.map { it.seatNumber })
        assertEquals(listOf("101", "102", "103"), offsetSeatMap.seats.map { it.id })
    }

    @Test
    fun `passenger date normalization and calendar validation handle Arabic digits and invalid dates`() {
        assertEquals("1995-04-05", Validators.normalizeAsciiDate("١٩٩٥/٤/٥"))
        assertTrue(Validators.isValidDate("١٩٩٥-٠٤-٠٥"))
        assertFalse(Validators.isValidDate("1995-02-30"))
        assertFalse(Validators.isValidPastOrTodayDate("2099-01-01"))
        assertTrue(Validators.isValidPastOrTodayDate("1995-04-12"))
    }

    @Test
    fun `moshi deserializes map, stringified, and object website media shapes cleanly`() {
        val moshi = RetrofitProvider.createMoshi()
        val envelopeType = Types.newParameterizedType(
            ApiEnvelope::class.java,
            Types.newParameterizedType(ItemsPayloadDto::class.java, TripSummaryDto::class.java),
        )
        val adapter = moshi.adapter<ApiEnvelope<ItemsPayloadDto<TripSummaryDto>>>(envelopeType)
        val rawJson = """
            {
              "success": true,
              "data": {
                "items": [
                  {
                    "id": 91,
                    "company_id": 12,
                    "company_name": "شركة المتصدار",
                    "logo_path": {"path": "/uploads/logo.png"},
                    "interior_image_path": "uploads\\buses\\int.jpg",
                    "gallery_images": {
                      "0": {"image_path": "uploads/buses/ext.jpg"},
                      "1": {"url": "http://localhost/uploads/buses/vip.jpg"}
                    },
                    "origin_name": "صنعاء",
                    "destination_name": "جدة",
                    "departure_at": "2026-12-20 08:00:00",
                    "amount": 50000,
                    "currency_symbol": "ر.ي",
                    "available_seats": 35
                  },
                  {
                    "id": 92,
                    "company_name": "شركة النور",
                    "gallery_images": "[\"uploads/buses/a.jpg\",\"uploads/buses/b.jpg\"]",
                    "origin_name": "عدن",
                    "destination_name": "المكلا",
                    "departure_at": "2026-12-21 09:00:00",
                    "amount": 18000,
                    "currency_symbol": "ر.ي",
                    "available_seats": 28
                  }
                ]
              }
            }
        """.trimIndent()

        val parsed = adapter.fromJson(rawJson)
        assertNotNull(parsed)
        val trips = parsed!!.data!!.items!!.map { it.toDomain() }
        assertEquals(2, trips.size)

        val trip91 = trips[0]
        assertEquals("12", trip91.companyId)
        assertEquals("https://hayyansaffer.mihosting.site/uploads/logo.png", trip91.carrierLogoUrl)
        assertEquals(
            listOf(
                "https://hayyansaffer.mihosting.site/uploads/buses/ext.jpg",
                "https://hayyansaffer.mihosting.site/uploads/buses/vip.jpg",
                "https://hayyansaffer.mihosting.site/uploads/buses/int.jpg",
            ),
            trip91.galleryImages,
        )

        val trip92 = trips[1]
        assertEquals(
            listOf(
                "https://hayyansaffer.mihosting.site/uploads/buses/a.jpg",
                "https://hayyansaffer.mihosting.site/uploads/buses/b.jpg",
            ),
            trip92.galleryImages,
        )
    }

    @Test
    fun `trip stop computes scheduled time from offset minutes and payment options parse tax settings`() {
        val stop = com.example.data.remote.dto.TripStopDto(
            id = "st-2",
            cityName = "تعز",
            stationName = "محطة تعز",
            stationAddress = "شارع التحرير",
            stopOrder = 2,
            arrivalOffsetMinutes = 150,
            departureOffsetMinutes = 165,
        ).toDomain(tripDepartureAt = "2026-12-20 08:00:00")

        assertEquals("2026-12-20 10:30", stop.scheduledTime)
        assertEquals("شارع التحرير", stop.stationAddress)
        assertEquals(150, stop.arrivalOffsetMinutes)

        val taxJson = """
            {
              "success": true,
              "data": {
                "settings": { "allow_bank_transfer": 1, "allow_gateway": 1 },
                "tax": { "enabled": true, "rate": 15.0, "label_ar": "ضريبة القيمة المضافة", "invoice_mode": "exclusive" },
                "gateway": {
                  "providers": [
                    { "code": "moyasar", "display_name": "Moyasar Cards", "methods": ["mada", "visa"] }
                  ]
                }
              }
            }
        """.trimIndent()
        val parsed = PaymentOptionsParser.parse(taxJson)
        val gateway = parsed.first { it.code == "gateway" }
        val tax = requireNotNull(gateway.taxSettings)
        assertTrue(tax.enabled)
        assertEquals(15.0, tax.rate, 0.01)
        assertEquals(1, gateway.gatewayProviders.size)
        assertEquals("Moyasar Cards", gateway.gatewayProviders.first().displayName)
    }

    @Test
    fun `qr code generator builds valid ISO 18004 matrix with finder patterns for server tokens`() {
        val shortToken = "RHL-TKT-2026-99881"
        val m1 = com.example.ui.components.QrCodeGenerator.encodeToMatrix(shortToken)
        assertNotNull(m1)
        assertEquals(25, m1!!.size) // Version 2 covers 18 bytes in Byte mode at ECC L
        // Top-left 7x7 finder corners must be dark
        assertTrue(m1[0][0])
        assertTrue(m1[0][6])
        assertTrue(m1[6][0])
        assertTrue(m1[3][3])
        assertFalse(m1[1][1])

        // Larger token (~70 chars) uses higher version cleanly
        val longToken = "https://rihla.test/tickets/verify/a9f3e7b1c2d4e6f80123456789abcdef"
        val m2 = com.example.ui.components.QrCodeGenerator.encodeToMatrix(longToken)
        assertNotNull(m2)
        assertTrue(m2!!.size >= 33)
        assertNull(com.example.ui.components.QrCodeGenerator.encodeToMatrix("   "))
    }

    @Test
    fun `seat calculator supports 32-seat 2+2 serpentine, 32-seat 2+1, 1+1, 1+2, and explicit aisle`() {
        // 1. Unpositioned 32-seat bus (2+2 serpentine, must NOT use 52-seat layout)
        val unpositioned32 = SeatMapDto(
            tripId = "t-32-flat",
            rows = 8,
            columns = 4,
            seats = (1..32).map { n ->
                BusSeatDto(id = "$n", seatCode = "${100 + n}", seatRow = 1, columnCode = "A", seatIsAvailable = true)
            },
        ).toDomain()
        assertEquals(32, unpositioned32.seats.size)
        assertEquals((1..32).map { it.toString() }, unpositioned32.seats.map { it.displayNumber })
        val rows32 = SeatLayoutCalculator.buildCoachRows(unpositioned32)
        assertEquals(8, rows32.size)
        assertEquals("1", (rows32[0][0] as CoachSlot.Seat).seat.displayNumber)
        assertEquals("2", (rows32[0][1] as CoachSlot.Seat).seat.displayNumber)
        assertTrue(rows32[0][2] is CoachSlot.Aisle)
        assertEquals("3", (rows32[0][3] as CoachSlot.Seat).seat.displayNumber)
        assertEquals("4", (rows32[0][4] as CoachSlot.Seat).seat.displayNumber)
        // Row 2 serpentine reversed: 8, 7 | Aisle | 6, 5
        assertEquals("8", (rows32[1][0] as CoachSlot.Seat).seat.displayNumber)
        assertEquals("7", (rows32[1][1] as CoachSlot.Seat).seat.displayNumber)
        assertTrue(rows32[1][2] is CoachSlot.Aisle)
        assertEquals("6", (rows32[1][3] as CoachSlot.Seat).seat.displayNumber)
        assertEquals("5", (rows32[1][4] as CoachSlot.Seat).seat.displayNumber)
        // Row 8 serpentine reversed: 32, 31 | Aisle | 30, 29
        assertEquals("32", (rows32[7][0] as CoachSlot.Seat).seat.displayNumber)
        assertEquals("31", (rows32[7][1] as CoachSlot.Seat).seat.displayNumber)
        assertEquals("30", (rows32[7][3] as CoachSlot.Seat).seat.displayNumber)
        assertEquals("29", (rows32[7][4] as CoachSlot.Seat).seat.displayNumber)
        assertEquals("٣٢ مقعداً • توزيع ٢+٢", SeatLayoutCalculator.describeLayout(unpositioned32, isArabic = true))
        assertEquals("32 seats • Layout 2+2", SeatLayoutCalculator.describeLayout(unpositioned32, isArabic = false))

        // 2. Grid-coordinated 32-seat 2+1 bus (10 rows x 3 + 1 row x 2) with offset backend IDs
        val seats32TwoPlusOne = mutableListOf<BusSeatDto>()
        var rawId = 201
        for (r in 1..10) {
            for (c in listOf("A", "B", "C")) {
                val id = rawId++
                seats32TwoPlusOne += BusSeatDto(id = "$id", seatCode = "$id", seatRow = r, columnCode = c, seatIsAvailable = true)
            }
        }
        seats32TwoPlusOne += BusSeatDto(id = "${rawId}", seatCode = "${rawId}", seatRow = 11, columnCode = "A", seatIsAvailable = true)
        rawId++
        seats32TwoPlusOne += BusSeatDto(id = "${rawId}", seatCode = "${rawId}", seatRow = 11, columnCode = "B", seatIsAvailable = true)
        val map32TwoPlusOne = SeatMapDto(tripId = "t-32-21", rows = 11, columns = 3, seats = seats32TwoPlusOne).toDomain()
        assertEquals(32, map32TwoPlusOne.seats.size)
        val rows32TwoPlusOne = SeatLayoutCalculator.buildCoachRows(map32TwoPlusOne)
        assertEquals(11, rows32TwoPlusOne.size)
        assertEquals("1", (rows32TwoPlusOne[0][0] as CoachSlot.Seat).seat.displayNumber)
        assertEquals("2", (rows32TwoPlusOne[0][1] as CoachSlot.Seat).seat.displayNumber)
        assertTrue(rows32TwoPlusOne[0][2] is CoachSlot.Aisle)
        assertEquals("3", (rows32TwoPlusOne[0][3] as CoachSlot.Seat).seat.displayNumber)
        // Row 2 serpentine RTL: col1=6, col2=5 | Aisle | col3=4
        assertEquals("6", (rows32TwoPlusOne[1][0] as CoachSlot.Seat).seat.displayNumber)
        assertEquals("5", (rows32TwoPlusOne[1][1] as CoachSlot.Seat).seat.displayNumber)
        assertTrue(rows32TwoPlusOne[1][2] is CoachSlot.Aisle)
        assertEquals("4", (rows32TwoPlusOne[1][3] as CoachSlot.Seat).seat.displayNumber)
        assertEquals("31", (rows32TwoPlusOne[10][0] as CoachSlot.Seat).seat.displayNumber)
        assertEquals("32", (rows32TwoPlusOne[10][1] as CoachSlot.Seat).seat.displayNumber)
        assertEquals("٣٢ مقعداً • توزيع ٢+١", SeatLayoutCalculator.describeLayout(map32TwoPlusOne, isArabic = true))

        // 3. 1+1 compact VIP minibus (columns = 2)
        val mapOnePlusOne = SeatMapDto(
            tripId = "t-1-1",
            rows = 2,
            columns = 2,
            seats = listOf(
                BusSeatDto(id = "1", seatCode = "1", seatRow = 1, columnCode = "A", seatIsAvailable = true),
                BusSeatDto(id = "2", seatCode = "2", seatRow = 1, columnCode = "B", seatIsAvailable = true),
                BusSeatDto(id = "3", seatCode = "3", seatRow = 2, columnCode = "A", seatIsAvailable = true),
                BusSeatDto(id = "4", seatCode = "4", seatRow = 2, columnCode = "B", seatIsAvailable = true),
            ),
        ).toDomain()
        val rowsOnePlusOne = SeatLayoutCalculator.buildCoachRows(mapOnePlusOne)
        assertEquals(2, rowsOnePlusOne.size)
        assertEquals(3, rowsOnePlusOne[0].size)
        assertEquals("1", (rowsOnePlusOne[0][0] as CoachSlot.Seat).seat.displayNumber)
        assertTrue(rowsOnePlusOne[0][1] is CoachSlot.Aisle)
        assertEquals("2", (rowsOnePlusOne[0][2] as CoachSlot.Seat).seat.displayNumber)
        assertEquals("4 seats • Layout 1+1", SeatLayoutCalculator.describeLayout(mapOnePlusOne, isArabic = false))

        // 4. 1+2 bus with aisleAfterColumn = 1
        val mapOnePlusTwo = SeatMapDto(
            tripId = "t-1-2",
            rows = 1,
            columns = 3,
            aisleAfterColumn = 1,
            seats = listOf(
                BusSeatDto(id = "1", seatCode = "1", seatRow = 1, columnCode = "A", seatIsAvailable = true),
                BusSeatDto(id = "2", seatCode = "2", seatRow = 1, columnCode = "B", seatIsAvailable = true),
                BusSeatDto(id = "3", seatCode = "3", seatRow = 1, columnCode = "C", seatIsAvailable = true),
            ),
        ).toDomain()
        val rowsOnePlusTwo = SeatLayoutCalculator.buildCoachRows(mapOnePlusTwo)
        assertEquals("1", (rowsOnePlusTwo[0][0] as CoachSlot.Seat).seat.displayNumber)
        assertTrue(rowsOnePlusTwo[0][1] is CoachSlot.Aisle)
        assertEquals("2", (rowsOnePlusTwo[0][2] as CoachSlot.Seat).seat.displayNumber)
        assertEquals("3", (rowsOnePlusTwo[0][3] as CoachSlot.Seat).seat.displayNumber)
        assertEquals("3 seats • Layout 1+2", SeatLayoutCalculator.describeLayout(mapOnePlusTwo, isArabic = false))

        // 5. Explicit AISLE & DOOR cells preserved cleanly
        val explicitAisleMap = SeatMapDto(
            tripId = "t-door",
            rows = 2,
            columns = 4,
            seats = listOf(
                BusSeatDto(id = "1", seatCode = "1", seatRow = 1, column = 1, seatType = "standard", seatIsAvailable = true),
                BusSeatDto(id = "a1", seatCode = "A1", seatRow = 1, column = 2, seatType = "aisle", seatIsAvailable = false),
                BusSeatDto(id = "d1", seatCode = "DOOR", seatRow = 1, column = 3, seatType = "door", seatIsAvailable = false),
                BusSeatDto(id = "2", seatCode = "2", seatRow = 1, column = 4, seatType = "standard", seatIsAvailable = true),
            ),
        ).toDomain()
        val explicitRows = SeatLayoutCalculator.buildCoachRows(explicitAisleMap)
        assertEquals(1, explicitRows.size)
        assertEquals("1", (explicitRows[0][0] as CoachSlot.Seat).seat.displayNumber)
        assertTrue(explicitRows[0][1] is CoachSlot.Aisle)
        assertEquals(SeatType.DOOR, (explicitRows[0][2] as CoachSlot.Seat).seat.type)
        assertEquals("2", (explicitRows[0][3] as CoachSlot.Seat).seat.displayNumber)

        // 6. C1..C4 column codes + skipped aisle col 3 in 2+1 + offset renumbering on 32-seat bus
        val cCode32 = SeatMapDto(
            tripId = "t-c-code",
            rows = 1,
            columns = 4,
            seats = listOf(
                BusSeatDto(id = "41", seatCode = "41", seatRow = 1, columnCode = "C1", seatIsAvailable = true),
                BusSeatDto(id = "42", seatCode = "42", seatRow = 1, columnCode = "C2", seatIsAvailable = true),
                BusSeatDto(id = "43", seatCode = "43", seatRow = 1, columnCode = "C4", seatIsAvailable = true),
            ),
        ).toDomain()
        assertEquals(listOf("1", "2", "3"), cCode32.seats.map { it.displayNumber })
        val cRows = SeatLayoutCalculator.buildCoachRows(cCode32)
        assertEquals(4, cRows[0].size) // 2 seats + aisle + 1 seat
        assertEquals("1", (cRows[0][0] as CoachSlot.Seat).seat.displayNumber)
        assertEquals("2", (cRows[0][1] as CoachSlot.Seat).seat.displayNumber)
        assertTrue(cRows[0][2] is CoachSlot.Aisle)
        assertEquals("3", (cRows[0][3] as CoachSlot.Seat).seat.displayNumber)

        // 7. Live-server 7001..7032 32-seat 2+2 grid renumbers sequentially & serpentine (1..4, 8..5, ...)
        val colsABCD = listOf("A", "B", "C", "D")
        val seats7001 = (0 until 32).map { idx ->
            val r = (idx / 4) + 1
            val c = colsABCD[idx % 4]
            val code = (7001 + idx).toString()
            BusSeatDto(
                id = code,
                seatCode = code,
                seatRow = r,
                columnCode = c,
                seatIsAvailable = idx > 1,
                isBooked = idx <= 1,
                seatGender = when (idx) {
                    0 -> "male"
                    1 -> "female"
                    else -> null
                },
            )
        }
        val map7001 = SeatMapDto(tripId = "t-7001", rows = 8, columns = 4, seats = seats7001).toDomain()
        val rows7001 = SeatLayoutCalculator.buildCoachRows(map7001)
        assertEquals(8, rows7001.size)
        assertEquals("1", (rows7001[0][0] as CoachSlot.Seat).seat.displayNumber)
        assertEquals("7001", (rows7001[0][0] as CoachSlot.Seat).seat.seatNumber)
        assertEquals("2", (rows7001[0][1] as CoachSlot.Seat).seat.displayNumber)
        assertTrue(rows7001[0][2] is CoachSlot.Aisle)
        assertEquals("3", (rows7001[0][3] as CoachSlot.Seat).seat.displayNumber)
        assertEquals("4", (rows7001[0][4] as CoachSlot.Seat).seat.displayNumber)
        // Row 2 serpentine: 8, 7 | Aisle | 6, 5
        assertEquals("8", (rows7001[1][0] as CoachSlot.Seat).seat.displayNumber)
        assertEquals("7", (rows7001[1][1] as CoachSlot.Seat).seat.displayNumber)
        assertEquals("6", (rows7001[1][3] as CoachSlot.Seat).seat.displayNumber)
        assertEquals("5", (rows7001[1][4] as CoachSlot.Seat).seat.displayNumber)

        // 8. Straight row-by-row 1..32 from backend is normalized to serpentine Row 2 = 8,7 | 6,5
        val straight32 = (0 until 32).map { idx ->
            BusSeatDto(
                id = "${idx + 1}",
                seatCode = "${idx + 1}",
                seatRow = (idx / 4) + 1,
                columnCode = colsABCD[idx % 4],
                seatIsAvailable = true,
            )
        }
        val rowsStraight32 = SeatLayoutCalculator.buildCoachRows(
            SeatMapDto(tripId = "t-straight-32", rows = 8, columns = 4, seats = straight32).toDomain(),
        )
        assertEquals("8", (rowsStraight32[1][0] as CoachSlot.Seat).seat.displayNumber)
        assertEquals("7", (rowsStraight32[1][1] as CoachSlot.Seat).seat.displayNumber)
        assertEquals("6", (rowsStraight32[1][3] as CoachSlot.Seat).seat.displayNumber)
        assertEquals("5", (rowsStraight32[1][4] as CoachSlot.Seat).seat.displayNumber)
    }

    @Test
    fun `canonical 52-seat grid with offset codes, 32-seat range validation, layout_type inference, and driverOnLeft mirroring work accurately`() {
        // 1. Canonical 52-seat coach with explicit grid coordinates (Row 1: 3 seats; Rows 2..12: 4 seats; Row 13: 5 seats)
        // and offset backend codes 101..152 must preserve canonical 52-seat reference order (not reverse Row 2 into wrong serpentine!)
        val grid52Dtos = mutableListOf<BusSeatDto>()
        var raw = 101
        grid52Dtos += BusSeatDto(id = "${raw}", seatCode = "${raw++}", seatRow = 1, column = 1, seatIsAvailable = true)
        grid52Dtos += BusSeatDto(id = "${raw}", seatCode = "${raw++}", seatRow = 1, column = 4, seatIsAvailable = true)
        grid52Dtos += BusSeatDto(id = "${raw}", seatCode = "${raw++}", seatRow = 1, column = 5, seatIsAvailable = true)
        for (r in 2..12) {
            for (c in listOf(1, 2, 4, 5)) {
                grid52Dtos += BusSeatDto(id = "${raw}", seatCode = "${raw++}", seatRow = r, column = c, seatIsAvailable = true)
            }
        }
        for (c in listOf(1, 2, 3, 4, 5)) {
            grid52Dtos += BusSeatDto(id = "${raw}", seatCode = "${raw++}", seatRow = 13, column = c, seatIsAvailable = true)
        }

        val canonicalGrid52 = SeatMapDto(
            tripId = "t-grid-52",
            rows = 13,
            columns = 5,
            layoutType = "coach_52",
            seats = grid52Dtos,
        ).toDomain()

        assertEquals(SeatLayoutType.COACH_52, canonicalGrid52.layoutType)
        val integrity52 = SeatLayoutCalculator.validateSeatMapIntegrity(canonicalGrid52)
        assertTrue(integrity52.isValid)
        assertEquals(52, integrity52.passengerSeatCount)
        assertEquals(52, integrity52.uniqueDisplayNumbersCount)
        assertTrue(integrity52.duplicateDisplayNumbers.isEmpty())
        assertTrue(integrity52.missingSequentialNumbers.isEmpty())

        val grid52Rows = SeatLayoutCalculator.buildCoachRows(canonicalGrid52)
        assertEquals(13, grid52Rows.size)
        assertEquals("1", (grid52Rows[0][0] as CoachSlot.Seat).seat.displayNumber)
        assertTrue(grid52Rows[0][1] is CoachSlot.Empty)
        assertTrue(grid52Rows[0][2] is CoachSlot.Aisle)
        assertEquals("2", (grid52Rows[0][3] as CoachSlot.Seat).seat.displayNumber)
        assertEquals("3", (grid52Rows[0][4] as CoachSlot.Seat).seat.displayNumber)
        assertEquals("7", (grid52Rows[1][0] as CoachSlot.Seat).seat.displayNumber)
        assertEquals("6", (grid52Rows[1][1] as CoachSlot.Seat).seat.displayNumber)
        assertTrue(grid52Rows[1][2] is CoachSlot.Aisle)
        assertEquals("5", (grid52Rows[1][3] as CoachSlot.Seat).seat.displayNumber)
        assertEquals("4", (grid52Rows[1][4] as CoachSlot.Seat).seat.displayNumber)
        assertEquals(listOf("52", "51", "50", "49", "48"), grid52Rows[12].map { (it as CoachSlot.Seat).seat.displayNumber })

        // 2. 32-seat bus with invalid out-of-range numbers (e.g. 35, 36) must be normalized strictly to 1..32
        val badRange32 = SeatMapDto(
            tripId = "t-32-bad-range",
            layoutType = "2+2",
            seats = ((1..30) + listOf(35, 36)).map { n ->
                BusSeatDto(id = "id_$n", seatCode = "$n", seatRow = 1, column = 1, seatIsAvailable = true)
            },
        ).toDomain()
        val integrity32 = SeatLayoutCalculator.validateSeatMapIntegrity(badRange32)
        assertTrue(integrity32.isValid)
        assertEquals(32, integrity32.passengerSeatCount)
        assertTrue(integrity32.outOfRangeNumbers.isEmpty())
        assertTrue(integrity32.missingSequentialNumbers.isEmpty())
        assertEquals((1..32).map { it.toString() }, badRange32.seats.map { it.displayNumber })

        // 3. Unpositioned 32-seat 2+1 inferred solely from layout_type = "2+1" without columns field
        val inferred32TwoPlusOne = SeatMapDto(
            tripId = "t-32-inferred-21",
            layoutType = "2+1",
            seats = (1..32).map { n ->
                BusSeatDto(id = "$n", seatCode = "$n", seatRow = 1, column = 1, seatIsAvailable = true)
            },
        ).toDomain()
        assertEquals(3, inferred32TwoPlusOne.columns)
        val rowsInferred21 = SeatLayoutCalculator.buildCoachRows(inferred32TwoPlusOne)
        assertEquals(11, rowsInferred21.size)
        assertEquals(listOf("1", "2", "3"), rowsInferred21[0].filterIsInstance<CoachSlot.Seat>().map { it.seat.displayNumber })
        assertTrue(rowsInferred21[0][2] is CoachSlot.Aisle)
        assertEquals(listOf("6", "5", "4"), rowsInferred21[1].filterIsInstance<CoachSlot.Seat>().map { it.seat.displayNumber })
        assertEquals(listOf("31", "32"), rowsInferred21[10].filterIsInstance<CoachSlot.Seat>().map { it.seat.displayNumber })
        assertTrue(SeatLayoutCalculator.validateSeatMapIntegrity(inferred32TwoPlusOne).isValid)

        // 4. Right-hand drive mirroring (driverOnLeft = false) flips unpositioned 2+2 rows cleanly
        val rhd32 = SeatMapDto(
            tripId = "t-rhd-32",
            driverOnLeft = false,
            layoutType = "2+2",
            seats = (1..8).map { n ->
                BusSeatDto(id = "$n", seatCode = "$n", seatRow = 1, column = 1, seatIsAvailable = true)
            },
        ).toDomain()
        val rhdRows = SeatLayoutCalculator.buildCoachRows(rhd32)
        // Row 1 L->R becomes [4, 3, Aisle, 2, 1] when driver is on right
        assertEquals("4", (rhdRows[0][0] as CoachSlot.Seat).seat.displayNumber)
        assertEquals("3", (rhdRows[0][1] as CoachSlot.Seat).seat.displayNumber)
        assertTrue(rhdRows[0][2] is CoachSlot.Aisle)
        assertEquals("2", (rhdRows[0][3] as CoachSlot.Seat).seat.displayNumber)
        assertEquals("1", (rhdRows[0][4] as CoachSlot.Seat).seat.displayNumber)

        // 5. Explicit numbering mode preserves reference seat labels (e.g. A1, A2, B1, B2) without overwriting
        val explicitLabels = SeatMapDto(
            tripId = "t-explicit",
            rows = 2,
            columns = 2,
            numberingMode = "explicit",
            seats = listOf(
                BusSeatDto(id = "a1", seatCode = "A1", seatRow = 1, column = 1, seatIsAvailable = true),
                BusSeatDto(id = "a2", seatCode = "A2", seatRow = 1, column = 2, seatIsAvailable = true),
                BusSeatDto(id = "b1", seatCode = "B1", seatRow = 2, column = 1, seatIsAvailable = true),
                BusSeatDto(id = "b2", seatCode = "B2", seatRow = 2, column = 2, seatIsAvailable = true),
            ),
        ).toDomain()
        assertEquals(SeatNumberingMode.EXPLICIT, explicitLabels.numberingMode)
        assertEquals(listOf("A1", "A2", "B1", "B2"), explicitLabels.seats.map { it.displayNumber })
        assertTrue(SeatLayoutCalculator.validateSeatMapIntegrity(explicitLabels).isValid)
    }
}
