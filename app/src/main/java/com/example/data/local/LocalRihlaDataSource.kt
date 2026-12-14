package com.example.data.local

import com.example.core.network.ApiError
import com.example.core.network.ApiResult
import com.example.data.repository.LoginOutcome
import com.example.domain.model.AppNotification
import com.example.domain.model.BankAccountOption
import com.example.domain.model.BookingRecord
import com.example.domain.model.BookingStatus
import com.example.domain.model.BusSeat
import com.example.domain.model.CityOption
import com.example.domain.model.CompanyRatingSummary
import com.example.domain.model.CountryOption
import com.example.domain.model.OtpChallenge
import com.example.domain.model.OtpChannel
import com.example.domain.model.OtpPurpose
import com.example.domain.model.PassengerForm
import com.example.domain.model.PassengerGender
import com.example.domain.model.PaymentChannelOption
import com.example.domain.model.SeatMap
import com.example.domain.model.SeatOccupantGender
import com.example.domain.model.SeatStatus
import com.example.domain.model.SeatType
import com.example.domain.model.TicketRecord
import com.example.domain.model.TripDetail
import com.example.domain.model.TripReviewResult
import com.example.domain.model.TripSegment
import com.example.domain.model.TripStop
import com.example.domain.model.TripSummary
import com.example.domain.model.UserProfile
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale
import java.util.UUID

/**
 * Stateful offline/demo data source seeded from Rihla's catalog schema (cities, carriers,
 * corridors, banks, 2+2 coach seat maps, bookings, e-tickets, and notifications).
 * Used automatically when no live Rihla PHP backend is reachable so all 18 screens remain
 * interactive without network hangs.
 */
class LocalRihlaDataSource {

    private val lock = Any()

    private data class StoredUser(
        val profile: UserProfile,
        val password: String,
    )

    private data class SeedTrip(
        val summary: TripSummary,
        val originCityId: String,
        val destinationCityId: String,
        val stops: List<TripStop>,
        val segments: List<TripSegment>,
        val amenities: List<String>,
        val policies: List<String>,
    )

    private data class OtpSession(
        val challenge: OtpChallenge,
        val userId: String?,
        val identifier: String,
    )

    private val countries = listOf(
        CountryOption(id = "1", name = "اليمن", phoneCode = "+967"),
        CountryOption(id = "2", name = "السعودية", phoneCode = "+966"),
        CountryOption(id = "3", name = "الإمارات", phoneCode = "+971"),
    )

    private val cities = listOf(
        CityOption(id = "1", name = "صنعاء", countryId = "1"),
        CityOption(id = "2", name = "تعز", countryId = "1"),
        CityOption(id = "4", name = "معبر", countryId = "1"),
        CityOption(id = "5", name = "ذمار", countryId = "1"),
        CityOption(id = "6", name = "إب", countryId = "1"),
        CityOption(id = "14", name = "عدن", countryId = "1"),
        CityOption(id = "15", name = "المكلا", countryId = "1"),
        CityOption(id = "3", name = "جدة", countryId = "2"),
        CityOption(id = "7", name = "الرياض", countryId = "2"),
        CityOption(id = "8", name = "المدينة المنورة", countryId = "2"),
        CityOption(id = "9", name = "الدمام", countryId = "2"),
        CityOption(id = "11", name = "شرورة", countryId = "2"),
        CityOption(id = "12", name = "الطائف", countryId = "2"),
        CityOption(id = "13", name = "مكة", countryId = "2"),
        CityOption(id = "16", name = "دبي", countryId = "3"),
        CityOption(id = "17", name = "أبوظبي", countryId = "3"),
    )

    private val cityNamesById = cities.associate { it.id to it.name }

    private val bankAccounts = listOf(
        BankAccountOption(
            id = "bank-1",
            bankName = "بنك الكريمي للتمويل الأصغر",
            accountHolder = "الغزالي للسفريات والسياحة",
            accountNumber = "75767864",
            iban = "YE00KRMI000075767864",
        ),
        BankAccountOption(
            id = "bank-2",
            bankName = "مصرف الراجحي",
            accountHolder = "شركة رِحلة للنقل الدولي",
            accountNumber = "308000010006080941234",
            iban = "SA4580000308608010941234",
        ),
    )

    private val paymentChannels = listOf(
        PaymentChannelOption(
            id = "bank_transfer",
            code = "bank_transfer",
            name = "التحويل البنكي",
            requiresTransferReference = true,
            requiresReceiptUpload = true,
            bankAccounts = bankAccounts,
        ),
        PaymentChannelOption(
            id = "company",
            code = "company",
            name = "الدفع في مكتب الشركة",
            requiresTransferReference = false,
            requiresReceiptUpload = false,
        ),
        PaymentChannelOption(
            id = "gateway",
            code = "gateway",
            name = "الدفع الإلكتروني (وضع المعاينة)",
            requiresTransferReference = false,
            requiresReceiptUpload = false,
        ),
    )

    private val users = mutableListOf(
        StoredUser(
            profile = UserProfile(
                id = "u-demo-1",
                fullName = "عمر الغزالي",
                username = "traveler",
                email = "traveler@rihla.app",
                phoneCountryCode = "+967",
                phone = "771234567",
                countryId = "1",
                countryName = "اليمن",
                cityId = "1",
                cityName = "صنعاء",
            ),
            password = "12345678",
        ),
    )

    private var activeUserId: String? = null
    private val otpSessions = mutableMapOf<String, OtpSession>()
    private val seatMapsByTrip = mutableMapOf<String, MutableList<BusSeat>>()
    private val bookings = mutableListOf<BookingRecord>()
    private val tickets = mutableMapOf<String, TicketRecord>()
    private val notifications = mutableListOf<AppNotification>()
    private var bookingSequence = 103

    private val seedTrips: List<SeedTrip> = buildSeedTrips()

    init {
        seedTrips.forEach { trip ->
            seatMapsByTrip[trip.summary.id] = buildCoachSeats(
                tripId = trip.summary.id,
                price = trip.summary.priceAmount,
                currency = trip.summary.currencyCode,
            ).toMutableList()
        }

        val yesterday = dateOffset(-2)
        val tomorrow = dateOffset(1)
        val plusThreeDays = dateOffset(3)
        val issuedToday = "${dateOffset(0)} 09:15"

        val completedBooking = BookingRecord(
            id = "b-100",
            bookingNumber = "RHL-2026-100",
            status = BookingStatus.COMPLETED,
            statusLabel = "مكتمل",
            routeSummary = "صنعاء ← جدة",
            travelDate = yesterday,
            departureTime = "22:14",
            carrierName = "شركة المتصدار",
            totalAmount = 50000.0,
            currencyCode = "ر.ي",
            seatNumbers = listOf("10"),
            passengerNames = listOf("عمر الغزالي"),
            serverMessage = "اكتملت الرحلة بنجاح. يمكنك الآن تقييم تجربتك مع الشركة.",
            ticketId = "tk-100",
            tripId = "27",
            companyId = "1",
            reviewSubmitted = false,
        )
        val confirmedBooking = BookingRecord(
            id = "b-101",
            bookingNumber = "RHL-2026-101",
            status = BookingStatus.CONFIRMED,
            statusLabel = "مؤكد",
            routeSummary = "صنعاء ← جدة",
            travelDate = tomorrow,
            departureTime = "22:14",
            carrierName = "شركة المتصدار",
            totalAmount = 50000.0,
            currencyCode = "ر.ي",
            seatNumbers = listOf("14"),
            passengerNames = listOf("عمر الغزالي"),
            serverMessage = "تم تأكيد الحجز وإصدار التذكرة الإلكترونية.",
            ticketId = "tk-101",
            tripId = "27",
            companyId = "1",
        )
        val pendingBooking = BookingRecord(
            id = "b-102",
            bookingNumber = "RHL-2026-102",
            status = BookingStatus.PENDING,
            statusLabel = "بانتظار مراجعة الإيصال",
            routeSummary = "الرياض ← الدمام",
            travelDate = plusThreeDays,
            departureTime = "17:30",
            carrierName = "شركة العاديات السريعة",
            totalAmount = 110.0,
            currencyCode = "ر.س",
            seatNumbers = listOf("8"),
            passengerNames = listOf("عمر الغزالي"),
            serverMessage = "بانتظار رفع أو تأكيد إيصال التحويل البنكي.",
            ticketId = null,
            tripId = "34",
            companyId = "3",
        )
        bookings.add(completedBooking)
        bookings.add(confirmedBooking)
        bookings.add(pendingBooking)

        tickets["tk-100"] = TicketRecord(
            id = "tk-100",
            ticketNumber = "TKT-2026-100",
            bookingId = "b-100",
            qrPayload = "RIHLA|TKT-2026-100|RHL-2026-100|SEAT-10|VERIFIED",
            qrImageUrl = null,
            passengerName = "عمر الغزالي",
            seatNumber = "10",
            routeSummary = "صنعاء ← جدة",
            departureTime = "22:14",
            issuedAt = yesterday,
        )

        tickets["tk-101"] = TicketRecord(
            id = "tk-101",
            ticketNumber = "TKT-2026-101",
            bookingId = "b-101",
            qrPayload = "RIHLA|TKT-2026-101|RHL-2026-101|SEAT-14|VERIFIED",
            qrImageUrl = null,
            passengerName = "عمر الغزالي",
            seatNumber = "14",
            routeSummary = "صنعاء ← جدة",
            departureTime = "22:14",
            issuedAt = issuedToday,
        )

        notifications.add(
            AppNotification(
                id = "n-101",
                title = "تم تأكيد الحجز RHL-2026-101",
                body = "تذكرتك الإلكترونية لرحلة صنعاء ← جدة جاهزة للعرض عند الصعود.",
                createdAt = issuedToday,
                isRead = false,
                type = "booking_confirmed",
                referenceType = "booking",
                referenceId = "b-101",
            ),
        )
        notifications.add(
            AppNotification(
                id = "n-102",
                title = "بانتظار إثبات الدفع للحجز RHL-2026-102",
                body = "يرجى إرفاق إيصال التحويل البنكي لرحلة الرياض ← الدمام لإصدار التذكرة.",
                createdAt = "${dateOffset(0)} 08:40",
                isRead = true,
                type = "payment_pending",
                referenceType = "booking",
                referenceId = "b-102",
            ),
        )
    }

    fun getCurrentUser(): ApiResult<UserProfile> = synchronized(lock) {
        val user = users.firstOrNull { it.profile.id == activeUserId }?.profile
        if (user != null) {
            ApiResult.Success(user)
        } else {
            ApiResult.Error(ApiError.SessionExpired())
        }
    }

    fun login(identifier: String, password: String): ApiResult<LoginOutcome> = synchronized(lock) {
        val cleanId = identifier.trim()
        val matched = users.firstOrNull {
            it.profile.email.equals(cleanId, ignoreCase = true) ||
                it.profile.username.equals(cleanId, ignoreCase = true) ||
                it.profile.phone == cleanId
        }
        if (matched == null) {
            return ApiResult.Error(
                ApiError.ValidationError(
                    userMessage = "الحساب غير مسجل. يمكنك استخدام الحساب التجريبي traveler@rihla.app بكلمة مرور 12345678 أو إنشاء حساب جديد.",
                    fieldErrors = mapOf("identifier" to "الحساب غير موجود محليًا"),
                ),
            )
        }
        if (matched.password != password) {
            return ApiResult.Error(
                ApiError.ValidationError(
                    userMessage = "كلمة المرور غير صحيحة.",
                    fieldErrors = mapOf("password" to "كلمة المرور غير صحيحة"),
                ),
            )
        }
        activeUserId = matched.profile.id
        ApiResult.Success(LoginOutcome.Authenticated(matched.profile))
    }

    fun register(
        fullName: String,
        phoneCountryCode: String,
        phone: String,
        countryId: String,
        cityId: String,
        email: String,
        password: String,
    ): ApiResult<LoginOutcome> = synchronized(lock) {
        val cleanEmail = email.trim()
        if (users.any { it.profile.email.equals(cleanEmail, ignoreCase = true) }) {
            return ApiResult.Error(
                ApiError.ValidationError(
                    userMessage = "البريد الإلكتروني مسجل مسبقًا.",
                    fieldErrors = mapOf("email" to "هذا البريد مسجل بالفعل"),
                ),
            )
        }
        val countryName = countries.firstOrNull { it.id == countryId }?.name
        val cityName = cities.firstOrNull { it.id == cityId }?.name
        val newUser = UserProfile(
            id = "u-${users.size + 1}",
            fullName = fullName.trim(),
            username = cleanEmail.substringBefore("@"),
            email = cleanEmail,
            phoneCountryCode = phoneCountryCode.trim(),
            phone = phone.trim(),
            countryId = countryId.takeIf { it.isNotBlank() },
            countryName = countryName,
            cityId = cityId.takeIf { it.isNotBlank() },
            cityName = cityName,
        )
        users.add(StoredUser(newUser, password))
        activeUserId = newUser.id
        ApiResult.Success(LoginOutcome.Authenticated(newUser))
    }

    fun getOtpChannels(): ApiResult<List<OtpChannel>> = ApiResult.Success(
        listOf(
            OtpChannel("email", "البريد الإلكتروني"),
            OtpChannel("whatsapp", "واتساب"),
            OtpChannel("sms", "رسالة نصية SMS"),
        ),
    )

    fun requestOtp(
        identifier: String,
        purpose: OtpPurpose,
        channel: String?,
    ): ApiResult<OtpChallenge> = synchronized(lock) {
        val cleanId = identifier.trim()
        val matched = users.firstOrNull {
            it.profile.email.equals(cleanId, ignoreCase = true) ||
                it.profile.username.equals(cleanId, ignoreCase = true) ||
                it.profile.phone == cleanId
        } ?: users.first()

        val challengeId = "otp-${UUID.randomUUID().toString().take(8)}"
        val selectedChannel = channel?.takeIf { it.isNotBlank() } ?: "whatsapp"
        val masked = if (cleanId.contains("@")) {
            val parts = cleanId.split("@")
            "${parts.first().take(2)}***@${parts.last()}"
        } else {
            "***${cleanId.takeLast(4)}"
        }
        val challenge = OtpChallenge(
            challengeId = challengeId,
            purpose = purpose,
            maskedDestination = "$masked (رمز المعاينة: 123456)",
            channel = selectedChannel,
            resendAfterSeconds = 45,
            codeMinLength = 4,
            codeMaxLength = 8,
        )
        otpSessions[challengeId] = OtpSession(
            challenge = challenge,
            userId = matched.profile.id,
            identifier = cleanId,
        )
        ApiResult.Success(challenge)
    }

    fun resendOtp(challengeId: String, channel: String): ApiResult<OtpChallenge> = synchronized(lock) {
        val existing = otpSessions[challengeId]
            ?: return ApiResult.Error(ApiError.NotFound("انتهت جلسة رمز التحقق."))
        val refreshed = existing.challenge.copy(
            channel = channel.ifBlank { existing.challenge.channel },
            resendAfterSeconds = 45,
        )
        otpSessions[challengeId] = existing.copy(challenge = refreshed)
        ApiResult.Success(refreshed)
    }

    fun verifyOtp(
        challengeId: String,
        code: String,
        purpose: OtpPurpose,
    ): ApiResult<UserProfile?> = synchronized(lock) {
        val session = otpSessions[challengeId]
            ?: return ApiResult.Error(ApiError.NotFound("انتهت صلاحية رمز التحقق."))
        val trimmed = code.trim()
        if (trimmed != "123456" && trimmed.length < 4) {
            return ApiResult.Error(ApiError.ValidationError("رمز التحقق غير صحيح (استخدم 123456 في وضع المعاينة)."))
        }
        val user = users.firstOrNull { it.profile.id == session.userId }?.profile ?: users.first().profile
        if (purpose != OtpPurpose.PASSWORD_RECOVERY) {
            activeUserId = user.id
        }
        ApiResult.Success(user)
    }

    fun resetPassword(challengeId: String, newPassword: String): ApiResult<Unit> = synchronized(lock) {
        val session = otpSessions[challengeId]
            ?: return ApiResult.Error(ApiError.NotFound("جلسة الاستعادة غير صالحة."))
        val idx = users.indexOfFirst { it.profile.id == session.userId }
        if (idx >= 0) {
            users[idx] = users[idx].copy(password = newPassword)
        }
        ApiResult.Success(Unit)
    }

    fun updateProfile(
        fullName: String,
        email: String,
        phoneCountryCode: String,
        phone: String,
        newPassword: String?,
    ): ApiResult<UserProfile> = synchronized(lock) {
        val idx = users.indexOfFirst { it.profile.id == activeUserId }
        if (idx < 0) return ApiResult.Error(ApiError.SessionExpired())
        val current = users[idx]
        val updatedProfile = current.profile.copy(
            fullName = fullName.trim(),
            email = email.trim(),
            phoneCountryCode = phoneCountryCode.trim(),
            phone = phone.trim(),
        )
        users[idx] = current.copy(
            profile = updatedProfile,
            password = newPassword?.takeIf { it.isNotBlank() } ?: current.password,
        )
        ApiResult.Success(updatedProfile)
    }

    fun updateProfileImageLocally(): ApiResult<UserProfile> = synchronized(lock) {
        val idx = users.indexOfFirst { it.profile.id == activeUserId }
        if (idx < 0) return ApiResult.Error(ApiError.SessionExpired())
        ApiResult.Success(users[idx].profile)
    }

    fun logout() {
        synchronized(lock) {
            activeUserId = null
        }
    }

    fun getCountries(): ApiResult<List<CountryOption>> = ApiResult.Success(countries)

    fun getCities(countryId: String?): ApiResult<List<CityOption>> =
        if (countryId.isNullOrBlank()) {
            ApiResult.Success(cities)
        } else {
            ApiResult.Success(cities.filter { it.countryId == countryId })
        }

    fun getUpcomingTrips(limit: Int): ApiResult<List<TripSummary>> = synchronized(lock) {
        val list = seedTrips.take(limit.coerceAtLeast(1)).map { syncTripAvailability(it.summary) }
        ApiResult.Success(list)
    }

    fun searchTrips(
        originCityId: String,
        destinationCityId: String,
        date: String,
        passengers: Int,
    ): ApiResult<List<TripSummary>> = synchronized(lock) {
        val datePrefix = date.trim().take(10).ifBlank { dateOffset(0) }
        val exactOrCorridorMatches = seedTrips.filter { seed ->
            val available = countAvailableSeats(seed.summary.id)
            if (available < passengers) return@filter false
            val directMatch = seed.originCityId == originCityId && seed.destinationCityId == destinationCityId
            if (directMatch) return@filter true
            val originName = cityNamesById[originCityId]
            val destName = cityNamesById[destinationCityId]
            if (originName != null && destName != null) {
                val origStopIdx = seed.stops.indexOfFirst { it.cityName == originName }
                val destStopIdx = seed.stops.indexOfFirst { it.cityName == destName }
                origStopIdx >= 0 && destStopIdx > origStopIdx
            } else {
                false
            }
        }.map { seed ->
            val updatedDeparture = updateDatePart(seed.summary.departureTime, datePrefix)
            val updatedArrival = updateDatePart(seed.summary.arrivalTime, datePrefix)
            syncTripAvailability(
                seed.summary.copy(
                    departureTime = updatedDeparture,
                    arrivalTime = updatedArrival,
                ),
            )
        }

        ApiResult.Success(exactOrCorridorMatches)
    }

    fun getTripDetail(tripId: String): ApiResult<TripDetail> = synchronized(lock) {
        val seed = seedTrips.firstOrNull { it.summary.id == tripId }
            ?: return ApiResult.Error(ApiError.NotFound("الرحلة غير موجودة."))
        ApiResult.Success(
            TripDetail(
                summary = syncTripAvailability(seed.summary),
                stops = seed.stops,
                segments = seed.segments.map { seg ->
                    seg.copy(availableSeats = countAvailableSeats(tripId))
                },
                amenities = seed.amenities,
                policies = seed.policies,
            ),
        )
    }

    fun getSeatMap(tripId: String, segmentId: String?): ApiResult<SeatMap> = synchronized(lock) {
        val seed = seedTrips.firstOrNull { it.summary.id == tripId }
            ?: return ApiResult.Error(ApiError.NotFound("خريطة المقاعد غير متاحة."))
        val seats = seatMapsByTrip[tripId]?.toList().orEmpty()
        ApiResult.Success(
            SeatMap(
                tripId = tripId,
                segmentId = segmentId ?: seed.summary.defaultSegmentId,
                rows = 12,
                columns = 5,
                aisleAfterColumn = 2,
                driverOnLeft = true,
                hasDoorsMetadata = false,
                seats = seats,
                currencyCode = seed.summary.currencyCode,
            ),
        )
    }

    fun getPaymentChannels(): ApiResult<List<PaymentChannelOption>> = ApiResult.Success(paymentChannels)

    fun createBooking(
        tripId: String,
        segmentId: String?,
        seatIds: List<String>,
        passengers: List<PassengerForm>,
        paymentChannelCode: String?,
        bankAccountId: String?,
        transferReference: String?,
    ): ApiResult<BookingRecord> = synchronized(lock) {
        if (activeUserId == null) {
            return ApiResult.Error(ApiError.SessionExpired())
        }
        val seed = seedTrips.firstOrNull { it.summary.id == tripId }
            ?: return ApiResult.Error(ApiError.NotFound("الرحلة غير موجودة."))
        val tripSeats = seatMapsByTrip[tripId]
            ?: return ApiResult.Error(ApiError.NotFound("خريطة المقاعد غير متاحة."))

        val chosenIndices = mutableListOf<Int>()
        for (reqSeat in seatIds) {
            val idx = tripSeats.indexOfFirst { it.id == reqSeat || it.seatNumber == reqSeat }
            if (idx < 0 || tripSeats[idx].status != SeatStatus.AVAILABLE) {
                return ApiResult.Error(
                    ApiError.SeatConflict(
                        code = "SEAT_CONFLICT",
                        userMessage = "المقعد $reqSeat غير متاح حاليًا. تم تحديث الخريطة.",
                    ),
                )
            }
            chosenIndices.add(idx)
        }

        chosenIndices.forEachIndexed { order, seatIdx ->
            val occupantGender = when (passengers.getOrNull(order)?.gender) {
                PassengerGender.FEMALE -> SeatOccupantGender.FEMALE
                PassengerGender.MALE -> SeatOccupantGender.MALE
                null -> null
            }
            tripSeats[seatIdx] = tripSeats[seatIdx].copy(
                status = SeatStatus.RESERVED,
                occupantGender = occupantGender,
            )
        }

        val segment = seed.segments.firstOrNull { it.id == segmentId } ?: seed.segments.firstOrNull()
        val unitPrice = segment?.priceAmount ?: seed.summary.priceAmount
        val total = unitPrice * seatIds.size.coerceAtLeast(1)
        val seq = bookingSequence++
        val bookingId = "b-$seq"
        val bookingNumber = "RHL-2026-$seq"
        val isInstantConfirm = paymentChannelCode == "company" || paymentChannelCode == "gateway"
        val ticketId = if (isInstantConfirm) "tk-$seq" else null
        val seatNumbers = chosenIndices.map { tripSeats[it].seatNumber }
        val passengerNames = passengers.map { it.fullNameAr.trim() }.filter { it.isNotBlank() }
            .ifEmpty { listOf("مسافر") }

        val departureParts = seed.summary.departureTime.split(" ")
        val travelDate = departureParts.firstOrNull()?.takeIf { it.contains("-") } ?: dateOffset(0)
        val depTime = departureParts.lastOrNull() ?: seed.summary.departureTime

        val record = BookingRecord(
            id = bookingId,
            bookingNumber = bookingNumber,
            status = if (isInstantConfirm) BookingStatus.CONFIRMED else BookingStatus.PENDING,
            statusLabel = if (isInstantConfirm) "مؤكد" else "قيد مراجعة الدفع",
            routeSummary = "${seed.summary.originCityName} ← ${seed.summary.destinationCityName}",
            travelDate = travelDate,
            departureTime = depTime,
            carrierName = seed.summary.carrierName,
            totalAmount = total,
            currencyCode = seed.summary.currencyCode,
            seatNumbers = seatNumbers,
            passengerNames = passengerNames,
            serverMessage = if (isInstantConfirm) {
                "تم تأكيد الحجز وإصدار التذكرة الإلكترونية بنجاح."
            } else {
                "تم استلام طلب الحجز" +
                    (transferReference?.takeIf { it.isNotBlank() }?.let { " (مرجع: $it)" } ?: "") +
                    " وهو بانتظار المراجعة."
            },
            ticketId = ticketId,
        )
        bookings.add(0, record)

        if (ticketId != null) {
            tickets[ticketId] = TicketRecord(
                id = ticketId,
                ticketNumber = "TKT-2026-$seq",
                bookingId = bookingId,
                qrPayload = "RIHLA|TKT-2026-$seq|$bookingNumber|SEAT-${seatNumbers.joinToString(",")}|VERIFIED",
                qrImageUrl = null,
                passengerName = passengerNames.first(),
                seatNumber = seatNumbers.joinToString(", "),
                routeSummary = record.routeSummary,
                departureTime = depTime,
                issuedAt = "${dateOffset(0)} 12:00",
            )
        }

        notifications.add(
            0,
            AppNotification(
                id = "n-$seq",
                title = if (isInstantConfirm) "تأكيد الحجز $bookingNumber" else "تم تسجيل الحجز $bookingNumber",
                body = "${record.routeSummary} • مقعد ${seatNumbers.joinToString(", ")}",
                createdAt = "${dateOffset(0)} 12:00",
                isRead = false,
                type = if (isInstantConfirm) "booking_confirmed" else "booking_pending",
                referenceType = "booking",
                referenceId = bookingId,
            ),
        )

        ApiResult.Success(record)
    }

    fun getBookings(): ApiResult<List<BookingRecord>> = synchronized(lock) {
        if (activeUserId == null) return ApiResult.Error(ApiError.SessionExpired())
        ApiResult.Success(bookings.toList())
    }

    fun getBookingDetail(bookingId: String): ApiResult<BookingRecord> = synchronized(lock) {
        if (activeUserId == null) return ApiResult.Error(ApiError.SessionExpired())
        val found = bookings.firstOrNull { it.id == bookingId }
            ?: return ApiResult.Error(ApiError.NotFound("الحجز غير موجود."))
        ApiResult.Success(found)
    }

    fun cancelBooking(bookingId: String, reason: String?): ApiResult<BookingRecord> = synchronized(lock) {
        if (activeUserId == null) return ApiResult.Error(ApiError.SessionExpired())
        val idx = bookings.indexOfFirst { it.id == bookingId }
        if (idx < 0) return ApiResult.Error(ApiError.NotFound("الحجز غير موجود."))
        val existing = bookings[idx]
        val updated = existing.copy(
            status = BookingStatus.CANCELLED,
            statusLabel = "ملغي",
            serverMessage = reason?.takeIf { it.isNotBlank() }?.let { "تم إلغاء الحجز: $it" } ?: "تم إلغاء الحجز بناءً على طلبك.",
        )
        bookings[idx] = updated

        // Release reserved seats matching this booking's route & seat numbers
        seedTrips.firstOrNull {
            "${it.summary.originCityName} ← ${it.summary.destinationCityName}" == existing.routeSummary
        }?.let { seed ->
            val tripSeats = seatMapsByTrip[seed.summary.id]
            if (tripSeats != null) {
                for (i in tripSeats.indices) {
                    if (tripSeats[i].seatNumber in existing.seatNumbers) {
                        tripSeats[i] = tripSeats[i].copy(status = SeatStatus.AVAILABLE, occupantGender = null)
                    }
                }
            }
        }
        ApiResult.Success(updated)
    }

    fun submitPaymentProof(
        bookingId: String,
        transferReference: String?,
        receiptBytes: ByteArray?,
    ): ApiResult<BookingRecord> = synchronized(lock) {
        if (activeUserId == null) return ApiResult.Error(ApiError.SessionExpired())
        if (receiptBytes == null || receiptBytes.isEmpty()) {
            return ApiResult.Error(ApiError.ValidationError("يرجى إرفاق صورة إيصال التحويل لإرسالها."))
        }
        val idx = bookings.indexOfFirst { it.id == bookingId }
        if (idx < 0) return ApiResult.Error(ApiError.NotFound("الحجز غير موجود."))
        val existing = bookings[idx]
        val issuedTicketId = existing.ticketId ?: "tk-${existing.id.removePrefix("b-")}"
        val updated = existing.copy(
            status = BookingStatus.CONFIRMED,
            statusLabel = "مؤكد",
            ticketId = issuedTicketId,
            serverMessage = "تم استلام الإيصال" +
                (transferReference?.takeIf { it.isNotBlank() }?.let { " (مرجع $it)" } ?: "") +
                " وتأكيد الحجز في وضع المعاينة.",
        )
        bookings[idx] = updated
        if (!tickets.containsKey(issuedTicketId)) {
            tickets[issuedTicketId] = TicketRecord(
                id = issuedTicketId,
                ticketNumber = "TKT-${existing.bookingNumber.removePrefix("RHL-")}",
                bookingId = existing.id,
                qrPayload = "RIHLA|$issuedTicketId|${existing.bookingNumber}|SEAT-${existing.seatNumbers.joinToString(",")}|VERIFIED",
                qrImageUrl = null,
                passengerName = existing.passengerNames.firstOrNull() ?: "مسافر",
                seatNumber = existing.seatNumbers.joinToString(", "),
                routeSummary = existing.routeSummary,
                departureTime = existing.departureTime,
                issuedAt = "${dateOffset(0)} 12:00",
            )
        }
        ApiResult.Success(updated)
    }

    fun getTickets(): ApiResult<List<TicketRecord>> = synchronized(lock) {
        if (activeUserId == null) return ApiResult.Error(ApiError.SessionExpired())
        ApiResult.Success(tickets.values.toList())
    }

    fun getTicketDetail(ticketId: String): ApiResult<TicketRecord> = synchronized(lock) {
        if (activeUserId == null) return ApiResult.Error(ApiError.SessionExpired())
        val found = tickets[ticketId]
            ?: return ApiResult.Error(ApiError.NotFound("التذكرة غير موجودة."))
        ApiResult.Success(found)
    }

    fun getNotifications(): ApiResult<List<AppNotification>> = synchronized(lock) {
        if (activeUserId == null) return ApiResult.Error(ApiError.SessionExpired())
        ApiResult.Success(notifications.toList())
    }

    fun markNotificationRead(notificationId: String): ApiResult<Unit> = synchronized(lock) {
        if (activeUserId == null) return ApiResult.Error(ApiError.SessionExpired())
        for (i in notifications.indices) {
            if (notifications[i].id == notificationId) {
                notifications[i] = notifications[i].copy(isRead = true)
            }
        }
        ApiResult.Success(Unit)
    }

    fun getCompanyRatings(): ApiResult<List<CompanyRatingSummary>> = synchronized(lock) {
        val grouped = seedTrips.map { it.summary }.groupBy { it.carrierName }
        val summaries = grouped.entries.mapIndexed { idx, (carrierName, trips) ->
            val ratedTrips = trips.filter { (it.rating ?: 0.0) > 0.0 }
            val avg = if (ratedTrips.isNotEmpty()) {
                ratedTrips.mapNotNull { it.rating }.average()
            } else {
                null
            }
            val totalVotes = trips.sumOf { it.ratingCount }
            CompanyRatingSummary(
                id = trips.firstNotNullOfOrNull { it.companyId } ?: (idx + 1).toString(),
                name = carrierName,
                logoUrl = trips.firstNotNullOfOrNull { it.carrierLogoUrl },
                coverImageUrl = trips.firstOrNull()?.galleryImages?.firstOrNull(),
                busTypes = trips.mapNotNull { it.busClassLabel }.distinct(),
                rating = avg,
                ratingCount = totalVotes,
                completedTripsCount = trips.size * 12,
            )
        }
        ApiResult.Success(summaries)
    }

    fun submitBookingReview(
        bookingId: String,
        rating: Int,
        companyRating: Int?,
        agentRating: Int?,
        recommendation: Boolean,
        comment: String?,
    ): ApiResult<TripReviewResult> = synchronized(lock) {
        if (activeUserId == null) return ApiResult.Error(ApiError.SessionExpired())
        val idx = bookings.indexOfFirst { it.id == bookingId }
        if (idx < 0) return ApiResult.Error(ApiError.NotFound("الحجز غير موجود."))
        val existing = bookings[idx]
        if (existing.status != BookingStatus.COMPLETED) {
            return ApiResult.Error(ApiError.ValidationError("يمكن تقييم الحجز بعد إكمال الرحلة فقط."))
        }
        if (existing.reviewSubmitted) {
            return ApiResult.Error(ApiError.ValidationError("تم تقييم هذا الحجز مسبقًا."))
        }
        val cleanRating = rating.coerceIn(1, 5)
        bookings[idx] = existing.copy(
            reviewSubmitted = true,
            serverMessage = "شكرًا لك! تم حفظ تقييمك (${cleanRating}/5).",
        )
        ApiResult.Success(
            TripReviewResult(
                id = "rev-${existing.id}",
                tripId = existing.tripId,
                rating = cleanRating,
                companyRating = companyRating?.coerceIn(1, 5),
                agentRating = agentRating?.coerceIn(1, 5),
                recommendation = recommendation,
                message = "شكرًا لمشاركتك تقييم الرحلة!",
            ),
        )
    }

    private fun syncTripAvailability(summary: TripSummary): TripSummary {
        val available = countAvailableSeats(summary.id)
        return summary.copy(availableSeats = available)
    }

    private fun countAvailableSeats(tripId: String): Int =
        seatMapsByTrip[tripId]?.count { it.status == SeatStatus.AVAILABLE } ?: 0

    private fun buildSeedTrips(): List<SeedTrip> {
        val today = dateOffset(0)
        val tomorrow = dateOffset(1)
        return listOf(
            SeedTrip(
                summary = TripSummary(
                    id = "27",
                    carrierName = "شركة المتصدار",
                    originCityName = "صنعاء",
                    originStationName = "فرع صنعاء - جولة عصر",
                    destinationCityName = "جدة",
                    destinationStationName = "محطة جدة الدولية",
                    departureTime = "$today 22:14",
                    arrivalTime = "$tomorrow 10:15",
                    durationText = "12س",
                    priceAmount = 50000.0,
                    currencyCode = "ر.ي",
                    availableSeats = 40,
                    busClassLabel = "سياحي",
                    defaultSegmentId = "seg-27",
                    tripNumber = "TR-000027",
                    routeType = "indirect",
                    attendanceTime = "21:44:00",
                    totalSeats = 49,
                    rating = 4.8,
                    ratingCount = 24,
                    galleryImages = emptyList(),
                ),
                originCityId = "1",
                destinationCityId = "3",
                stops = listOf(
                    TripStop("st-27-1", "صنعاء", "فرع صنعاء - جولة عصر", "22:14", 1),
                    TripStop("st-27-2", "معبر", "محطة معبر", "23:45", 2),
                    TripStop("st-27-3", "ذمار", "محطة ذمار", "00:30", 3),
                    TripStop("st-27-4", "جدة", "محطة جدة الدولية", "10:15", 4),
                ),
                segments = listOf(
                    TripSegment("seg-27", "فرع صنعاء - جولة عصر", "محطة جدة الدولية", "$today 22:14", "$tomorrow 10:15", 50000.0, "ر.ي", 40),
                ),
                amenities = listOf("تكييف مركزي", "واي فاي", "منافذ شحن USB", "شاشات ترفيه"),
                policies = listOf("الحضور قبل موعد الانطلاق بـ 30 دقيقة", "يشمل حقيبتي سفر بوزن إجمالي 30 كجم", "إبراز جواز سفر ساري المفعول عند الصعود"),
            ),
            SeedTrip(
                summary = TripSummary(
                    id = "28",
                    carrierName = "شركة العاديات السريعة",
                    originCityName = "صنعاء",
                    originStationName = "محطة الستين الشمالي",
                    destinationCityName = "عدن",
                    destinationStationName = "فرع عدن - المنصورة",
                    departureTime = "$today 07:00",
                    arrivalTime = "$today 14:30",
                    durationText = "7س 30د",
                    priceAmount = 25000.0,
                    currencyCode = "ر.ي",
                    availableSeats = 36,
                    busClassLabel = "VIP",
                    defaultSegmentId = "seg-28",
                    tripNumber = "TR-000028",
                    routeType = "direct",
                    attendanceTime = "06:30:00",
                    totalSeats = 49,
                    rating = 4.9,
                    ratingCount = 41,
                    galleryImages = emptyList(),
                ),
                originCityId = "1",
                destinationCityId = "14",
                stops = listOf(
                    TripStop("st-28-1", "صنعاء", "محطة الستين الشمالي", "07:00", 1),
                    TripStop("st-28-2", "ذمار", "فرع ذمار", "08:40", 2),
                    TripStop("st-28-3", "إب", "محطة إب", "10:20", 3),
                    TripStop("st-28-4", "عدن", "فرع عدن - المنصورة", "14:30", 4),
                ),
                segments = listOf(
                    TripSegment("seg-28", "محطة الستين الشمالي", "فرع عدن - المنصورة", "$today 07:00", "$today 14:30", 25000.0, "ر.ي", 36),
                ),
                amenities = listOf("تكييف", "مقاعد مريحة VIP", "مياه مجانية"),
                policies = listOf("الحضور قبل الرحلة بنصف ساعة", "التعديل متاح قبل الانطلاق بـ 6 ساعات"),
            ),
            SeedTrip(
                summary = TripSummary(
                    id = "29",
                    carrierName = "شركة ترحيب",
                    originCityName = "صنعاء",
                    originStationName = "فرع صنعاء الرئيسي",
                    destinationCityName = "الرياض",
                    destinationStationName = "محطة النقل الجماعي - الرياض",
                    departureTime = "$today 16:00",
                    arrivalTime = "$tomorrow 08:30",
                    durationText = "16س 30د",
                    priceAmount = 62000.0,
                    currencyCode = "ر.ي",
                    availableSeats = 34,
                    busClassLabel = "سياحي",
                    defaultSegmentId = "seg-29",
                    tripNumber = "TR-000029",
                    routeType = "indirect",
                    attendanceTime = "15:30:00",
                    totalSeats = 49,
                    rating = 4.6,
                    ratingCount = 18,
                    galleryImages = emptyList(),
                ),
                originCityId = "1",
                destinationCityId = "7",
                stops = listOf(
                    TripStop("st-29-1", "صنعاء", "فرع صنعاء الرئيسي", "16:00", 1),
                    TripStop("st-29-2", "شرورة", "منفذ الوديعة / شرورة", "01:30", 2),
                    TripStop("st-29-3", "الرياض", "محطة النقل الجماعي - الرياض", "08:30", 3),
                ),
                segments = listOf(
                    TripSegment("seg-29", "فرع صنعاء الرئيسي", "محطة النقل الجماعي - الرياض", "$today 16:00", "$tomorrow 08:30", 62000.0, "ر.ي", 34),
                ),
                amenities = listOf("تكييف", "شواحن USB", "حافلة حديثة"),
                policies = listOf("إبراز الجواز والتأشيرة قبل الصعود"),
            ),
            SeedTrip(
                summary = TripSummary(
                    id = "30",
                    carrierName = "شركة النور للنقل",
                    originCityName = "عدن",
                    originStationName = "محطة عدن الرئيسية",
                    destinationCityName = "المكلا",
                    destinationStationName = "محطة المكلا الساحلية",
                    departureTime = "$today 08:30",
                    arrivalTime = "$today 16:00",
                    durationText = "7س 30د",
                    priceAmount = 18000.0,
                    currencyCode = "ر.ي",
                    availableSeats = 38,
                    busClassLabel = "إقتصادي",
                    defaultSegmentId = "seg-30",
                    tripNumber = "TR-000030",
                    routeType = "direct",
                    attendanceTime = "08:00:00",
                    totalSeats = 49,
                    rating = 4.5,
                    ratingCount = 15,
                    galleryImages = emptyList(),
                ),
                originCityId = "14",
                destinationCityId = "15",
                stops = listOf(
                    TripStop("st-30-1", "عدن", "محطة عدن الرئيسية", "08:30", 1),
                    TripStop("st-30-2", "المكلا", "محطة المكلا الساحلية", "16:00", 2),
                ),
                segments = listOf(
                    TripSegment("seg-30", "محطة عدن الرئيسية", "محطة المكلا الساحلية", "$today 08:30", "$today 16:00", 18000.0, "ر.ي", 38),
                ),
                amenities = listOf("تكييف", "أمتعة 25 كجم"),
                policies = listOf("التواجد قبل الانطلاق بـ 30 دقيقة"),
            ),
            SeedTrip(
                summary = TripSummary(
                    id = "31",
                    carrierName = "شركة النور للنقل",
                    originCityName = "الرياض",
                    originStationName = "محطة العزيزية - الرياض",
                    destinationCityName = "جدة",
                    destinationStationName = "محطة جدة المركزية",
                    departureTime = "$today 14:00",
                    arrivalTime = "$today 23:30",
                    durationText = "9س 30د",
                    priceAmount = 185.0,
                    currencyCode = "ر.س",
                    availableSeats = 36,
                    busClassLabel = "VIP",
                    defaultSegmentId = "seg-31",
                    tripNumber = "TR-000031",
                    routeType = "direct",
                    attendanceTime = "13:30:00",
                    totalSeats = 49,
                    rating = 4.7,
                    ratingCount = 33,
                    galleryImages = emptyList(),
                ),
                originCityId = "7",
                destinationCityId = "3",
                stops = listOf(
                    TripStop("st-31-1", "الرياض", "محطة العزيزية - الرياض", "14:00", 1),
                    TripStop("st-31-2", "الطائف", "استراحة الطائف", "21:30", 2),
                    TripStop("st-31-3", "مكة", "محطة مكة", "22:30", 3),
                    TripStop("st-31-4", "جدة", "محطة جدة المركزية", "23:30", 4),
                ),
                segments = listOf(
                    TripSegment("seg-31", "محطة العزيزية - الرياض", "محطة جدة المركزية", "$today 14:00", "$today 23:30", 185.0, "ر.س", 36),
                ),
                amenities = listOf("تكييف", "واي فاي", "مقاعد جلد VIP", "منافذ شحن"),
                policies = listOf("إمكانية الإلغاء قبل الرحلة بـ 12 ساعة"),
            ),
            SeedTrip(
                summary = TripSummary(
                    id = "32",
                    carrierName = "شركة ترحيب",
                    originCityName = "جدة",
                    originStationName = "محطة جدة المركزية",
                    destinationCityName = "مكة",
                    destinationStationName = "محطة الحرمين - مكة",
                    departureTime = "$today 09:30",
                    arrivalTime = "$today 11:00",
                    durationText = "1س 30د",
                    priceAmount = 45.0,
                    currencyCode = "ر.س",
                    availableSeats = 40,
                    busClassLabel = "إقتصادي",
                    defaultSegmentId = "seg-32",
                    tripNumber = "TR-000032",
                    routeType = "direct",
                    attendanceTime = "09:00:00",
                    totalSeats = 49,
                    rating = 4.8,
                    ratingCount = 52,
                    galleryImages = emptyList(),
                ),
                originCityId = "3",
                destinationCityId = "13",
                stops = listOf(
                    TripStop("st-32-1", "جدة", "محطة جدة المركزية", "09:30", 1),
                    TripStop("st-32-2", "مكة", "محطة الحرمين - مكة", "11:00", 2),
                ),
                segments = listOf(
                    TripSegment("seg-32", "محطة جدة المركزية", "محطة الحرمين - مكة", "$today 09:30", "$today 11:00", 45.0, "ر.س", 40),
                ),
                amenities = listOf("تكييف مركزي", "انطلاق فوري"),
                policies = listOf("التواجد قبل الانطلاق بـ 20 دقيقة"),
            ),
            SeedTrip(
                summary = TripSummary(
                    id = "33",
                    carrierName = "شركة المتصدار",
                    originCityName = "صنعاء",
                    originStationName = "فرع صنعاء - جولة عصر",
                    destinationCityName = "تعز",
                    destinationStationName = "محطة تعز المركزية",
                    departureTime = "$today 08:00",
                    arrivalTime = "$today 12:30",
                    durationText = "4س 30د",
                    priceAmount = 12000.0,
                    currencyCode = "ر.ي",
                    availableSeats = 35,
                    busClassLabel = "سياحي",
                    defaultSegmentId = "seg-33",
                    tripNumber = "TR-000033",
                    routeType = "direct",
                    attendanceTime = "07:30:00",
                    totalSeats = 49,
                    rating = 4.6,
                    ratingCount = 19,
                    galleryImages = emptyList(),
                ),
                originCityId = "1",
                destinationCityId = "2",
                stops = listOf(
                    TripStop("st-33-1", "صنعاء", "فرع صنعاء - جولة عصر", "08:00", 1),
                    TripStop("st-33-2", "معبر", "محطة معبر", "09:10", 2),
                    TripStop("st-33-3", "ذمار", "محطة ذمار", "09:50", 3),
                    TripStop("st-33-4", "إب", "محطة إب", "11:15", 4),
                    TripStop("st-33-5", "تعز", "محطة تعز المركزية", "12:30", 5),
                ),
                segments = listOf(
                    TripSegment("seg-33", "فرع صنعاء - جولة عصر", "محطة تعز المركزية", "$today 08:00", "$today 12:30", 12000.0, "ر.ي", 35),
                ),
                amenities = listOf("تكييف", "منافذ شحن"),
                policies = listOf("الحضور قبل الرحلة بـ 30 دقيقة"),
            ),
            SeedTrip(
                summary = TripSummary(
                    id = "34",
                    carrierName = "شركة العاديات السريعة",
                    originCityName = "الرياض",
                    originStationName = "محطة الرياض الشرقية",
                    destinationCityName = "الدمام",
                    destinationStationName = "محطة الدمام المركزية",
                    departureTime = "$today 17:30",
                    arrivalTime = "$today 21:45",
                    durationText = "4س 15د",
                    priceAmount = 110.0,
                    currencyCode = "ر.س",
                    availableSeats = 37,
                    busClassLabel = "VIP",
                    defaultSegmentId = "seg-34",
                    tripNumber = "TR-000034",
                    routeType = "direct",
                    attendanceTime = "17:00:00",
                    totalSeats = 49,
                    rating = 4.9,
                    ratingCount = 64,
                    galleryImages = emptyList(),
                ),
                originCityId = "7",
                destinationCityId = "9",
                stops = listOf(
                    TripStop("st-34-1", "الرياض", "محطة الرياض الشرقية", "17:30", 1),
                    TripStop("st-34-2", "الدمام", "محطة الدمام المركزية", "21:45", 2),
                ),
                segments = listOf(
                    TripSegment("seg-34", "محطة الرياض الشرقية", "محطة الدمام المركزية", "$today 17:30", "$today 21:45", 110.0, "ر.س", 37),
                ),
                amenities = listOf("واي فاي", "تكييف", "وجبة خفيفة"),
                policies = listOf("الحضور قبل موعد الرحلة بـ 30 دقيقة"),
            ),
        )
    }

    private fun buildCoachSeats(
        tripId: String,
        price: Double,
        currency: String,
    ): List<BusSeat> {
        val seats = mutableListOf<BusSeat>()
        var number = 1
        val preReservedMale = setOf(3, 8, 15, 22)
        val preReservedFemale = setOf(6, 18, 25)
        val vipSeats = setOf(1, 2, 3, 4)
        val ladiesSeats = setOf(5, 6, 7)

        // 11 standard 2+2 rows (columns 1, 2, aisle=3, 4, 5)
        for (row in 1..11) {
            for (col in listOf(1, 2, 4, 5)) {
                val seatNum = number++
                val status = when {
                    seatNum in preReservedMale || seatNum in preReservedFemale -> SeatStatus.RESERVED
                    else -> SeatStatus.AVAILABLE
                }
                val gender = when (seatNum) {
                    in preReservedMale -> SeatOccupantGender.MALE
                    in preReservedFemale -> SeatOccupantGender.FEMALE
                    else -> null
                }
                val type = when (seatNum) {
                    in vipSeats -> SeatType.VIP
                    in ladiesSeats -> SeatType.LADIES
                    9 -> SeatType.ACCESSIBLE
                    else -> SeatType.STANDARD
                }
                seats.add(
                    BusSeat(
                        id = "${tripId}_s_$seatNum",
                        seatNumber = seatNum.toString(),
                        row = row,
                        column = col,
                        status = status,
                        type = type,
                        occupantGender = gender,
                        priceAmount = price,
                        currencyCode = currency,
                    ),
                )
            }
        }
        // Row 12: 5-seat back row
        for (col in 1..5) {
            val seatNum = number++
            seats.add(
                BusSeat(
                    id = "${tripId}_s_$seatNum",
                    seatNumber = seatNum.toString(),
                    row = 12,
                    column = col,
                    status = SeatStatus.AVAILABLE,
                    type = SeatType.STANDARD,
                    priceAmount = price,
                    currencyCode = currency,
                ),
            )
        }
        return seats
    }

    private fun dateOffset(days: Int): String {
        val cal = Calendar.getInstance()
        cal.add(Calendar.DAY_OF_YEAR, days)
        return SimpleDateFormat("yyyy-MM-dd", Locale.US).format(cal.time)
    }

    private fun updateDatePart(dateTime: String, newDate: String): String {
        val timePart = dateTime.substringAfter(" ", missingDelimiterValue = dateTime)
        return "$newDate $timePart".trim()
    }
}
