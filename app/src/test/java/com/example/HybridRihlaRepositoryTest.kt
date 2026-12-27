package com.example

import com.example.core.network.ApiError
import com.example.core.network.ApiResult
import com.example.data.local.LocalRihlaDataSource
import com.example.data.repository.HybridRihlaRepository
import com.example.data.repository.LoginOutcome
import com.example.data.repository.RihlaRepository
import com.example.domain.model.AppLanguage
import com.example.domain.model.AppNotification
import com.example.domain.model.BookingRecord
import com.example.domain.model.BookingStatus
import com.example.domain.model.CityOption
import com.example.domain.model.CountryOption
import com.example.domain.model.OtpChallenge
import com.example.domain.model.OtpChannel
import com.example.domain.model.OtpPurpose
import com.example.domain.model.PassengerForm
import com.example.domain.model.PassengerGender
import com.example.domain.model.PaymentChannelOption
import com.example.domain.model.SeatMap
import com.example.domain.model.SeatStatus
import com.example.domain.model.ThemeMode
import com.example.domain.model.TicketRecord
import com.example.domain.model.TripDetail
import com.example.domain.model.TripSummary
import com.example.domain.model.UserProfile
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.test.runTest
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test

class HybridRihlaRepositoryTest {

    @Test
    fun `falls back to local catalog and supports full booking lifecycle when remote is unreachable`() = runTest {
        val repo = HybridRihlaRepository(
            remote = UnreachableRemoteRepository(),
            local = LocalRihlaDataSource(),
            probeTimeoutMs = 200L,
            isConfiguredProvider = { false },
        )

        val health = repo.checkHealth()
        assertTrue(health is ApiResult.Success && health.data)
        assertTrue(repo.isLocalDemoMode.value)

        val citiesRes = repo.getCities()
        assertTrue(citiesRes is ApiResult.Success)
        val cities = (citiesRes as ApiResult.Success).data
        assertTrue(cities.any { it.id == "1" && it.name == "صنعاء" })
        assertTrue(cities.any { it.id == "3" && it.name == "جدة" })

        val searchRes = repo.searchTrips("1", "3", "2026-12-20", 1)
        assertTrue(searchRes is ApiResult.Success)
        val trips = (searchRes as ApiResult.Success).data
        assertTrue(trips.isNotEmpty())
        val firstTrip = trips.first()

        val seatMapBefore = (repo.getSeatMap(firstTrip.id, firstTrip.defaultSegmentId) as ApiResult.Success).data
        val availableSeat = seatMapBefore.seats.first { it.status == SeatStatus.AVAILABLE }

        val loginRes = repo.login("traveler@rihla.app", "12345678")
        assertTrue(loginRes is ApiResult.Success)
        val outcome = (loginRes as ApiResult.Success).data as LoginOutcome.Authenticated
        assertNotNull(outcome.user)

        val passenger = PassengerForm(
            seatId = availableSeat.id,
            seatNumber = availableSeat.seatNumber,
            fullNameAr = "عمر الغزالي",
            gender = PassengerGender.MALE,
            phoneCountryCode = "+967",
            phone = "771234567",
            passportNumber = "P1234567",
            birthDate = "1995-03-10",
            birthPlace = "صنعاء",
            passportIssueDate = "2023-01-10",
            passportIssuePlace = "صنعاء",
        )

        val bookingRes = repo.createBooking(
            tripId = firstTrip.id,
            segmentId = firstTrip.defaultSegmentId,
            seatIds = listOf(availableSeat.seatNumber),
            passengers = listOf(passenger),
            paymentChannelCode = "company",
            bankAccountId = null,
            transferReference = null,
        )
        assertTrue(bookingRes is ApiResult.Success)
        val created = (bookingRes as ApiResult.Success).data
        assertEquals(BookingStatus.CONFIRMED, created.status)
        assertNotNull(created.ticketId)

        val ticketRes = repo.getTicketDetail(created.ticketId!!)
        assertTrue(ticketRes is ApiResult.Success)
        val ticket = (ticketRes as ApiResult.Success).data
        assertFalse(ticket.qrPayload.isNullOrBlank())

        val seatMapAfterBooking = (repo.getSeatMap(firstTrip.id, firstTrip.defaultSegmentId) as ApiResult.Success).data
        assertEquals(
            SeatStatus.RESERVED,
            seatMapAfterBooking.seats.first { it.id == availableSeat.id }.status,
        )

        val cancelRes = repo.cancelBooking(created.id, "تغيير الموعد")
        assertTrue(cancelRes is ApiResult.Success)
        assertEquals(BookingStatus.CANCELLED, (cancelRes as ApiResult.Success).data.status)

        val seatMapAfterCancel = (repo.getSeatMap(firstTrip.id, firstTrip.defaultSegmentId) as ApiResult.Success).data
        assertEquals(
            SeatStatus.AVAILABLE,
            seatMapAfterCancel.seats.first { it.id == availableSeat.id }.status,
        )
    }

    @Test
    fun `stays in remote mode when remote health check succeeds`() = runTest {
        val remote = ReachableRemoteRepository()
        val repo = HybridRihlaRepository(
            remote = remote,
            local = LocalRihlaDataSource(),
            probeTimeoutMs = 500L,
            isConfiguredProvider = { true },
        )

        val health = repo.checkHealth()
        assertTrue(health is ApiResult.Success && health.data)
        assertFalse(repo.isLocalDemoMode.value)

        val cities = (repo.getCities() as ApiResult.Success).data
        assertEquals(listOf(CityOption("99", "المدينة البعيدة")), cities)
    }

    @Test
    fun `configured backend never falls back to dummy local trips or cities when remote fails`() = runTest {
        val repo = HybridRihlaRepository(
            remote = UnreachableRemoteRepository(),
            local = LocalRihlaDataSource(),
            probeTimeoutMs = 200L,
            isConfiguredProvider = { true },
        )

        val health = repo.checkHealth()
        assertTrue(health is ApiResult.Error)
        assertFalse(repo.isLocalDemoMode.value)

        val citiesRes = repo.getCities()
        assertTrue(citiesRes is ApiResult.Error)
        assertFalse(repo.isLocalDemoMode.value)

        val upcomingRes = repo.getUpcomingTrips(10)
        assertTrue(upcomingRes is ApiResult.Error)
        assertFalse(repo.isLocalDemoMode.value)

        val searchRes = repo.searchTrips("1", "3", "2026-12-20", 1)
        assertTrue(searchRes is ApiResult.Error)
        assertFalse(repo.isLocalDemoMode.value)
    }

    @Test
    fun `52-seat and 32-seat trips preserve exact capacities, seat 15 consistency, and prevent double booking`() = runTest {
        val repo = HybridRihlaRepository(
            remote = UnreachableRemoteRepository(),
            local = LocalRihlaDataSource(),
            probeTimeoutMs = 200L,
            isConfiguredProvider = { false },
        )
        repo.checkHealth()
        repo.login("traveler@rihla.app", "12345678")

        // 1. 52-seat coach (Trip 27)
        val map52 = (repo.getSeatMap("27", "seg-27") as ApiResult.Success).data
        assertEquals(52, map52.seats.size)
        assertEquals(13, map52.rows)
        val seat15 = map52.seats.first { it.displayNumber == "15" }
        assertEquals("15", seat15.seatNumber)
        assertEquals(SeatStatus.AVAILABLE, seat15.status)

        val passenger = PassengerForm(
            seatId = seat15.id,
            seatNumber = seat15.displayNumber,
            fullNameAr = "عمر الغزالي",
            gender = PassengerGender.MALE,
            phoneCountryCode = "+967",
            phone = "771234567",
            passportNumber = "P1234567",
            birthDate = "1995-03-10",
            birthPlace = "صنعاء",
            passportIssueDate = "2023-01-10",
            passportIssuePlace = "صنعاء",
        )
        val booked52 = (repo.createBooking(
            tripId = "27",
            segmentId = "seg-27",
            seatIds = listOf(seat15.seatNumber),
            passengers = listOf(passenger),
            paymentChannelCode = "company",
            bankAccountId = null,
            transferReference = null,
        ) as ApiResult.Success).data
        assertEquals(listOf("15"), booked52.seatNumbers)

        val ticket52 = (repo.getTicketDetail(booked52.ticketId!!) as ApiResult.Success).data
        assertEquals("15", ticket52.seatNumber)

        // Attempt double-booking the same seat 15 must return SeatConflict
        val duplicateAttempt = repo.createBooking(
            tripId = "27",
            segmentId = "seg-27",
            seatIds = listOf(seat15.seatNumber),
            passengers = listOf(passenger),
            paymentChannelCode = "company",
            bankAccountId = null,
            transferReference = null,
        )
        assertTrue(duplicateAttempt is ApiResult.Error && duplicateAttempt.error is ApiError.SeatConflict)

        // 2. 32-seat 2+2 serpentine bus (Trip 30)
        val map32TwoPlusTwo = (repo.getSeatMap("30", "seg-30") as ApiResult.Success).data
        assertEquals(32, map32TwoPlusTwo.seats.size)
        assertEquals(8, map32TwoPlusTwo.rows)
        val seat32 = map32TwoPlusTwo.seats.first { it.displayNumber == "32" }
        assertEquals(SeatStatus.AVAILABLE, seat32.status)

        // 3. 32-seat 2+1 serpentine VIP bus (Trip 33)
        val map32TwoPlusOne = (repo.getSeatMap("33", "seg-33") as ApiResult.Success).data
        assertEquals(32, map32TwoPlusOne.seats.size)
        assertEquals(11, map32TwoPlusOne.rows)
        assertEquals(3, map32TwoPlusOne.columns)
        val seat20 = map32TwoPlusOne.seats.first { it.displayNumber == "20" }
        val booked32 = (repo.createBooking(
            tripId = "33",
            segmentId = "seg-33",
            seatIds = listOf(seat20.seatNumber),
            passengers = listOf(passenger.copy(seatId = seat20.id, seatNumber = seat20.displayNumber)),
            paymentChannelCode = "company",
            bankAccountId = null,
            transferReference = null,
        ) as ApiResult.Success).data
        assertEquals(listOf("20"), booked32.seatNumbers)
        val ticket32 = (repo.getTicketDetail(booked32.ticketId!!) as ApiResult.Success).data
        assertEquals("20", ticket32.seatNumber)

        // Verify 32-seat trip summaries never advertise more availableSeats than totalSeats (32)
        val trips32 = (repo.getUpcomingTrips(20) as ApiResult.Success).data.filter { it.totalSeats == 32 }
        assertTrue(trips32.isNotEmpty())
        assertTrue(trips32.all { it.availableSeats in 0..32 })

        // Verify cancelling a booking frees seat 15 back to AVAILABLE on trip 27
        val cancelled = repo.cancelBooking(booked52.id, "تغيير خطة السفر")
        assertTrue(cancelled is ApiResult.Success)
        val refreshedMap52 = (repo.getSeatMap("27", "seg-27") as ApiResult.Success).data
        val freedSeat15 = refreshedMap52.seats.first { it.displayNumber == "15" }
        assertEquals(SeatStatus.AVAILABLE, freedSeat15.status)
    }

    private open class BaseFakeRepo : RihlaRepository {
        private val lang = MutableStateFlow(AppLanguage.ARABIC)
        override val languageFlow: Flow<AppLanguage> = lang
        private val theme = MutableStateFlow(ThemeMode.SYSTEM)
        override val themeModeFlow: Flow<ThemeMode> = theme
        override suspend fun setLanguage(language: AppLanguage) { lang.value = language }
        override suspend fun setThemeMode(mode: ThemeMode) { theme.value = mode }
        override suspend fun checkHealth(): ApiResult<Boolean> = ApiResult.Error(ApiError.NetworkUnavailable())
        override suspend fun getCurrentUser(): ApiResult<UserProfile> = ApiResult.Error(ApiError.NetworkUnavailable())
        override suspend fun login(identifier: String, password: String): ApiResult<LoginOutcome> = ApiResult.Error(ApiError.NetworkUnavailable())
        override suspend fun register(fullName: String, phoneCountryCode: String, phone: String, countryId: String, cityId: String, email: String, password: String): ApiResult<LoginOutcome> = ApiResult.Error(ApiError.NetworkUnavailable())
        override suspend fun getOtpChannels(): ApiResult<List<OtpChannel>> = ApiResult.Error(ApiError.NetworkUnavailable())
        override suspend fun requestOtp(identifier: String, purpose: OtpPurpose, channel: String?): ApiResult<OtpChallenge> = ApiResult.Error(ApiError.NetworkUnavailable())
        override suspend fun resendOtp(challengeId: String, channel: String): ApiResult<OtpChallenge> = ApiResult.Error(ApiError.NetworkUnavailable())
        override suspend fun verifyOtp(challengeId: String, code: String, purpose: OtpPurpose): ApiResult<UserProfile?> = ApiResult.Error(ApiError.NetworkUnavailable())
        override suspend fun requestPasswordRecovery(identifier: String): ApiResult<OtpChallenge> = ApiResult.Error(ApiError.NetworkUnavailable())
        override suspend fun resetPassword(challengeId: String, newPassword: String): ApiResult<Unit> = ApiResult.Error(ApiError.NetworkUnavailable())
        override suspend fun updateProfile(fullName: String, email: String, phoneCountryCode: String, phone: String, newPassword: String?): ApiResult<UserProfile> = ApiResult.Error(ApiError.NetworkUnavailable())
        override suspend fun uploadProfileImage(bytes: ByteArray, fileName: String, mimeType: String): ApiResult<UserProfile> = ApiResult.Error(ApiError.NetworkUnavailable())
        override suspend fun logout() {}
        override suspend fun getCountries(): ApiResult<List<CountryOption>> = ApiResult.Error(ApiError.NetworkUnavailable())
        override suspend fun getCities(countryId: String?): ApiResult<List<CityOption>> = ApiResult.Error(ApiError.NetworkUnavailable())
        override suspend fun getUpcomingTrips(limit: Int): ApiResult<List<TripSummary>> = ApiResult.Error(ApiError.NetworkUnavailable())
        override suspend fun searchTrips(originCityId: String, destinationCityId: String, date: String, passengers: Int): ApiResult<List<TripSummary>> = ApiResult.Error(ApiError.NetworkUnavailable())
        override suspend fun getTripDetail(tripId: String): ApiResult<TripDetail> = ApiResult.Error(ApiError.NetworkUnavailable())
        override suspend fun getSeatMap(tripId: String, segmentId: String?): ApiResult<SeatMap> = ApiResult.Error(ApiError.NetworkUnavailable())
        override suspend fun getPaymentChannels(): ApiResult<List<PaymentChannelOption>> = ApiResult.Error(ApiError.NetworkUnavailable())
        override suspend fun createBooking(tripId: String, segmentId: String?, seatIds: List<String>, passengers: List<PassengerForm>, paymentChannelCode: String?, bankAccountId: String?, transferReference: String?): ApiResult<BookingRecord> = ApiResult.Error(ApiError.NetworkUnavailable())
        override suspend fun getBookings(): ApiResult<List<BookingRecord>> = ApiResult.Error(ApiError.NetworkUnavailable())
        override suspend fun getBookingDetail(bookingId: String): ApiResult<BookingRecord> = ApiResult.Error(ApiError.NetworkUnavailable())
        override suspend fun cancelBooking(bookingId: String, reason: String?): ApiResult<BookingRecord> = ApiResult.Error(ApiError.NetworkUnavailable())
        override suspend fun submitPaymentProof(bookingId: String, paymentChannelCode: String?, bankAccountId: String?, transferReference: String?, receiptBytes: ByteArray?, receiptFileName: String?, receiptMimeType: String?): ApiResult<BookingRecord> = ApiResult.Error(ApiError.NetworkUnavailable())
        override suspend fun getTickets(): ApiResult<List<TicketRecord>> = ApiResult.Error(ApiError.NetworkUnavailable())
        override suspend fun getTicketDetail(ticketId: String): ApiResult<TicketRecord> = ApiResult.Error(ApiError.NetworkUnavailable())
        override suspend fun getNotifications(): ApiResult<List<AppNotification>> = ApiResult.Error(ApiError.NetworkUnavailable())
        override suspend fun markNotificationRead(notificationId: String): ApiResult<Unit> = ApiResult.Error(ApiError.NetworkUnavailable())
    }

    private class UnreachableRemoteRepository : BaseFakeRepo()

    private class ReachableRemoteRepository : BaseFakeRepo() {
        override suspend fun checkHealth(): ApiResult<Boolean> = ApiResult.Success(true)
        override suspend fun getCities(countryId: String?): ApiResult<List<CityOption>> =
            ApiResult.Success(listOf(CityOption("99", "المدينة البعيدة")))
    }
}
