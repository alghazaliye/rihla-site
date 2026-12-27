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
import com.example.domain.model.RegistrationSettings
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
import com.example.ui.viewmodel.BookingsTicketsViewModel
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
        assertEquals(ThemeMode.DARK, appVm.themeMode.value)

        appVm.setThemeMode(ThemeMode.LIGHT)
        advanceUntilIdle()
        assertEquals(ThemeMode.LIGHT, appVm.themeMode.value)

        appVm.setThemeMode(ThemeMode.SYSTEM)
        advanceUntilIdle()
        assertEquals(ThemeMode.SYSTEM, appVm.themeMode.value)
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

    @Test
    fun `register validates matching confirmPassword and submits without country or city selection`() = runTest {
        val repo = FakeRihlaRepository()
        val authVm = AuthViewModel(repo)

        authVm.updateRegisterDraft {
            it.copy(
                fullName = "محمد سالم",
                phone = "771234567",
                email = "mohammed@rihla.test",
                password = "Password123",
                confirmPassword = "Different123",
            )
        }

        var authedUser: UserProfile? = null
        authVm.submitRegister(
            isArabic = true,
            onAuthenticated = { authedUser = it },
            onOtpRequired = {},
        )
        advanceUntilIdle()
        assertNotNull(authVm.registerState.value.fieldErrors["confirm_password"])
        assertEquals(null, authedUser)

        val expectedUser = UserProfile(id = "u2", fullName = "محمد سالم", email = "mohammed@rihla.test")
        repo.loginResult = ApiResult.Success(LoginOutcome.Authenticated(expectedUser))
        authVm.updateRegisterDraft { it.copy(confirmPassword = "Password123") }
        authVm.submitRegister(
            isArabic = true,
            onAuthenticated = { authedUser = it },
            onOtpRequired = {},
        )
        advanceUntilIdle()
        assertTrue(authVm.registerState.value.fieldErrors.isEmpty())
        assertEquals("u2", authedUser?.id)
    }

    @Test
    fun `openTripForSeatSelection resolves segment and loads seat map directly`() = runTest {
        val repo = FakeRihlaRepository()
        val vm = BookingFlowViewModel(repo)
        advanceUntilIdle()

        val summaryWithSegment = TripSummary(
            id = "trip-10",
            carrierName = "شركة المتصدار",
            originCityName = "صنعاء",
            originStationName = "محطة صنعاء",
            destinationCityName = "جدة",
            destinationStationName = "محطة جدة",
            departureTime = "22:14",
            arrivalTime = "10:00",
            durationText = "11س",
            priceAmount = 50000.0,
            currencyCode = "ر.ي",
            availableSeats = 40,
            defaultSegmentId = "seg-10",
        )
        val seat1 = BusSeat("s1", "1", 1, 1, SeatStatus.AVAILABLE, SeatType.STANDARD)
        repo.tripDetailResult = ApiResult.Success(TripDetail(summaryWithSegment, emptyList(), emptyList(), emptyList(), emptyList()))
        repo.seatMapResult = ApiResult.Success(SeatMap("trip-10", "seg-10", 1, 4, seats = listOf(seat1), currencyCode = "ر.ي"))

        vm.openTripForSeatSelection(summaryWithSegment)
        advanceUntilIdle()
        assertEquals("seg-10", vm.uiState.value.selectedSegment?.id)
        assertEquals(1, vm.uiState.value.seatMap?.seats?.size)

        vm.toggleSeat(seat1)
        assertEquals(1, vm.uiState.value.selectedSeats.size)
        assertEquals(1, vm.uiState.value.passengers.size)

        val summaryWithoutSegment = summaryWithSegment.copy(id = "trip-11", defaultSegmentId = null)
        repo.tripDetailResult = ApiResult.Success(
            TripDetail(summaryWithSegment.copy(id = "trip-11", defaultSegmentId = "seg-11"), emptyList(), emptyList(), emptyList(), emptyList()),
        )
        repo.seatMapResult = ApiResult.Success(SeatMap("trip-11", "seg-11", 1, 4, seats = listOf(seat1), currencyCode = "ر.ي"))

        vm.openTripForSeatSelection(summaryWithoutSegment)
        advanceUntilIdle()
        assertEquals("seg-11", vm.uiState.value.seatMap?.segmentId)
        assertEquals(0, vm.uiState.value.selectedSeats.size)
    }

    @Test
    fun `notifications load, optimistic mark read, mark all read, and clearSessionData work cleanly`() = runTest {
        val repo = FakeRihlaRepository()
        repo.notificationsResult = ApiResult.Success(
            listOf(
                AppNotification(
                    id = "n1",
                    title = "تأكيد الحجز",
                    body = "تم تأكيد حجزك",
                    createdAt = "2026-12-13 10:00:00",
                    isRead = false,
                    type = "booking_confirmed",
                    referenceType = "booking",
                    referenceId = "55",
                ),
                AppNotification(
                    id = "n2",
                    title = "تذكير بالرحلة",
                    body = "تنطلق الرحلة غدًا",
                    createdAt = "2026-12-13 11:00:00",
                    isRead = false,
                    type = "trip_reminder",
                ),
            ),
        )
        val vm = BookingsTicketsViewModel(repo)
        vm.loadNotifications {}
        advanceUntilIdle()
        assertEquals(2, vm.notificationsState.value.items.size)
        assertEquals(2, vm.notificationsState.value.items.count { !it.isRead })

        vm.markNotificationRead("n1")
        advanceUntilIdle()
        assertTrue(vm.notificationsState.value.items.first { it.id == "n1" }.isRead)
        assertEquals(1, vm.notificationsState.value.items.count { !it.isRead })

        vm.markAllNotificationsRead()
        advanceUntilIdle()
        assertEquals(0, vm.notificationsState.value.items.count { !it.isRead })
        assertEquals(listOf("n1", "n2"), repo.markedNotificationIds)

        vm.clearSessionData()
        assertTrue(vm.notificationsState.value.items.isEmpty())
    }

    @Test
    fun `booking timeout sets bookingTimeoutUnconfirmed and verifyBookingAfterTimeout recovers existing booking`() = runTest {
        val repo = FakeRihlaRepository()
        val vm = BookingFlowViewModel(repo)
        advanceUntilIdle()

        val summary = TripSummary(
            id = "trip-55",
            carrierName = "رِحلة",
            originCityName = "صنعاء",
            originStationName = "أ",
            destinationCityName = "عدن",
            destinationStationName = "ب",
            departureTime = "08:00",
            arrivalTime = "16:00",
            durationText = "8س",
            priceAmount = 20000.0,
            currencyCode = "YER",
            availableSeats = 10,
        )
        repo.tripDetailResult = ApiResult.Success(TripDetail(summary, emptyList(), emptyList(), emptyList(), emptyList()))
        val seat = BusSeat("s1", "12", 1, 1, SeatStatus.AVAILABLE, SeatType.STANDARD)
        repo.seatMapResult = ApiResult.Success(SeatMap("trip-55", null, 1, 1, seats = listOf(seat), currencyCode = "YER"))
        vm.loadTripDetail("trip-55")
        vm.loadSeatMap("trip-55", null)
        advanceUntilIdle()
        vm.toggleSeat(seat)
        vm.preparePassengerForms()
        vm.updatePassenger(0) {
            it.copy(
                fullNameAr = "أحمد علي",
                gender = PassengerGender.MALE,
                phone = "771234567",
                passportNumber = "P12345",
                birthDate = "1995-01-01",
                birthPlace = "صنعاء",
                passportIssueDate = "2022-01-01",
                passportIssuePlace = "صنعاء",
            )
        }

        repo.createBookingResult = ApiResult.Error(ApiError.Timeout())
        vm.submitBooking(isArabic = true, onSessionExpired = {}, onSeatConflict = {})
        advanceUntilIdle()
        assertTrue(vm.uiState.value.bookingTimeoutUnconfirmed)
        assertEquals(null, vm.uiState.value.createdBooking)

        val serverCreated = BookingRecord(
            id = "b-55",
            bookingNumber = "RHL-55",
            status = BookingStatus.PENDING,
            statusLabel = "بانتظار الدفع",
            routeSummary = "صنعاء ← عدن",
            travelDate = "2026-12-20",
            departureTime = "08:00",
            carrierName = "رِحلة",
            totalAmount = 20000.0,
            currencyCode = "YER",
            seatNumbers = listOf("12"),
            passengerNames = listOf("أحمد علي"),
            tripId = "trip-55",
        )
        repo.bookingsListResult = ApiResult.Success(listOf(serverCreated))
        vm.verifyBookingAfterTimeout(isArabic = true, onSessionExpired = {})
        advanceUntilIdle()
        assertEquals(false, vm.uiState.value.bookingTimeoutUnconfirmed)
        assertEquals("b-55", vm.uiState.value.createdBooking?.id)
    }

    @Test
    fun `authViewModel rejects profile photo larger than 2MB and supports submitRegisterWithOtp`() = runTest {
        val repo = FakeRihlaRepository()
        val authVm = AuthViewModel(repo)
        val oversized = ByteArray(2 * 1024 * 1024 + 10)
        authVm.uploadProfilePhoto(oversized, "big.jpg", "image/jpeg", isArabic = true) {}
        advanceUntilIdle()
        assertNotNull(authVm.editProfileState.value.bannerError)

        authVm.updateRegisterDraft {
            it.copy(
                fullName = "منى أحمد",
                phone = "771122334",
                email = "mona@rihla.test",
                password = "Password123",
                confirmPassword = "Password123",
            )
        }
        var challengeGot: OtpChallenge? = null
        authVm.submitRegisterWithOtp(isArabic = true, channel = "whatsapp") {
            challengeGot = it
        }
        advanceUntilIdle()
        assertEquals("ch-reg-1", challengeGot?.challengeId)
    }

    @Test
    fun `cancelBooking rejects short non-empty reason and AccountSupportViewModel loads support pages`() = runTest {
        val repo = FakeRihlaRepository()
        val bookingsVm = BookingsTicketsViewModel(repo)
        bookingsVm.cancelBooking("b-1", "no", onSessionExpired = {})
        assertNotNull(bookingsVm.bookingsState.value.cancelBookingError)

        val supportVm = com.example.ui.viewmodel.AccountSupportViewModel(repo)
        supportVm.loadSupportOverview()
        advanceUntilIdle()
        assertEquals(1, supportVm.supportState.value.cmsPages.size)
        supportVm.sendContactMessage("أحمد", "ahmed@rihla.test", null, "استفسار", "رسالة دعم فني", isArabic = true)
        advanceUntilIdle()
        assertNotNull(supportVm.supportState.value.contactSuccessMessage)
    }

    @Test
    fun `seat 15 display number stays consistent across selection, passenger form, booking record, and ticket even with offset server codes`() = runTest {
        val repo = FakeRihlaRepository()
        val vm = BookingFlowViewModel(repo)
        advanceUntilIdle()

        val summary = TripSummary(
            id = "trip-52",
            carrierName = "رِحلة VIP",
            originCityName = "صنعاء",
            originStationName = "أ",
            destinationCityName = "جدة",
            destinationStationName = "ب",
            departureTime = "20:00",
            arrivalTime = "08:00",
            durationText = "12س",
            priceAmount = 50000.0,
            currencyCode = "ر.ي",
            availableSeats = 52,
            totalSeats = 52,
        )
        val seat15 = BusSeat(
            id = "115",
            seatNumber = "115",
            row = 4,
            column = 4,
            status = SeatStatus.AVAILABLE,
            type = SeatType.STANDARD,
            displayNumber = "15",
        )
        repo.tripDetailResult = ApiResult.Success(TripDetail(summary, emptyList(), emptyList(), emptyList(), emptyList()))
        repo.seatMapResult = ApiResult.Success(
            SeatMap(
                tripId = "trip-52",
                segmentId = "seg-52",
                rows = 13,
                columns = 5,
                seats = listOf(seat15),
                currencyCode = "ر.ي",
            ),
        )
        repo.createBookingResult = ApiResult.Success(
            BookingRecord(
                id = "b-15",
                bookingNumber = "RHL-15",
                status = BookingStatus.CONFIRMED,
                statusLabel = "مؤكد",
                routeSummary = "صنعاء ← جدة",
                travelDate = "2026-12-20",
                departureTime = "20:00",
                carrierName = "رِحلة VIP",
                totalAmount = 50000.0,
                currencyCode = "ر.ي",
                seatNumbers = listOf("115"),
                passengerNames = listOf("خالد محمد"),
                ticketId = "tk-15",
                tickets = listOf(
                    TicketRecord(
                        id = "tk-15",
                        ticketNumber = "TKT-15",
                        bookingId = "b-15",
                        qrPayload = "QR-15",
                        qrImageUrl = null,
                        passengerName = "خالد محمد",
                        seatNumber = "115",
                        routeSummary = "صنعاء ← جدة",
                        departureTime = "20:00",
                        issuedAt = "2026-12-14 12:00",
                    ),
                ),
                tripId = "trip-52",
            ),
        )

        vm.openTripForSeatSelection(summary)
        advanceUntilIdle()
        vm.toggleSeat(seat15)
        vm.preparePassengerForms()
        assertEquals("15", vm.uiState.value.passengers.first().seatNumber)

        vm.updatePassenger(0) {
            it.copy(
                fullNameAr = "خالد محمد",
                gender = PassengerGender.MALE,
                phone = "771234567",
                passportNumber = "P987654",
                birthDate = "1994-05-12",
                birthPlace = "صنعاء",
                passportIssueDate = "2023-01-01",
                passportIssuePlace = "صنعاء",
            )
        }
        vm.submitBooking(isArabic = true, onSessionExpired = {}, onSeatConflict = {})
        advanceUntilIdle()

        val created = vm.uiState.value.createdBooking
        assertNotNull(created)
        assertEquals(listOf("15"), created?.seatNumbers)
        assertEquals("15", created?.tickets?.firstOrNull()?.seatNumber)
    }

    @Test
    fun `register follows server optional and numeric password policies without inventing client complexity`() = runTest {
        val repo = FakeRihlaRepository()
        repo.registrationSettingsResult = ApiResult.Success(
            RegistrationSettings(
                passwordPolicyCode = "optional",
                passwordMinLength = 0,
                isPolicyLoadedFromServer = true,
            ),
        )
        val expectedUser = UserProfile(id = "u-opt", fullName = "سالم علي", email = "salem@rihla.test")
        repo.loginResult = ApiResult.Success(LoginOutcome.Authenticated(expectedUser))

        val authVm = AuthViewModel(repo)
        advanceUntilIdle()

        authVm.updateRegisterDraft {
            it.copy(
                fullName = "سالم علي",
                phone = "771234567",
                email = "salem@rihla.test",
                password = "12",
                confirmPassword = "12",
            )
        }
        var authedUser: UserProfile? = null
        authVm.submitRegister(
            isArabic = true,
            onAuthenticated = { authedUser = it },
            onOtpRequired = {},
        )
        advanceUntilIdle()
        assertTrue(authVm.registerState.value.fieldErrors.isEmpty())
        assertEquals("u-opt", authedUser?.id)

        repo.registrationSettingsResult = ApiResult.Success(
            RegistrationSettings(
                passwordPolicyCode = "numeric",
                passwordMinLength = 0,
                isPolicyLoadedFromServer = true,
            ),
        )
        authVm.loadRegistrationSettings()
        advanceUntilIdle()
        authVm.updateRegisterDraft {
            it.copy(password = "abc", confirmPassword = "abc")
        }
        authedUser = null
        authVm.submitRegister(
            isArabic = true,
            onAuthenticated = { authedUser = it },
            onOtpRequired = {},
        )
        advanceUntilIdle()
        assertNotNull(authVm.registerState.value.fieldErrors["password"])
        assertEquals(null, authedUser)
    }

    private class FakeRihlaRepository : RihlaRepository {
        private val lang = MutableStateFlow(AppLanguage.ARABIC)
        override val languageFlow: Flow<AppLanguage> = lang
        private val theme = MutableStateFlow(ThemeMode.DARK)
        override val themeModeFlow: Flow<ThemeMode> = theme

        var loginResult: ApiResult<LoginOutcome> = ApiResult.Error(ApiError.Unknown())
        var registrationSettingsResult: ApiResult<RegistrationSettings> = ApiResult.Success(RegistrationSettings())
        var citiesResult: ApiResult<List<CityOption>> = ApiResult.Success(emptyList())
        var searchResult: ApiResult<List<TripSummary>> = ApiResult.Success(emptyList())
        var tripDetailResult: ApiResult<TripDetail> = ApiResult.Error(ApiError.NotFound())
        var seatMapResult: ApiResult<SeatMap> = ApiResult.Error(ApiError.NotFound())
        var createBookingResult: ApiResult<BookingRecord> = ApiResult.Success(
            BookingRecord("b1", "RHL-1", BookingStatus.PENDING, "قيد الانتظار", "", "", "", "", 0.0, "SAR", emptyList(), emptyList()),
        )
        var notificationsResult: ApiResult<List<AppNotification>> = ApiResult.Success(emptyList())
        var bookingsListResult: ApiResult<List<BookingRecord>> = ApiResult.Success(emptyList())
        val markedNotificationIds = mutableListOf<String>()

        override suspend fun setLanguage(language: AppLanguage) { lang.value = language }
        override suspend fun setThemeMode(mode: ThemeMode) { theme.value = mode }
        override suspend fun checkHealth(): ApiResult<Boolean> = ApiResult.Success(true)
        override suspend fun getCurrentUser(): ApiResult<UserProfile> = ApiResult.Error(ApiError.SessionExpired())
        override suspend fun login(identifier: String, password: String): ApiResult<LoginOutcome> = loginResult
        override suspend fun register(fullName: String, phoneCountryCode: String, phone: String, countryId: String, cityId: String, email: String, password: String): ApiResult<LoginOutcome> = loginResult
        override suspend fun requestRegistrationOtp(fullName: String, phoneCountryCode: String, phone: String, countryId: String, cityId: String, email: String, password: String, channel: String?): ApiResult<OtpChallenge> =
            ApiResult.Success(OtpChallenge("ch-reg-1", OtpPurpose.REGISTRATION, "+96777***334", channel ?: "whatsapp", 45))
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
        override suspend fun getBookings(): ApiResult<List<BookingRecord>> = bookingsListResult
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
        override suspend fun getNotifications(): ApiResult<List<AppNotification>> = notificationsResult
        override suspend fun markNotificationRead(notificationId: String): ApiResult<Unit> {
            markedNotificationIds.add(notificationId)
            return ApiResult.Success(Unit)
        }
        override suspend fun getCmsPages(): ApiResult<List<com.example.domain.model.CmsPageSummary>> =
            ApiResult.Success(listOf(com.example.domain.model.CmsPageSummary("terms", "الشروط والأحكام")))
        override suspend fun sendContactMessage(name: String, email: String, phone: String?, subject: String, message: String): ApiResult<Unit> =
            ApiResult.Success(Unit)
        override suspend fun getRegistrationSettings(): ApiResult<RegistrationSettings> = registrationSettingsResult
    }
}
