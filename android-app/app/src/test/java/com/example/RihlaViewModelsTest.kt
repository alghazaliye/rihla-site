package com.example

import com.example.core.network.ApiError
import com.example.core.network.ApiResult
import com.example.data.repository.LoginOutcome
import com.example.data.repository.RihlaRepository
import com.example.domain.model.AppLanguage
import com.example.domain.model.AppNotification
import com.example.domain.model.BookingRecord
import com.example.domain.model.BookingStatus
import com.example.domain.model.BusSeat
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
import com.example.domain.model.SeatType
import com.example.domain.model.ThemeMode
import com.example.domain.model.TicketRecord
import com.example.domain.model.TripDetail
import com.example.domain.model.TripSummary
import com.example.domain.model.UserProfile
import com.example.ui.viewmodel.AuthViewModel
import com.example.ui.viewmodel.BookingFlowViewModel
import com.example.ui.viewmodel.BookingsPartition
import com.example.ui.viewmodel.RihlaAppViewModel
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.test.StandardTestDispatcher
import kotlinx.coroutines.test.advanceUntilIdle
import kotlinx.coroutines.test.resetMain
import kotlinx.coroutines.test.runTest
import kotlinx.coroutines.test.setMain
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test

@OptIn(ExperimentalCoroutinesApi::class)
class RihlaViewModelsTest {

    private val testDispatcher = StandardTestDispatcher()

    @Before
    fun setup() {
        Dispatchers.setMain(testDispatcher)
    }

    @After
    fun tearDown() {
        Dispatchers.resetMain()
    }

    @Test
    fun `login success and failure update state properly`() = runTest {
        val repo = FakeRihlaRepository()
        val authVm = AuthViewModel(repo)

        var authedUser: UserProfile? = null
        authVm.onLoginIdentifierChange("traveler@rihla.test")
        authVm.onLoginPasswordChange("WrongPass123")
        repo.loginResult = ApiResult.Error(ApiError.ValidationError("بيانات الدخول غير صحيحة"))

        authVm.submitLogin(
            isArabic = true,
            onAuthenticated = { authedUser = it },
            onOtpRequired = {},
        )
        advanceUntilIdle()
        assertEquals("بيانات الدخول غير صحيحة", authVm.loginState.value.bannerError)

        val expectedUser = UserProfile(id = "u1", fullName = "سارة خالد", email = "traveler@rihla.test")
        repo.loginResult = ApiResult.Success(LoginOutcome.Authenticated(expectedUser))
        authVm.onLoginPasswordChange("CorrectPass123")
        authVm.submitLogin(
            isArabic = true,
            onAuthenticated = { authedUser = it },
            onOtpRequired = {},
        )
        advanceUntilIdle()
        assertEquals("u1", authedUser?.id)
    }

    @Test
    fun `empty search results and network disconnect show accurate states`() = runTest {
        val repo = FakeRihlaRepository()
        repo.citiesResult = ApiResult.Success(
            listOf(
                CityOption("c1", "الرياض"),
                CityOption("c2", "الدمام"),
            ),
        )
        val vm = BookingFlowViewModel(repo)
        advanceUntilIdle()

        vm.selectOriginCity(CityOption("c1", "الرياض"))
        vm.selectDestinationCity(CityOption("c2", "الدمام"))
        vm.selectTravelDate("2026-12-22")

        repo.searchResult = ApiResult.Success(emptyList())
        vm.searchTrips(isArabic = true) {}
        advanceUntilIdle()
        assertTrue(vm.uiState.value.filteredResults.isEmpty())
        assertEquals(null, vm.uiState.value.searchResultsError)

        repo.searchResult = ApiResult.Error(ApiError.NetworkUnavailable())
        vm.executeSearch()
        advanceUntilIdle()
        assertNotNull(vm.uiState.value.searchResultsError)
    }

    @Test
    fun `booking submit handles session expiration, seat conflict, and payment rejection`() = runTest {
        val repo = FakeRihlaRepository()
        val vm = BookingFlowViewModel(repo)
        advanceUntilIdle()

        val summary = TripSummary(
            id = "trip-1",
            carrierName = "رِحلة إكسبرس",
            originCityName = "الرياض",
            originStationName = "أ",
            destinationCityName = "جدة",
            destinationStationName = "ب",
            departureTime = "09:00",
            arrivalTime = "17:00",
            durationText = "8س",
            priceAmount = 150.0,
            currencyCode = "SAR",
            availableSeats = 10,
        )
        repo.tripDetailResult = ApiResult.Success(TripDetail(summary, emptyList(), emptyList(), emptyList(), emptyList()))
        val seat = BusSeat("s1", "1A", 1, 1, SeatStatus.AVAILABLE, SeatType.STANDARD)
        repo.seatMapResult = ApiResult.Success(SeatMap("trip-1", null, 1, 1, seats = listOf(seat), currencyCode = "SAR"))

        vm.loadTripDetail("trip-1")
        vm.loadSeatMap("trip-1", null)
        advanceUntilIdle()
        vm.toggleSeat(seat)
        vm.preparePassengerForms()
        vm.updatePassenger(0) {
            it.copy(
                fullNameAr = "أحمد علي",
                gender = PassengerGender.MALE,
                phone = "501234567",
                passportNumber = "A12345",
                birthDate = "1995-01-01",
                birthPlace = "جدة",
                passportIssueDate = "2023-01-01",
                passportIssuePlace = "جدة",
            )
        }

        // 1. Session Expired
        var expiredTriggered = false
        repo.createBookingResult = ApiResult.Error(ApiError.SessionExpired())
        vm.submitBooking(
            isArabic = true,
            onSessionExpired = { expiredTriggered = true },
            onSeatConflict = {},
        )
        advanceUntilIdle()
        assertTrue(expiredTriggered)

        // 2. Seat Conflict
        var conflictTriggered = false
        repo.createBookingResult = ApiResult.Error(ApiError.SeatConflict("SEAT_CONFLICT", "تم حجز المقعد"))
        vm.submitBooking(
            isArabic = true,
            onSessionExpired = {},
            onSeatConflict = { conflictTriggered = true },
        )
        advanceUntilIdle()
        assertTrue(conflictTriggered)
        assertEquals("تم حجز المقعد", vm.uiState.value.seatConflictMessage)

        // 3. Payment Rejected / Validation error
        repo.createBookingResult = ApiResult.Error(ApiError.ValidationError("تم رفض مرجع الدفع"))
        vm.submitBooking(
            isArabic = true,
            onSessionExpired = {},
            onSeatConflict = {},
        )
        advanceUntilIdle()
        assertEquals("تم رفض مرجع الدفع", vm.uiState.value.bookingSubmitError)
    }

    @Test
    fun `unsupported receipt attachment file sets error and rejects uri`() = runTest {
        val repo = FakeRihlaRepository()
        val vm = BookingFlowViewModel(repo)
        advanceUntilIdle()

        vm.setReceiptAttachment(
            uriString = "content://test/file.pdf",
            fileName = "receipt.pdf",
            mimeType = "application/pdf",
            sizeBytes = 2048L,
            isArabic = true,
        )
        assertNotNull(vm.uiState.value.receiptError)
        assertEquals(null, vm.uiState.value.receiptUriString)
    }

    @Test
    fun `clearReceiptAttachment resets attachment and submitStandalonePaymentProof validates missing receipt`() = runTest {
        val repo = FakeRihlaRepository()
        val vm = BookingFlowViewModel(repo)
        advanceUntilIdle()

        vm.setReceiptAttachment(
            uriString = "content://test/receipt.jpg",
            fileName = "receipt.jpg",
            mimeType = "image/jpeg",
            sizeBytes = 4096L,
            isArabic = true,
        )
        assertEquals("content://test/receipt.jpg", vm.uiState.value.receiptUriString)

        vm.clearReceiptAttachment()
        assertEquals(null, vm.uiState.value.receiptUriString)
        assertEquals(null, vm.uiState.value.receiptFileName)

        vm.submitStandalonePaymentProof(
            bookingId = "b-1",
            isArabic = true,
            receiptBytes = null,
            receiptMimeType = null,
            onSessionExpired = {},
        )
        advanceUntilIdle()
        assertNotNull(vm.uiState.value.bookingSubmitError)
    }

    @Test
    fun `theme mode updates persist via repository flow`() = runTest {
        val repo = FakeRihlaRepository()
        val appVm = RihlaAppViewModel(repo)
        advanceUntilIdle()
        assertEquals(ThemeMode.SYSTEM, appVm.themeMode.value)

        appVm.setThemeMode(ThemeMode.DARK)
        advanceUntilIdle()
        assertEquals(ThemeMode.DARK, appVm.themeMode.value)

        appVm.setThemeMode(ThemeMode.LIGHT)
        advanceUntilIdle()
        assertEquals(ThemeMode.LIGHT, appVm.themeMode.value)
    }

    @Test
    fun `BookingsPartition separates upcoming and past bookings accurately`() {
        val futureConfirmed = BookingRecord(
            id = "b1",
            bookingNumber = "R1",
            status = BookingStatus.CONFIRMED,
            statusLabel = "مؤكد",
            routeSummary = "أ ← ب",
            travelDate = "2026-12-20",
            departureTime = "08:00",
            carrierName = "ناقل",
            totalAmount = 100.0,
            currencyCode = "SAR",
            seatNumbers = listOf("1A"),
            passengerNames = listOf("مسافر"),
            ticketId = "t1",
        )
        val todayPending = futureConfirmed.copy(id = "b2", bookingNumber = "R2", status = BookingStatus.PENDING, travelDate = "2026-12-08", ticketId = null)
        val pastConfirmed = futureConfirmed.copy(id = "b3", bookingNumber = "R3", travelDate = "2026-12-01")
        val futureCancelled = futureConfirmed.copy(id = "b4", bookingNumber = "R4", status = BookingStatus.CANCELLED, travelDate = "2026-12-25")

        val partitioned = BookingsPartition.partition(
            bookings = listOf(futureConfirmed, todayPending, pastConfirmed, futureCancelled),
            todayIso = "2026-12-08",
        )

        assertEquals(listOf("b1", "b2"), partitioned.upcoming.map { it.id })
        assertEquals(listOf("b3", "b4"), partitioned.past.map { it.id })
    }

    private class FakeRihlaRepository : RihlaRepository {
        private val lang = MutableStateFlow(AppLanguage.ARABIC)
        override val languageFlow: Flow<AppLanguage> = lang
        private val theme = MutableStateFlow(ThemeMode.SYSTEM)
        override val themeModeFlow: Flow<ThemeMode> = theme

        var loginResult: ApiResult<LoginOutcome> = ApiResult.Error(ApiError.Unknown())
        var citiesResult: ApiResult<List<CityOption>> = ApiResult.Success(emptyList())
        var searchResult: ApiResult<List<TripSummary>> = ApiResult.Success(emptyList())
        var tripDetailResult: ApiResult<TripDetail> = ApiResult.Error(ApiError.NotFound())
        var seatMapResult: ApiResult<SeatMap> = ApiResult.Error(ApiError.NotFound())
        var createBookingResult: ApiResult<BookingRecord> = ApiResult.Success(
            BookingRecord("b1", "RHL-1", BookingStatus.PENDING, "قيد الانتظار", "", "", "", "", 0.0, "SAR", emptyList(), emptyList()),
        )

        override suspend fun setLanguage(language: AppLanguage) { lang.value = language }
        override suspend fun setThemeMode(mode: ThemeMode) { theme.value = mode }
        override suspend fun checkHealth(): ApiResult<Boolean> = ApiResult.Success(true)
        override suspend fun getCurrentUser(): ApiResult<UserProfile> = ApiResult.Error(ApiError.SessionExpired())
        override suspend fun login(identifier: String, password: String): ApiResult<LoginOutcome> = loginResult
        override suspend fun register(fullName: String, phoneCountryCode: String, phone: String, countryId: String, cityId: String, email: String, password: String): ApiResult<LoginOutcome> = loginResult
        override suspend fun getOtpChannels(): ApiResult<List<OtpChannel>> = ApiResult.Success(emptyList())
        override suspend fun requestOtp(identifier: String, purpose: OtpPurpose, channel: String?): ApiResult<OtpChallenge> = ApiResult.Error(ApiError.Unknown())
        override suspend fun resendOtp(challengeId: String, channel: String): ApiResult<OtpChallenge> = ApiResult.Error(ApiError.Unknown())
        override suspend fun verifyOtp(challengeId: String, code: String, purpose: OtpPurpose): ApiResult<UserProfile?> = ApiResult.Error(ApiError.Unknown())
        override suspend fun requestPasswordRecovery(identifier: String): ApiResult<OtpChallenge> = ApiResult.Error(ApiError.Unknown())
        override suspend fun resetPassword(challengeId: String, newPassword: String): ApiResult<Unit> = ApiResult.Success(Unit)
        override suspend fun updateProfile(fullName: String, email: String, phoneCountryCode: String, phone: String, newPassword: String?): ApiResult<UserProfile> = ApiResult.Error(ApiError.Unknown())
        override suspend fun uploadProfileImage(bytes: ByteArray, fileName: String, mimeType: String): ApiResult<UserProfile> = ApiResult.Error(ApiError.Unknown())
        override suspend fun logout() {}
        override suspend fun getCountries(): ApiResult<List<CountryOption>> = ApiResult.Success(emptyList())
        override suspend fun getCities(countryId: String?): ApiResult<List<CityOption>> = citiesResult
        override suspend fun getUpcomingTrips(limit: Int): ApiResult<List<TripSummary>> = ApiResult.Success(emptyList())
        override suspend fun searchTrips(originCityId: String, destinationCityId: String, date: String, passengers: Int): ApiResult<List<TripSummary>> = searchResult
        override suspend fun getTripDetail(tripId: String): ApiResult<TripDetail> = tripDetailResult
        override suspend fun getSeatMap(tripId: String, segmentId: String?): ApiResult<SeatMap> = seatMapResult
        override suspend fun getPaymentChannels(): ApiResult<List<PaymentChannelOption>> = ApiResult.Success(emptyList())
        override suspend fun createBooking(tripId: String, segmentId: String?, seatIds: List<String>, passengers: List<PassengerForm>, paymentChannelCode: String?, bankAccountId: String?, transferReference: String?): ApiResult<BookingRecord> = createBookingResult
        override suspend fun getBookings(): ApiResult<List<BookingRecord>> = ApiResult.Success(emptyList())
        override suspend fun getBookingDetail(bookingId: String): ApiResult<BookingRecord> = ApiResult.Error(ApiError.NotFound())
        override suspend fun cancelBooking(bookingId: String, reason: String?): ApiResult<BookingRecord> = ApiResult.Error(ApiError.Unknown())
        override suspend fun submitPaymentProof(
            bookingId: String,
            paymentChannelCode: String?,
            bankAccountId: String?,
            transferReference: String?,
            receiptBytes: ByteArray?,
            receiptFileName: String?,
            receiptMimeType: String?,
        ): ApiResult<BookingRecord> = ApiResult.Error(ApiError.ValidationError("مطلوب صورة الإيصال"))
        override suspend fun getTickets(): ApiResult<List<TicketRecord>> = ApiResult.Success(emptyList())
        override suspend fun getTicketDetail(ticketId: String): ApiResult<TicketRecord> = ApiResult.Error(ApiError.NotFound())
        override suspend fun getNotifications(): ApiResult<List<AppNotification>> = ApiResult.Success(emptyList())
        override suspend fun markNotificationRead(notificationId: String): ApiResult<Unit> = ApiResult.Success(Unit)
    }
}
