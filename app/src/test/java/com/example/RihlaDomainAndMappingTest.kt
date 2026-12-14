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
        assertTrue(NetworkConfig.isHttpsValidForRelease("https://api.example.com/api/v1/", isDebugBuild = false))
        assertTrue(NetworkConfig.isHttpsValidForRelease("http://10.0.2.2/api/v1/", isDebugBuild = true))
        assertEquals(
            "http://100.88.166.4:8081/rihla-site/api/v1/",
            NetworkConfig.normalizedBaseUrlForRetrofit(),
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
        val normalizedBase = "http://100.88.166.4:8081/rihla-site/api/v1/"
        val rewrittenHealth = RihlaAuthCsrfInterceptor.rewriteToIndexRoute(
            originalUrl = "http://100.88.166.4:8081/rihla-site/api/v1/health".toHttpUrl(),
            normalizedBaseUrl = normalizedBase,
        )
        assertEquals("/rihla-site/api/v1/index.php", rewrittenHealth.encodedPath)
        assertEquals("health", rewrittenHealth.queryParameter("route"))

        val rewrittenSearch = RihlaAuthCsrfInterceptor.rewriteToIndexRoute(
            originalUrl = "http://100.88.166.4:8081/rihla-site/api/v1/trips/search?origin_city_id=1&destination_city_id=2&date=2026-12-20".toHttpUrl(),
            normalizedBaseUrl = normalizedBase,
        )
        assertEquals("/rihla-site/api/v1/index.php", rewrittenSearch.encodedPath)
        assertEquals("trips/search", rewrittenSearch.queryParameter("route"))
        assertEquals("1", rewrittenSearch.queryParameter("origin_city_id"))
        assertEquals("2", rewrittenSearch.queryParameter("destination_city_id"))
        assertEquals("2026-12-20", rewrittenSearch.queryParameter("date"))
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
        val base = "http://100.88.166.4:8081/rihla-site/api/v1/index.php"
        assertEquals(
            "http://100.88.166.4:8081/rihla-site/uploads/buses/int.jpg",
            NetworkConfig.resolveMediaUrl("uploads/buses/int.jpg", base),
        )
        assertEquals(
            "http://100.88.166.4:8081/rihla-site/uploads/logo.png",
            NetworkConfig.resolveMediaUrl("/uploads/logo.png", base),
        )
        assertEquals(
            "http://100.88.166.4:8081/rihla-site/uploads/logo.png",
            NetworkConfig.resolveMediaUrl("/rihla-site/uploads/logo.png", base),
        )
        assertEquals(
            "https://cdn.rihla.app/bus.jpg",
            NetworkConfig.resolveMediaUrl("https://cdn.rihla.app/bus.jpg", base),
        )
        assertEquals(
            "http://100.88.166.4:8081/rihla-site/uploads/buses/1.jpg",
            NetworkConfig.resolveMediaUrl("http://localhost:8081/rihla-site/uploads/buses/1.jpg", base),
        )
        assertEquals(
            "http://100.88.166.4:8081/rihla-site/uploads/buses/2.jpg",
            NetworkConfig.resolveMediaUrl("http://127.0.0.1/uploads/buses/2.jpg", base),
        )
        assertEquals(
            "http://100.88.166.4:8081/rihla-site/uploads/buses/my%20bus.jpg",
            NetworkConfig.resolveMediaUrl("uploads\\buses\\my bus.jpg", base),
        )
        assertEquals(
            "http://cdn.rihla.app/logo.png",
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
        assertEquals("http://100.88.166.4:8081/rihla-site/uploads/logo.png", trip.carrierLogoUrl)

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
        assertEquals("سياحي", TripCardFormatters.busTypeLabel("tourist", isArabic = true))
        assertEquals("إقتصادي", TripCardFormatters.busTypeLabel("economy", isArabic = true))
        assertEquals("إقتصادي", TripCardFormatters.busTypeLabel("economic", isArabic = true))
        assertEquals("إقتصادي", TripCardFormatters.busTypeLabel("standard", isArabic = true))
        assertEquals("VIP", TripCardFormatters.busTypeLabel("vip", isArabic = true))
        assertEquals("Tourist", TripCardFormatters.busTypeLabel("tourist", isArabic = false))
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
                      "1": {"url": "http://localhost/rihla-site/uploads/buses/vip.jpg"}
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
        assertEquals("http://100.88.166.4:8081/rihla-site/uploads/logo.png", trip91.carrierLogoUrl)
        assertEquals(
            listOf(
                "http://100.88.166.4:8081/rihla-site/uploads/buses/ext.jpg",
                "http://100.88.166.4:8081/rihla-site/uploads/buses/vip.jpg",
                "http://100.88.166.4:8081/rihla-site/uploads/buses/int.jpg",
            ),
            trip91.galleryImages,
        )

        val trip92 = trips[1]
        assertEquals(
            listOf(
                "http://100.88.166.4:8081/rihla-site/uploads/buses/a.jpg",
                "http://100.88.166.4:8081/rihla-site/uploads/buses/b.jpg",
            ),
            trip92.galleryImages,
        )
    }

    @Test
    fun `canonical 32-seat coach layout matches 2 plus 1 design with door gap and 4-seat back row`() {
        val seats32 = (1..32).map { n ->
            BusSeatDto(id = "$n", seatCode = "$n", seatRow = 1, columnCode = "A", seatIsAvailable = 1, isBooked = 0)
        }
        val rows32 = SeatLayoutCalculator.buildCoachRows(SeatMapDto(tripId = "t-32", seats = seats32).toDomain())
        assertEquals(11, rows32.size)

        // Row 1: [1, 2, Aisle, 3]
        assertEquals(4, rows32[0].size)
        assertEquals("1", (rows32[0][0] as CoachSlot.Seat).seat.seatNumber)
        assertEquals("2", (rows32[0][1] as CoachSlot.Seat).seat.seatNumber)
        assertTrue(rows32[0][2] is CoachSlot.Aisle)
        assertEquals("3", (rows32[0][3] as CoachSlot.Seat).seat.seatNumber)

        // Row 2: [6, 5, Aisle, 4]
        assertEquals("6", (rows32[1][0] as CoachSlot.Seat).seat.seatNumber)
        assertEquals("5", (rows32[1][1] as CoachSlot.Seat).seat.seatNumber)
        assertEquals("4", (rows32[1][3] as CoachSlot.Seat).seat.seatNumber)

        // Row 4 & 5: Door gap on right side ([11,10,Aisle,Empty] & [13,12,Aisle,Empty])
        assertEquals("11", (rows32[3][0] as CoachSlot.Seat).seat.seatNumber)
        assertEquals("10", (rows32[3][1] as CoachSlot.Seat).seat.seatNumber)
        assertTrue(rows32[3][3] is CoachSlot.Empty)
        assertEquals("13", (rows32[4][0] as CoachSlot.Seat).seat.seatNumber)
        assertEquals("12", (rows32[4][1] as CoachSlot.Seat).seat.seatNumber)
        assertTrue(rows32[4][3] is CoachSlot.Empty)

        // Row 6: [15, 14, Aisle, 25]
        assertEquals("15", (rows32[5][0] as CoachSlot.Seat).seat.seatNumber)
        assertEquals("14", (rows32[5][1] as CoachSlot.Seat).seat.seatNumber)
        assertEquals("25", (rows32[5][3] as CoachSlot.Seat).seat.seatNumber)

        // Row 11: continuous 4-seat back row [32, 31, 30, 29]
        assertEquals(listOf("32", "31", "30", "29"), rows32[10].map { (it as CoachSlot.Seat).seat.seatNumber })
    }

    @Test
    fun `arabic bus type labels normalize tourist variants and booking statuses support completed and expired`() {
        assertEquals("سياحي", TripCardFormatters.busTypeLabel("tourist", isArabic = true))
        assertEquals("سياحي", TripCardFormatters.busTypeLabel("tourist_bus", isArabic = true))
        assertEquals("سياحي", TripCardFormatters.busTypeLabel("touristic", isArabic = true))
        assertEquals("سياحي", TripCardFormatters.busTypeLabel("coach", isArabic = true))
        assertEquals("سياحي", TripCardFormatters.busTypeLabel("سياحة", isArabic = true))
        assertEquals("سياحي", TripCardFormatters.busTypeLabel("حافلة سياحية", isArabic = true))
        assertEquals("Tourist", TripCardFormatters.busTypeLabel("سياحي", isArabic = false))

        val touristTrip = TripSummaryDto(
            id = "t-tour",
            companyName = "شركة المتصدار",
            originName = "صنعاء",
            destinationName = "جدة",
            departureAt = "2026-12-20 08:00:00",
            amount = 50000.0,
            currencySymbol = "ر.ي",
            busType = "tourist_bus",
            availableSeats = 32,
        ).toDomain()
        assertEquals("سياحي", TripCardFormatters.busTypeLabel(touristTrip.busClassLabel, isArabic = true))

        assertEquals(BookingStatus.COMPLETED, BookingStatus.fromApi("completed"))
        assertEquals(BookingStatus.EXPIRED, BookingStatus.fromApi("expired"))
        assertEquals(true, com.example.data.remote.dto.parseFlexibleBool(1))
        assertEquals(false, com.example.data.remote.dto.parseFlexibleBool("0"))
    }
}
