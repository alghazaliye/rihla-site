package com.example.ui.preview

import android.content.res.Configuration
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.ConfirmationNumber
import androidx.compose.material.icons.filled.DirectionsBus
import androidx.compose.material.icons.filled.Person
import androidx.compose.material.icons.outlined.ConfirmationNumber
import androidx.compose.material.icons.outlined.DirectionsBus
import androidx.compose.material.icons.outlined.Person
import androidx.compose.material3.Icon
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.tooling.preview.Preview
import com.example.R
import com.example.domain.model.AppLanguage
import com.example.domain.model.BackendConfigStatus
import com.example.domain.model.BookingRecord
import com.example.domain.model.BookingStatus
import com.example.domain.model.BusSeat
import com.example.domain.model.CityOption
import com.example.domain.model.PassengerForm
import com.example.domain.model.SeatMap
import com.example.domain.model.SeatOccupantGender
import com.example.domain.model.SeatStatus
import com.example.domain.model.SeatType
import com.example.domain.model.ThemeMode
import com.example.domain.model.TicketRecord
import com.example.domain.model.TripDetail
import com.example.domain.model.TripSearchQuery
import com.example.domain.model.TripSummary
import com.example.domain.model.UserProfile
import com.example.ui.navigation.RihlaRoute
import com.example.ui.screens.AccountScreen
import com.example.ui.screens.BookingDetailScreen
import com.example.ui.screens.BookingsScreen
import com.example.ui.screens.HomeSearchScreen
import com.example.ui.screens.LoginScreen
import com.example.ui.screens.SeatSelectionScreen
import com.example.ui.screens.SplashScreen
import com.example.ui.screens.TripResultsScreen
import com.example.ui.theme.RihlaTheme
import com.example.ui.viewmodel.BookingFlowUiState
import com.example.ui.viewmodel.BookingsUiState
import com.example.ui.viewmodel.LoginUiState
import com.example.ui.viewmodel.SessionState

@Composable
private fun PreviewBottomBarScaffold(
    selectedRoute: String,
    content: @Composable (PaddingValues) -> Unit,
) {
    Scaffold(
        contentWindowInsets = WindowInsets(0, 0, 0, 0),
        bottomBar = {
            NavigationBar {
                val items = listOf(
                    Triple(
                        RihlaRoute.HOME_SEARCH,
                        stringResource(R.string.nav_home),
                        Icons.Filled.DirectionsBus to Icons.Outlined.DirectionsBus,
                    ),
                    Triple(
                        RihlaRoute.BOOKINGS,
                        stringResource(R.string.nav_bookings),
                        Icons.Filled.ConfirmationNumber to Icons.Outlined.ConfirmationNumber,
                    ),
                    Triple(
                        RihlaRoute.ACCOUNT,
                        stringResource(R.string.nav_account),
                        Icons.Filled.Person to Icons.Outlined.Person,
                    ),
                )
                items.forEach { (route, label, icons) ->
                    val selected = selectedRoute == route
                    NavigationBarItem(
                        selected = selected,
                        onClick = {},
                        icon = {
                            Icon(
                                imageVector = if (selected) icons.first else icons.second,
                                contentDescription = label,
                            )
                        },
                        label = { Text(label) },
                    )
                }
            }
        },
        content = content,
    )
}

@Preview(
    name = "Splash - Checking RTL",
    showBackground = true,
    showSystemUi = true,
    locale = "ar",
)
@Composable
private fun SplashPreviewLight() {
    RihlaTheme(language = AppLanguage.ARABIC, themeMode = ThemeMode.LIGHT) {
        SplashScreen(
            sessionState = SessionState.Checking,
            splashError = null,
            isArabic = true,
            onRetry = {},
            onNavigateToHome = {},
        )
    }
}

@Preview(
    name = "Splash - Error Retry RTL",
    showBackground = true,
    showSystemUi = true,
    locale = "ar",
)
@Composable
private fun SplashPreviewError() {
    RihlaTheme(language = AppLanguage.ARABIC, themeMode = ThemeMode.LIGHT) {
        SplashScreen(
            sessionState = SessionState.Guest,
            splashError = "تعذر الاتصال بالخادم حاليًا. تحقق من الاتصال ثم أعد المحاولة.",
            isArabic = true,
            onRetry = {},
            onNavigateToHome = {},
        )
    }
}

@Preview(
    name = "Home Search - Light RTL",
    showBackground = true,
    showSystemUi = true,
    locale = "ar",
)
@Composable
private fun HomeSearchPreviewLight() {
    HomeSearchPreviewContent(themeMode = ThemeMode.LIGHT)
}

@Preview(
    name = "Home Search - Dark RTL",
    showBackground = true,
    showSystemUi = true,
    locale = "ar",
    uiMode = Configuration.UI_MODE_NIGHT_YES,
)
@Composable
private fun HomeSearchPreviewDark() {
    HomeSearchPreviewContent(themeMode = ThemeMode.DARK)
}

@Composable
private fun HomeSearchPreviewContent(themeMode: ThemeMode) {
    val sampleState = BookingFlowUiState(
        searchQuery = TripSearchQuery(
            originCity = CityOption("1", "مدينة الانطلاق (معاينة)"),
            destinationCity = CityOption("2", "مدينة الوصول (معاينة)"),
            travelDate = "2026-12-20",
            passengersCount = 2,
        ),
    )
    RihlaTheme(language = AppLanguage.ARABIC, themeMode = themeMode) {
        PreviewBottomBarScaffold(selectedRoute = RihlaRoute.HOME_SEARCH) { innerPadding ->
            HomeSearchScreen(
                bookingState = sampleState,
                sessionState = SessionState.Guest,
                backendStatus = BackendConfigStatus.PLACEHOLDER_UNCONFIGURED,
                isArabic = true,
                contentPadding = innerPadding,
                upcomingBookings = emptyList(),
                onLoadUpcomingBookings = {},
                onOpenBookingDetail = {},
                onSelectOrigin = {},
                onSelectDestination = {},
                onSwapCities = {},
                onSelectDate = {},
                onSetPassengersCount = {},
                onReloadCities = {},
                onSearchTrips = {},
                onOpenNotifications = {},
                onOpenLogin = {},
            )
        }
    }
}

@Preview(name = "Trip Results - Dark RTL", showBackground = true, showSystemUi = true, locale = "ar")
@Composable
private fun TripResultsPreviewLight() {
    val sampleTrip = TripSummary(
        id = "1",
        carrierName = "شركة المتصدار",
        originCityName = "صنعاء",
        originStationName = "محطة الانطلاق",
        destinationCityName = "جدة",
        destinationStationName = "محطة الوصول",
        departureTime = "2026-12-13 22:14:00",
        arrivalTime = "2026-12-14 08:00:00",
        durationText = "30 د",
        priceAmount = 50000.0,
        currencyCode = "ر.ي",
        availableSeats = 40,
        totalSeats = 40,
        busClassLabel = "سياحي",
        tripNumber = "TR-000027",
        routeType = "indirect",
        attendanceTime = "2026-12-13 21:44:00",
    )
    RihlaTheme(language = AppLanguage.ARABIC, themeMode = ThemeMode.DARK) {
        TripResultsScreen(
            state = BookingFlowUiState(
                searchQuery = TripSearchQuery(
                    originCity = CityOption("1", "صنعاء"),
                    destinationCity = CityOption("2", "جدة"),
                    travelDate = "2026-12-13",
                    passengersCount = 1,
                ),
                rawResults = listOf(sampleTrip),
                filteredResults = listOf(sampleTrip),
            ),
            isArabic = true,
            onRetry = {},
            onEditSearch = {},
            onUpdateSortFilter = { _, _ -> },
            onSelectTrip = {},
            onBack = {},
        )
    }
}

@Preview(name = "Login - Light RTL", showBackground = true, locale = "ar")
@Composable
private fun LoginPreviewLight() {
    LoginPreviewContent(themeMode = ThemeMode.LIGHT)
}

@Preview(
    name = "Login - Dark RTL",
    showBackground = true,
    locale = "ar",
    uiMode = Configuration.UI_MODE_NIGHT_YES,
)
@Composable
private fun LoginPreviewDark() {
    LoginPreviewContent(themeMode = ThemeMode.DARK)
}

@Composable
private fun LoginPreviewContent(themeMode: ThemeMode) {
    RihlaTheme(language = AppLanguage.ARABIC, themeMode = themeMode) {
        LoginScreen(
            state = LoginUiState(),
            backendStatus = BackendConfigStatus.PLACEHOLDER_UNCONFIGURED,
            sessionExpiredNotice = null,
            isArabic = true,
            onIdentifierChange = {},
            onPasswordChange = {},
            onTogglePassword = {},
            onSubmitLogin = {},
            onLoginWithOtp = {},
            onNavigateToRegister = {},
            onNavigateToForgotPassword = {},
            onBrowseAsGuest = {},
            onBack = {},
        )
    }
}

@Preview(name = "Seat Map - Light RTL", showBackground = true, locale = "ar")
@Composable
private fun SeatSelectionPreview() {
    val sampleTrip = TripSummary(
        id = "1",
        carrierName = "نموذج معاينة الناقل",
        originCityName = "المدينة أ",
        originStationName = "محطة أ",
        destinationCityName = "المدينة ب",
        destinationStationName = "محطة ب",
        departureTime = "08:00",
        arrivalTime = "14:00",
        durationText = "6س",
        priceAmount = 100.0,
        currencyCode = "SAR",
        availableSeats = 10,
    )
    val seats = listOf(
        BusSeat("1", "1", 1, 1, SeatStatus.AVAILABLE, SeatType.STANDARD),
        BusSeat("2", "2", 1, 3, SeatStatus.RESERVED, SeatType.STANDARD, occupantGender = SeatOccupantGender.MALE),
        BusSeat("3", "3", 1, 4, SeatStatus.RESERVED, SeatType.STANDARD, occupantGender = SeatOccupantGender.FEMALE),
        BusSeat("4", "7", 2, 1, SeatStatus.AVAILABLE, SeatType.STANDARD),
        BusSeat("5", "6", 2, 2, SeatStatus.UNAVAILABLE, SeatType.STANDARD),
        BusSeat("6", "5", 2, 3, SeatStatus.RESERVED, SeatType.STANDARD),
        BusSeat("7", "4", 2, 4, SeatStatus.AVAILABLE, SeatType.STANDARD),
    )
    RihlaTheme(language = AppLanguage.ARABIC, themeMode = ThemeMode.DARK) {
        SeatSelectionScreen(
            state = BookingFlowUiState(
                tripDetail = TripDetail(sampleTrip, emptyList(), emptyList(), emptyList(), emptyList()),
                seatMap = SeatMap("1", null, 2, 4, aisleAfterColumn = 2, seats = seats, currencyCode = "ر.ي"),
                selectedSeats = listOf(seats.first()),
                passengers = listOf(PassengerForm(seatId = "1", seatNumber = "1", phoneCountryCode = "+967")),
            ),
            isArabic = true,
            onRefreshSeats = {},
            onToggleSeat = {},
            onBack = {},
        )
    }
}

@Preview(
    name = "Bookings - Light RTL",
    showBackground = true,
    showSystemUi = true,
    locale = "ar",
)
@Composable
private fun BookingsPreview() {
    RihlaTheme(language = AppLanguage.ARABIC, themeMode = ThemeMode.LIGHT) {
        PreviewBottomBarScaffold(selectedRoute = RihlaRoute.BOOKINGS) { innerPadding ->
            BookingsScreen(
                state = BookingsUiState(
                    bookings = listOf(
                        BookingRecord(
                            id = "1",
                            bookingNumber = "RHL-2026-01",
                            status = BookingStatus.CONFIRMED,
                            statusLabel = "مؤكد",
                            routeSummary = "معاينة مسار قادم",
                            travelDate = "2099-12-20",
                            departureTime = "09:00",
                            carrierName = "نموذج معاينة",
                            totalAmount = 150.0,
                            currencyCode = "SAR",
                            seatNumbers = listOf("1A"),
                            passengerNames = listOf("مسافر معاينة"),
                            ticketId = "t-1",
                        ),
                        BookingRecord(
                            id = "2",
                            bookingNumber = "RHL-2025-09",
                            status = BookingStatus.CANCELLED,
                            statusLabel = "ملغي",
                            routeSummary = "معاينة مسار سابق",
                            travelDate = "2024-05-10",
                            departureTime = "14:00",
                            carrierName = "نموذج معاينة",
                            totalAmount = 120.0,
                            currencyCode = "SAR",
                            seatNumbers = listOf("3B"),
                            passengerNames = listOf("مسافر معاينة"),
                        ),
                    ),
                ),
                sessionState = SessionState.Authenticated(
                    UserProfile(id = "u1", fullName = "مسافر معاينة", email = "preview@rihla.test"),
                ),
                backendStatus = BackendConfigStatus.PLACEHOLDER_UNCONFIGURED,
                isArabic = true,
                contentPadding = innerPadding,
                onLoadBookings = {},
                onOpenBookingDetail = {},
                onOpenLogin = {},
                onNavigateToSearch = {},
            )
        }
    }
}

@Preview(
    name = "Ticket Pass - Dark RTL",
    showBackground = true,
    showSystemUi = true,
    locale = "ar",
    uiMode = Configuration.UI_MODE_NIGHT_YES,
)
@Composable
private fun TicketPassDarkPreview() {
    val sampleBooking = BookingRecord(
        id = "1",
        bookingNumber = "RHL-0001",
        status = BookingStatus.CONFIRMED,
        statusLabel = "مؤكد",
        routeSummary = "معاينة مسار التذكرة",
        travelDate = "2026-12-20",
        departureTime = "09:00",
        carrierName = "نموذج معاينة الناقل",
        totalAmount = 150.0,
        currencyCode = "SAR",
        seatNumbers = listOf("1A"),
        passengerNames = listOf("مسافر معاينة"),
    )
    val sampleTicket = TicketRecord(
        id = "t1",
        ticketNumber = "TCK-99001",
        bookingId = "1",
        qrPayload = "RHL-TICKET-PREVIEW-PAYLOAD",
        qrImageUrl = null,
        passengerName = "مسافر معاينة",
        seatNumber = "1A",
        routeSummary = "معاينة مسار التذكرة",
        departureTime = "09:00",
        issuedAt = "2026-12-10",
    )
    RihlaTheme(language = AppLanguage.ARABIC, themeMode = ThemeMode.DARK) {
        BookingDetailScreen(
            bookingId = "1",
            state = BookingsUiState(
                selectedBooking = sampleBooking,
                ticket = sampleTicket,
            ),
            isArabic = true,
            onLoadDetail = {},
            onCompletePayment = {},
            onBack = {},
        )
    }
}

@Preview(
    name = "Account - Dark RTL",
    showBackground = true,
    showSystemUi = true,
    locale = "ar",
    uiMode = Configuration.UI_MODE_NIGHT_YES,
)
@Composable
private fun AccountPreview() {
    RihlaTheme(language = AppLanguage.ARABIC, themeMode = ThemeMode.DARK) {
        PreviewBottomBarScaffold(selectedRoute = RihlaRoute.ACCOUNT) { innerPadding ->
            AccountScreen(
                sessionState = SessionState.Guest,
                language = AppLanguage.ARABIC,
                themeMode = ThemeMode.DARK,
                backendStatus = BackendConfigStatus.PLACEHOLDER_UNCONFIGURED,
                contentPadding = innerPadding,
                onSetLanguage = {},
                onSetThemeMode = {},
                onOpenLogin = {},
                onOpenEditProfile = {},
                onOpenNotifications = {},
                onLogout = {},
            )
        }
    }
}
