package com.example.ui.navigation

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.ConfirmationNumber
import androidx.compose.material.icons.filled.DirectionsBus
import androidx.compose.material.icons.filled.Person
import androidx.compose.material.icons.outlined.ConfirmationNumber
import androidx.compose.material.icons.outlined.DirectionsBus
import androidx.compose.material.icons.outlined.Person
import androidx.compose.material3.DrawerValue
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalNavigationDrawer
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.NavigationBarItemDefaults
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.rememberDrawerState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import kotlinx.coroutines.launch
import androidx.navigation.NavDestination.Companion.hierarchy
import androidx.navigation.NavType
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.currentBackStackEntryAsState
import androidx.navigation.compose.rememberNavController
import androidx.navigation.navArgument
import com.example.AppContainer
import com.example.R
import com.example.domain.model.AppLanguage
import com.example.domain.model.BookingStatus
import com.example.ui.components.RihlaUserSideDrawerSheet
import com.example.ui.screens.AccountScreen
import com.example.ui.screens.BookingDetailScreen
import com.example.ui.screens.BookingReviewPaymentScreen
import com.example.ui.screens.BookingsScreen
import com.example.ui.screens.EditProfileScreen
import com.example.ui.screens.ForgotPasswordScreen
import com.example.ui.screens.HomeSearchScreen
import com.example.ui.screens.LoginScreen
import com.example.ui.screens.NotificationsScreen
import com.example.ui.screens.OtpVerificationScreen
import com.example.ui.screens.PassengersScreen
import com.example.ui.screens.PaymentProofScreen
import com.example.ui.screens.RatingsReviewsScreen
import com.example.ui.screens.RegisterScreen
import com.example.ui.screens.ResetPasswordScreen
import com.example.ui.screens.SeatSelectionScreen
import com.example.ui.screens.SplashScreen
import com.example.ui.screens.TripDetailsScreen
import com.example.ui.screens.TripResultsScreen
import com.example.ui.theme.LocalRihlaSemanticColors
import com.example.ui.viewmodel.AuthViewModel
import com.example.ui.viewmodel.BookingFlowViewModel
import com.example.ui.viewmodel.BookingsPartition
import com.example.ui.viewmodel.BookingsTicketsViewModel
import com.example.ui.viewmodel.RihlaAppViewModel
import com.example.ui.viewmodel.SessionState

object RihlaRoute {
    const val SPLASH = "splash"
    const val LOGIN = "login"
    const val REGISTER = "register"
    const val FORGOT_PASSWORD = "forgot_password"
    const val OTP_VERIFICATION = "otp_verification"
    const val RESET_PASSWORD = "reset_password"

    const val HOME_SEARCH = "home_search"
    const val TRIP_RESULTS = "trip_results"
    const val TRIP_DETAILS = "trip_details/{tripId}"
    const val SEAT_SELECTION = "seat_selection"
    const val PASSENGERS = "passengers"
    const val REVIEW_PAYMENT = "review_payment"
    const val PAYMENT_PROOF = "payment_proof/{bookingId}"

    const val BOOKINGS = "bookings"
    const val BOOKING_DETAIL = "booking_detail/{bookingId}"

    const val ACCOUNT = "account"
    const val EDIT_PROFILE = "edit_profile"
    const val NOTIFICATIONS = "notifications"
    const val RATINGS = "ratings?companyId={companyId}"

    fun tripDetails(tripId: String): String = "trip_details/$tripId"
    fun bookingDetail(bookingId: String): String = "booking_detail/$bookingId"
    fun paymentProof(bookingId: String): String = "payment_proof/$bookingId"
    fun ratings(companyId: String? = null): String =
        if (companyId.isNullOrBlank()) "ratings" else "ratings?companyId=$companyId"
}

@Composable
fun RihlaRootNav(
    container: AppContainer,
    appViewModel: RihlaAppViewModel,
) {
    val navController = rememberNavController()
    val authViewModel: AuthViewModel = viewModel(factory = AuthViewModel.Factory(container.repository))
    val bookingViewModel: BookingFlowViewModel = viewModel(factory = BookingFlowViewModel.Factory(container.repository))
    val bookingsTicketsViewModel: BookingsTicketsViewModel = viewModel(factory = BookingsTicketsViewModel.Factory(container.repository))

    val language by appViewModel.language.collectAsStateWithLifecycle()
    val themeMode by appViewModel.themeMode.collectAsStateWithLifecycle()
    val sessionState by appViewModel.sessionState.collectAsStateWithLifecycle()
    val splashError by appViewModel.splashError.collectAsStateWithLifecycle()
    val sessionExpiredNotice by appViewModel.sessionExpiredMessage.collectAsStateWithLifecycle()
    val isArabic = language == AppLanguage.ARABIC

    val loginState by authViewModel.loginState.collectAsStateWithLifecycle()
    val registerState by authViewModel.registerState.collectAsStateWithLifecycle()
    val forgotState by authViewModel.forgotState.collectAsStateWithLifecycle()
    val otpState by authViewModel.otpState.collectAsStateWithLifecycle()
    val resetState by authViewModel.resetState.collectAsStateWithLifecycle()
    val editProfileState by authViewModel.editProfileState.collectAsStateWithLifecycle()
    val bookingFlowState by bookingViewModel.uiState.collectAsStateWithLifecycle()
    val bookingsState by bookingsTicketsViewModel.bookingsState.collectAsStateWithLifecycle()
    val notificationsState by bookingsTicketsViewModel.notificationsState.collectAsStateWithLifecycle()
    val ratingsState by bookingsTicketsViewModel.ratingsState.collectAsStateWithLifecycle()

    val backStackEntry by navController.currentBackStackEntryAsState()
    val currentDestination = backStackEntry?.destination
    val primaryTabs = setOf(RihlaRoute.HOME_SEARCH, RihlaRoute.BOOKINGS, RihlaRoute.ACCOUNT)
    val showBottomBar = currentDestination?.route in primaryTabs
    val unreadNotificationsCount = notificationsState.items.count { !it.isRead }

    LaunchedEffect(sessionState) {
        when (sessionState) {
            is SessionState.Authenticated -> bookingsTicketsViewModel.loadNotifications {}
            is SessionState.Guest -> bookingsTicketsViewModel.clearSessionData()
            is SessionState.Checking -> Unit
        }
    }

    val handleAuthSuccess: (com.example.domain.model.UserProfile?) -> Unit = { user ->
        appViewModel.onAuthenticated(user)
        val resumeRoute = appViewModel.consumePendingReturnRoute()
        if (!resumeRoute.isNullOrBlank()) {
            navController.navigate(resumeRoute) {
                popUpTo(RihlaRoute.LOGIN) { inclusive = true }
            }
        } else {
            navController.navigate(RihlaRoute.HOME_SEARCH) {
                popUpTo(RihlaRoute.SPLASH) { inclusive = true }
            }
        }
    }

    val handleSessionExpired: (String) -> Unit = { message ->
        appViewModel.onSessionExpired(message)
        appViewModel.setPendingReturnRoute(currentDestination?.route)
        navController.navigate(RihlaRoute.LOGIN)
    }

    val drawerState = rememberDrawerState(initialValue = DrawerValue.Closed)
    val drawerScope = rememberCoroutineScope()
    val navigatePrimaryTab: (String) -> Unit = { route ->
        navController.navigate(route) {
            popUpTo(RihlaRoute.HOME_SEARCH) {
                saveState = true
            }
            launchSingleTop = true
            restoreState = true
        }
    }

    BackHandler(enabled = drawerState.isOpen) {
        drawerScope.launch { drawerState.close() }
    }

    ModalNavigationDrawer(
        drawerState = drawerState,
        gesturesEnabled = showBottomBar,
        drawerContent = {
            RihlaUserSideDrawerSheet(
                sessionState = sessionState,
                currentRoute = currentDestination?.route,
                language = language,
                themeMode = themeMode,
                unreadNotificationsCount = unreadNotificationsCount,
                onCloseDrawer = { drawerScope.launch { drawerState.close() } },
                onNavigateHome = { navigatePrimaryTab(RihlaRoute.HOME_SEARCH) },
                onNavigateBookings = { navigatePrimaryTab(RihlaRoute.BOOKINGS) },
                onNavigateNotifications = { navController.navigate(RihlaRoute.NOTIFICATIONS) },
                onNavigateRatings = { navController.navigate(RihlaRoute.ratings()) },
                onNavigateAccount = { navigatePrimaryTab(RihlaRoute.ACCOUNT) },
                onOpenEditProfile = { navController.navigate(RihlaRoute.EDIT_PROFILE) },
                onOpenLogin = { navController.navigate(RihlaRoute.LOGIN) },
                onOpenRegister = { navController.navigate(RihlaRoute.REGISTER) },
                onSetThemeMode = appViewModel::setThemeMode,
                onSetLanguage = appViewModel::setLanguage,
                onLogout = appViewModel::logout,
            )
        },
    ) {
        Scaffold(
            contentWindowInsets = WindowInsets(0, 0, 0, 0),
        bottomBar = {
            if (showBottomBar) {
                val semantic = LocalRihlaSemanticColors.current
                NavigationBar(
                    containerColor = semantic.navDockSurface,
                    contentColor = MaterialTheme.colorScheme.onSurface,
                ) {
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
                        val selected = currentDestination?.hierarchy?.any { it.route == route } == true
                        NavigationBarItem(
                            selected = selected,
                            onClick = {
                                navController.navigate(route) {
                                    popUpTo(RihlaRoute.HOME_SEARCH) {
                                        saveState = true
                                    }
                                    launchSingleTop = true
                                    restoreState = true
                                }
                            },
                            icon = {
                                Icon(
                                    imageVector = if (selected) icons.first else icons.second,
                                    contentDescription = label,
                                )
                            },
                            label = { Text(label) },
                            colors = NavigationBarItemDefaults.colors(
                                selectedIconColor = MaterialTheme.colorScheme.secondary,
                                selectedTextColor = MaterialTheme.colorScheme.onSurface,
                                indicatorColor = MaterialTheme.colorScheme.primaryContainer,
                                unselectedIconColor = MaterialTheme.colorScheme.onSurfaceVariant,
                                unselectedTextColor = MaterialTheme.colorScheme.onSurfaceVariant,
                            ),
                            modifier = Modifier.testTag("bottom_nav_$route"),
                        )
                    }
                }
            }
        },
    ) { innerPadding ->
        NavHost(
            navController = navController,
            startDestination = RihlaRoute.SPLASH,
        ) {
            composable(RihlaRoute.SPLASH) {
                SplashScreen(
                    sessionState = sessionState,
                    splashError = splashError,
                    isArabic = isArabic,
                    onRetry = appViewModel::bootstrapSession,
                    onNavigateToHome = {
                        navController.navigate(RihlaRoute.HOME_SEARCH) {
                            popUpTo(RihlaRoute.SPLASH) { inclusive = true }
                        }
                    },
                )
            }

            composable(RihlaRoute.LOGIN) {
                LoginScreen(
                    state = loginState,
                    backendStatus = appViewModel.backendConfigStatus,
                    sessionExpiredNotice = sessionExpiredNotice,
                    isArabic = isArabic,
                    onIdentifierChange = authViewModel::onLoginIdentifierChange,
                    onPasswordChange = authViewModel::onLoginPasswordChange,
                    onTogglePassword = authViewModel::toggleLoginPasswordVisibility,
                    onSubmitLogin = {
                        authViewModel.submitLogin(
                            isArabic = isArabic,
                            onAuthenticated = handleAuthSuccess,
                            onOtpRequired = { navController.navigate(RihlaRoute.OTP_VERIFICATION) },
                        )
                    },
                    onLoginWithOtp = {
                        authViewModel.requestLoginOtp(
                            isArabic = isArabic,
                            onOtpChallengeReady = { navController.navigate(RihlaRoute.OTP_VERIFICATION) },
                        )
                    },
                    onNavigateToRegister = { navController.navigate(RihlaRoute.REGISTER) },
                    onNavigateToForgotPassword = { navController.navigate(RihlaRoute.FORGOT_PASSWORD) },
                    onBrowseAsGuest = {
                        navController.navigate(RihlaRoute.HOME_SEARCH) {
                            popUpTo(RihlaRoute.LOGIN) { inclusive = true }
                        }
                    },
                    onBack = if (navController.previousBackStackEntry != null) {
                        { navController.popBackStack() }
                    } else null,
                )
            }

            composable(RihlaRoute.REGISTER) {
                RegisterScreen(
                    state = registerState,
                    backendStatus = appViewModel.backendConfigStatus,
                    isArabic = isArabic,
                    authViewModel = authViewModel,
                    onAuthenticated = handleAuthSuccess,
                    onOtpRequired = { navController.navigate(RihlaRoute.OTP_VERIFICATION) },
                    onNavigateToLogin = { navController.popBackStack() },
                    onBack = { navController.popBackStack() },
                )
            }

            composable(RihlaRoute.FORGOT_PASSWORD) {
                ForgotPasswordScreen(
                    state = forgotState,
                    isArabic = isArabic,
                    onIdentifierChange = authViewModel::onForgotIdentifierChange,
                    onSubmit = {
                        authViewModel.submitForgotPassword(
                            isArabic = isArabic,
                            onRecoveryChallenge = { navController.navigate(RihlaRoute.OTP_VERIFICATION) },
                        )
                    },
                    onBack = { navController.popBackStack() },
                )
            }

            composable(RihlaRoute.OTP_VERIFICATION) {
                OtpVerificationScreen(
                    state = otpState,
                    isArabic = isArabic,
                    onCodeChange = authViewModel::onOtpCodeChange,
                    onSelectChannel = authViewModel::onOtpChannelSelected,
                    onVerify = {
                        authViewModel.verifyOtp(
                            isArabic = isArabic,
                            onAuthenticated = handleAuthSuccess,
                            onRecoveryVerified = { navController.navigate(RihlaRoute.RESET_PASSWORD) },
                        )
                    },
                    onResend = authViewModel::resendOtp,
                    onBack = { navController.popBackStack() },
                )
            }

            composable(RihlaRoute.RESET_PASSWORD) {
                ResetPasswordScreen(
                    state = resetState,
                    isArabic = isArabic,
                    onNewPasswordChange = { authViewModel.updateResetPasswords(newPassword = it) },
                    onConfirmPasswordChange = { authViewModel.updateResetPasswords(confirmPassword = it) },
                    onToggleNewVisibility = { authViewModel.toggleResetPasswordVisibility(false) },
                    onToggleConfirmVisibility = { authViewModel.toggleResetPasswordVisibility(true) },
                    onSubmit = { authViewModel.submitResetPassword(isArabic) },
                    onBackToLogin = {
                        navController.navigate(RihlaRoute.LOGIN) {
                            popUpTo(RihlaRoute.LOGIN) { inclusive = true }
                        }
                    },
                )
            }

            composable(RihlaRoute.HOME_SEARCH) {
                val upcomingBookings = BookingsPartition.partition(bookingsState.bookings).upcoming
                HomeSearchScreen(
                    bookingState = bookingFlowState,
                    sessionState = sessionState,
                    backendStatus = appViewModel.backendConfigStatus,
                    isArabic = isArabic,
                    contentPadding = innerPadding,
                    upcomingBookings = upcomingBookings,
                    onLoadUpcomingBookings = {
                        if (bookingsState.bookings.isEmpty() && !bookingsState.isLoading) {
                            bookingsTicketsViewModel.loadBookings(handleSessionExpired)
                        }
                    },
                    onOpenBookingDetail = { id ->
                        navController.navigate(RihlaRoute.bookingDetail(id))
                    },
                    onSelectUpcomingTrip = { trip ->
                        bookingViewModel.openTripForSeatSelection(trip)
                        navController.navigate(RihlaRoute.SEAT_SELECTION)
                    },
                    onSelectOrigin = bookingViewModel::selectOriginCity,
                    onSelectDestination = bookingViewModel::selectDestinationCity,
                    onSwapCities = bookingViewModel::swapCities,
                    onSelectDate = bookingViewModel::selectTravelDate,
                    onSetPassengersCount = bookingViewModel::setPassengersCount,
                    onReloadCities = bookingViewModel::loadCities,
                    onSearchTrips = {
                        bookingViewModel.searchTrips(isArabic) {
                            navController.navigate(RihlaRoute.TRIP_RESULTS)
                        }
                    },
                    onOpenNotifications = { navController.navigate(RihlaRoute.NOTIFICATIONS) },
                    onOpenLogin = { navController.navigate(RihlaRoute.LOGIN) },
                    onOpenDrawer = { drawerScope.launch { drawerState.open() } },
                    onOpenRatings = { companyId -> navController.navigate(RihlaRoute.ratings(companyId)) },
                    unreadNotificationsCount = unreadNotificationsCount,
                )
            }

            composable(RihlaRoute.TRIP_RESULTS) {
                TripResultsScreen(
                    state = bookingFlowState,
                    isArabic = isArabic,
                    onRetry = bookingViewModel::executeSearch,
                    onEditSearch = { navController.popBackStack() },
                    onUpdateSortFilter = bookingViewModel::updateSortAndFilter,
                    onSelectTrip = { trip ->
                        bookingViewModel.openTripForSeatSelection(trip)
                        navController.navigate(RihlaRoute.SEAT_SELECTION)
                    },
                    onOpenRatings = { companyId -> navController.navigate(RihlaRoute.ratings(companyId)) },
                    onBack = { navController.popBackStack() },
                )
            }

            composable(
                route = RihlaRoute.TRIP_DETAILS,
                arguments = listOf(navArgument("tripId") { type = NavType.StringType }),
            ) { backStack ->
                val tripId = backStack.arguments?.getString("tripId").orEmpty()
                TripDetailsScreen(
                    state = bookingFlowState,
                    isArabic = isArabic,
                    onRetry = { bookingViewModel.loadTripDetail(tripId) },
                    onSelectSegment = bookingViewModel::selectSegment,
                    onChooseSeats = {
                        bookingViewModel.loadSeatMap(tripId, bookingFlowState.selectedSegment?.id)
                        navController.navigate(RihlaRoute.SEAT_SELECTION)
                    },
                    onBack = { navController.popBackStack() },
                )
            }

            composable(RihlaRoute.SEAT_SELECTION) {
                SeatSelectionScreen(
                    state = bookingFlowState,
                    isArabic = isArabic,
                    onRefreshSeats = {
                        bookingFlowState.tripDetail?.summary?.id?.let { tid ->
                            bookingViewModel.loadSeatMap(tid, bookingFlowState.selectedSegment?.id)
                        }
                    },
                    onToggleSeat = bookingViewModel::toggleSeat,
                    onContinueToPassengers = {
                        bookingViewModel.preparePassengerForms()
                        navController.navigate(RihlaRoute.PASSENGERS)
                    },
                    onBack = { navController.popBackStack() },
                    currentUser = (sessionState as? SessionState.Authenticated)?.user,
                    onUpdatePassenger = bookingViewModel::updatePassenger,
                    onPrefillFromAccount = {
                        bookingViewModel.prefillFirstPassengerFromAccount(
                            (sessionState as? SessionState.Authenticated)?.user,
                        )
                    },
                    onSelectPaymentChannel = bookingViewModel::selectPaymentChannel,
                    onSelectBankAccount = bookingViewModel::selectBankAccount,
                    onTransferReferenceChange = bookingViewModel::updateTransferReference,
                    onReceiptPicked = { uri, name, mime, size ->
                        bookingViewModel.setReceiptAttachment(uri, name, mime, size, isArabic)
                    },
                    onClearReceipt = bookingViewModel::clearReceiptAttachment,
                    onSubmitBookingRequest = { bytes, mime ->
                        if (bookingViewModel.validatePassengersOnly(isArabic)) {
                            if (sessionState !is SessionState.Authenticated) {
                                appViewModel.setPendingReturnRoute(RihlaRoute.SEAT_SELECTION)
                                navController.navigate(RihlaRoute.LOGIN)
                            } else {
                                bookingViewModel.submitBooking(
                                    isArabic = isArabic,
                                    receiptBytes = bytes,
                                    receiptMimeType = mime,
                                    onSessionExpired = handleSessionExpired,
                                    onSeatConflict = {},
                                    onSuccess = {
                                        navController.navigate(RihlaRoute.REVIEW_PAYMENT)
                                    },
                                )
                            }
                        }
                    },
                )
            }

            composable(RihlaRoute.PASSENGERS) {
                PassengersScreen(
                    state = bookingFlowState,
                    currentUser = (sessionState as? SessionState.Authenticated)?.user,
                    isArabic = isArabic,
                    onUpdatePassenger = bookingViewModel::updatePassenger,
                    onPrefillFromAccount = {
                        bookingViewModel.prefillFirstPassengerFromAccount(
                            (sessionState as? SessionState.Authenticated)?.user,
                        )
                    },
                    onReviewBooking = {
                        bookingViewModel.validatePassengersAndProceed(isArabic) {
                            if (sessionState !is SessionState.Authenticated) {
                                appViewModel.setPendingReturnRoute(RihlaRoute.REVIEW_PAYMENT)
                                navController.navigate(RihlaRoute.LOGIN)
                            } else {
                                navController.navigate(RihlaRoute.REVIEW_PAYMENT)
                            }
                        }
                    },
                    onBack = { navController.popBackStack() },
                )
            }

            composable(RihlaRoute.REVIEW_PAYMENT) {
                BookingReviewPaymentScreen(
                    state = bookingFlowState,
                    isArabic = isArabic,
                    onRetryPaymentChannels = bookingViewModel::loadPaymentChannels,
                    onSelectPaymentChannel = bookingViewModel::selectPaymentChannel,
                    onSelectBankAccount = bookingViewModel::selectBankAccount,
                    onTransferReferenceChange = bookingViewModel::updateTransferReference,
                    onReceiptPicked = { uri, name, mime, size ->
                        bookingViewModel.setReceiptAttachment(uri, name, mime, size, isArabic)
                    },
                    onClearReceipt = bookingViewModel::clearReceiptAttachment,
                    onEditData = { navController.popBackStack() },
                    onSubmitBooking = { bytes, mime ->
                        bookingViewModel.submitBooking(
                            isArabic = isArabic,
                            receiptBytes = bytes,
                            receiptMimeType = mime,
                            onSessionExpired = handleSessionExpired,
                            onSeatConflict = {
                                navController.popBackStack(RihlaRoute.SEAT_SELECTION, inclusive = false)
                            },
                        )
                    },
                    onGoToMyBookings = {
                        bookingViewModel.resetBookingSession()
                        navController.navigate(RihlaRoute.BOOKINGS) {
                            popUpTo(RihlaRoute.HOME_SEARCH)
                        }
                    },
                    onOpenPaymentProofScreen = { bookingId ->
                        bookingViewModel.loadPaymentChannels()
                        navController.navigate(RihlaRoute.paymentProof(bookingId))
                    },
                    onBack = { navController.popBackStack() },
                )
            }

            composable(
                route = RihlaRoute.PAYMENT_PROOF,
                arguments = listOf(navArgument("bookingId") { type = NavType.StringType }),
            ) { backStack ->
                val bookingId = backStack.arguments?.getString("bookingId").orEmpty()
                PaymentProofScreen(
                    bookingId = bookingId,
                    state = bookingFlowState,
                    isArabic = isArabic,
                    onRetryPaymentChannels = bookingViewModel::loadPaymentChannels,
                    onSelectPaymentChannel = bookingViewModel::selectPaymentChannel,
                    onSelectBankAccount = bookingViewModel::selectBankAccount,
                    onTransferReferenceChange = bookingViewModel::updateTransferReference,
                    onReceiptPicked = { uri, name, mime, size ->
                        bookingViewModel.setReceiptAttachment(uri, name, mime, size, isArabic)
                    },
                    onClearReceipt = bookingViewModel::clearReceiptAttachment,
                    onSubmitPaymentProof = { bytes, mime ->
                        bookingViewModel.submitStandalonePaymentProof(
                            bookingId = bookingId,
                            isArabic = isArabic,
                            receiptBytes = bytes,
                            receiptMimeType = mime,
                            onSessionExpired = handleSessionExpired,
                        )
                    },
                    onBack = { navController.popBackStack() },
                )
            }

            composable(RihlaRoute.BOOKINGS) {
                BookingsScreen(
                    state = bookingsState,
                    sessionState = sessionState,
                    backendStatus = appViewModel.backendConfigStatus,
                    isArabic = isArabic,
                    contentPadding = innerPadding,
                    onLoadBookings = { bookingsTicketsViewModel.loadBookings(handleSessionExpired) },
                    onOpenBookingDetail = { id ->
                        navController.navigate(RihlaRoute.bookingDetail(id))
                    },
                    onOpenLogin = { navController.navigate(RihlaRoute.LOGIN) },
                    onNavigateToSearch = {
                        navController.navigate(RihlaRoute.HOME_SEARCH) {
                            popUpTo(RihlaRoute.HOME_SEARCH)
                            launchSingleTop = true
                        }
                    },
                    onOpenDrawer = { drawerScope.launch { drawerState.open() } },
                    onOpenRatings = { companyId -> navController.navigate(RihlaRoute.ratings(companyId)) },
                )
            }

            composable(
                route = RihlaRoute.BOOKING_DETAIL,
                arguments = listOf(navArgument("bookingId") { type = NavType.StringType }),
            ) { backStack ->
                val bookingId = backStack.arguments?.getString("bookingId").orEmpty()
                BookingDetailScreen(
                    bookingId = bookingId,
                    state = bookingsState,
                    isArabic = isArabic,
                    onLoadDetail = { bookingsTicketsViewModel.loadBookingDetail(it, handleSessionExpired) },
                    onCompletePayment = { id ->
                        bookingViewModel.loadPaymentChannels()
                        navController.navigate(RihlaRoute.paymentProof(id))
                    },
                    onCancelBooking = { id, reason ->
                        bookingsTicketsViewModel.cancelBooking(id, reason, handleSessionExpired)
                    },
                    onOpenRatings = { companyId -> navController.navigate(RihlaRoute.ratings(companyId)) },
                    onBack = { navController.popBackStack() },
                )
            }

            composable(RihlaRoute.ACCOUNT) {
                AccountScreen(
                    sessionState = sessionState,
                    language = language,
                    themeMode = themeMode,
                    backendStatus = appViewModel.backendConfigStatus,
                    contentPadding = innerPadding,
                    onSetLanguage = appViewModel::setLanguage,
                    onSetThemeMode = appViewModel::setThemeMode,
                    onOpenLogin = { navController.navigate(RihlaRoute.LOGIN) },
                    onOpenEditProfile = { navController.navigate(RihlaRoute.EDIT_PROFILE) },
                    onOpenNotifications = { navController.navigate(RihlaRoute.NOTIFICATIONS) },
                    onLogout = appViewModel::logout,
                    onOpenDrawer = { drawerScope.launch { drawerState.open() } },
                    onOpenRegister = { navController.navigate(RihlaRoute.REGISTER) },
                    onOpenBookings = { navigatePrimaryTab(RihlaRoute.BOOKINGS) },
                    onOpenRatings = { navController.navigate(RihlaRoute.ratings()) },
                    unreadNotificationsCount = unreadNotificationsCount,
                )
            }

            composable(RihlaRoute.EDIT_PROFILE) {
                EditProfileScreen(
                    state = editProfileState,
                    currentUser = (sessionState as? SessionState.Authenticated)?.user,
                    isArabic = isArabic,
                    onInit = authViewModel::initEditProfile,
                    onFieldChange = authViewModel::updateEditProfileFields,
                    onTogglePasswordVisibility = authViewModel::toggleEditPasswordVisibility,
                    onUploadPhoto = { bytes, name, mime ->
                        authViewModel.uploadProfilePhoto(bytes, name, mime, isArabic) { updated ->
                            appViewModel.onAuthenticated(updated)
                        }
                    },
                    onSave = {
                        authViewModel.saveProfile(isArabic) { updated ->
                            appViewModel.onAuthenticated(updated)
                        }
                    },
                    onBack = { navController.popBackStack() },
                )
            }

            composable(RihlaRoute.NOTIFICATIONS) {
                NotificationsScreen(
                    state = notificationsState,
                    isArabic = isArabic,
                    onLoad = { bookingsTicketsViewModel.loadNotifications(handleSessionExpired) },
                    onMarkRead = { id -> bookingsTicketsViewModel.markNotificationRead(id, handleSessionExpired) },
                    onBack = { navController.popBackStack() },
                    sessionState = sessionState,
                    onMarkAllRead = { bookingsTicketsViewModel.markAllNotificationsRead(handleSessionExpired) },
                    onOpenLogin = { navController.navigate(RihlaRoute.LOGIN) },
                    onOpenBookingDetail = { id -> navController.navigate(RihlaRoute.bookingDetail(id)) },
                )
            }

            composable(
                route = RihlaRoute.RATINGS,
                arguments = listOf(
                    navArgument("companyId") {
                        type = NavType.StringType
                        nullable = true
                        defaultValue = null
                    },
                ),
            ) { backStack ->
                val companyId = backStack.arguments?.getString("companyId")
                RatingsReviewsScreen(
                    state = ratingsState,
                    bookings = bookingsState.bookings,
                    sessionState = sessionState,
                    isArabic = isArabic,
                    preselectedCompanyId = companyId,
                    onLoad = {
                        bookingsTicketsViewModel.loadRatingsData(
                            isAuthenticated = sessionState is SessionState.Authenticated,
                            onSessionExpired = handleSessionExpired,
                        )
                    },
                    onSubmitReview = { bookingId, rating, compRating, agentRating, recommendation, comment, onSubmitted ->
                        bookingsTicketsViewModel.submitBookingReview(
                            bookingId = bookingId,
                            rating = rating,
                            companyRating = compRating,
                            agentRating = agentRating,
                            recommendation = recommendation,
                            comment = comment,
                            onSessionExpired = handleSessionExpired,
                            onSubmitted = onSubmitted,
                        )
                    },
                    onClearFeedback = bookingsTicketsViewModel::clearReviewMessages,
                    onOpenLogin = { navController.navigate(RihlaRoute.LOGIN) },
                    onOpenTrip = { trip ->
                        bookingViewModel.openTripForSeatSelection(trip)
                        navController.navigate(RihlaRoute.SEAT_SELECTION)
                    },
                    onBack = { navController.popBackStack() },
                )
            }
        }
        }
    }
}
