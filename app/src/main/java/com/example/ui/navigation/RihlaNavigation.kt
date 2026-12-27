package com.example.ui.navigation

import android.content.Intent
import android.net.Uri
import androidx.activity.compose.BackHandler
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.systemBarsPadding
import androidx.compose.foundation.layout.widthIn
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
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import androidx.lifecycle.compose.LocalLifecycleOwner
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
import com.example.core.config.NetworkConfig
import com.example.domain.model.AppLanguage
import com.example.domain.model.AppSectionDestination
import com.example.domain.model.AppSectionVisibilityHelper
import com.example.domain.model.BookingStatus
import com.example.ui.components.RihlaUserSideDrawerSheet
import com.example.ui.screens.AccountScreen
import com.example.ui.screens.BookingDetailScreen
import com.example.ui.screens.BookingReviewPaymentScreen
import com.example.ui.screens.BookingsScreen
import com.example.ui.screens.CustomerSecurityScreen
import com.example.ui.screens.EditProfileScreen
import com.example.ui.screens.ForgotPasswordScreen
import com.example.ui.screens.HomeSearchScreen
import com.example.ui.screens.LoginScreen
import com.example.ui.screens.MaintenanceBlockView
import com.example.ui.screens.NotificationsScreen
import com.example.ui.screens.OnboardingScreen
import com.example.ui.screens.OptionalUpdateDialog
import com.example.ui.screens.OtpVerificationScreen
import com.example.ui.screens.PassengersScreen
import com.example.ui.screens.PaymentProofScreen
import com.example.ui.screens.RegisterScreen
import com.example.ui.screens.ResetPasswordScreen
import com.example.ui.screens.SavedPassengersScreen
import com.example.ui.screens.SeatSelectionScreen
import com.example.ui.screens.SettingsScreen
import com.example.ui.screens.SplashScreen
import com.example.ui.screens.SupportHelpScreen
import com.example.ui.screens.TicketDetailScreen
import com.example.ui.screens.TicketsScreen
import com.example.ui.screens.TripDetailsScreen
import com.example.ui.screens.TripResultsScreen
import com.example.ui.theme.LocalRihlaSemanticColors
import com.example.ui.viewmodel.AccountSupportViewModel
import com.example.ui.viewmodel.AuthViewModel
import com.example.ui.viewmodel.BookingFlowViewModel
import com.example.ui.viewmodel.BookingsTicketsViewModel
import com.example.ui.viewmodel.RihlaAppViewModel
import com.example.ui.viewmodel.SavedPassengersViewModel
import com.example.ui.viewmodel.SessionState

object RihlaRoute {
    const val SPLASH = "splash"
    const val ONBOARDING = "onboarding"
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
    const val TICKETS = "tickets"
    const val TICKET_DETAIL = "ticket_detail/{ticketId}"

    const val ACCOUNT = "account"
    const val EDIT_PROFILE = "edit_profile"
    const val SETTINGS = "settings"
    const val CUSTOMER_SECURITY = "customer_security"
    const val SAVED_PASSENGERS = "saved_passengers"
    const val SUPPORT_HELP = "support_help"
    const val NOTIFICATIONS = "notifications"

    fun tripDetails(tripId: String): String = "trip_details/$tripId"
    fun bookingDetail(bookingId: String): String = "booking_detail/$bookingId"
    fun paymentProof(bookingId: String): String = "payment_proof/$bookingId"
    fun ticketDetail(ticketId: String): String = "ticket_detail/$ticketId"
}

@Composable
fun RihlaRootNav(
    container: AppContainer,
    appViewModel: RihlaAppViewModel,
) {
    val navController = rememberNavController()
    val context = LocalContext.current
    val authViewModel: AuthViewModel = viewModel(factory = AuthViewModel.Factory(container.repository))
    val bookingViewModel: BookingFlowViewModel = viewModel(factory = BookingFlowViewModel.Factory(container.repository))
    val bookingsTicketsViewModel: BookingsTicketsViewModel = viewModel(factory = BookingsTicketsViewModel.Factory(container.repository))
    val accountSupportViewModel: AccountSupportViewModel = viewModel(factory = AccountSupportViewModel.Factory(container.repository))
    val savedPassengersViewModel: SavedPassengersViewModel = viewModel(factory = SavedPassengersViewModel.Factory(container.repository))

    val language by appViewModel.language.collectAsStateWithLifecycle()
    val themeMode by appViewModel.themeMode.collectAsStateWithLifecycle()
    val sessionState by appViewModel.sessionState.collectAsStateWithLifecycle()
    val splashError by appViewModel.splashError.collectAsStateWithLifecycle()
    val sessionExpiredNotice by appViewModel.sessionExpiredMessage.collectAsStateWithLifecycle()
    val appStatus by appViewModel.appStatus.collectAsStateWithLifecycle()
    val appSettings by appViewModel.appSettings.collectAsStateWithLifecycle()
    val appVersion by appViewModel.appVersion.collectAsStateWithLifecycle()
    val onboardingSeen by appViewModel.onboardingSeen.collectAsStateWithLifecycle()
    val appSections by appViewModel.appSections.collectAsStateWithLifecycle()
    val homeElements by appViewModel.homeElements.collectAsStateWithLifecycle()
    val visualLayouts by appViewModel.visualLayouts.collectAsStateWithLifecycle()
    val optionalUpdateDismissed by appViewModel.optionalUpdateDismissed.collectAsStateWithLifecycle()
    val currentTimezone by appViewModel.currentTimezone.collectAsStateWithLifecycle()
    val availableTimezones by appViewModel.availableTimezones.collectAsStateWithLifecycle()
    val timezoneSaving by appViewModel.timezoneSaving.collectAsStateWithLifecycle()
    val timezoneMessage by appViewModel.timezoneMessage.collectAsStateWithLifecycle()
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
    val securityState by accountSupportViewModel.securityState.collectAsStateWithLifecycle()
    val supportState by accountSupportViewModel.supportState.collectAsStateWithLifecycle()
    val savedPassengersState by savedPassengersViewModel.uiState.collectAsStateWithLifecycle()

    val backStackEntry by navController.currentBackStackEntryAsState()
    val currentDestination = backStackEntry?.destination
    val primaryTabs = setOf(RihlaRoute.HOME_SEARCH, RihlaRoute.BOOKINGS, RihlaRoute.ACCOUNT)
    val showBottomBar = currentDestination?.route in primaryTabs
    val unreadNotificationsCount = notificationsState.items.count { !it.isRead }

    val lifecycleOwner = LocalLifecycleOwner.current
    DisposableEffect(lifecycleOwner) {
        val observer = LifecycleEventObserver { _, event ->
            if (event == Lifecycle.Event.ON_RESUME) {
                appViewModel.refreshRemoteConfigIfStale()
            }
        }
        lifecycleOwner.lifecycle.addObserver(observer)
        onDispose { lifecycleOwner.lifecycle.removeObserver(observer) }
    }

    LaunchedEffect(sessionState) {
        when (sessionState) {
            is SessionState.Authenticated -> bookingsTicketsViewModel.loadNotifications {}
            is SessionState.Guest -> bookingsTicketsViewModel.clearSessionData()
            is SessionState.Checking -> Unit
        }
    }

    LaunchedEffect(Unit) {
        accountSupportViewModel.loadCmsPages()
        accountSupportViewModel.loadCmsMenus()
    }

    val handleAuthSuccess: (com.example.domain.model.UserProfile?) -> Unit = { user ->
        appViewModel.onAuthenticated(user)
        val resumeRoute = appViewModel.consumePendingReturnRoute()
        if (!resumeRoute.isNullOrBlank()) {
            navController.navigate(resumeRoute) {
                popUpTo(RihlaRoute.LOGIN) { inclusive = true }
                launchSingleTop = true
            }
        } else {
            val hasHomeInBackStack = navController.currentBackStack.value.any {
                it.destination.route == RihlaRoute.HOME_SEARCH
            }
            navController.navigate(RihlaRoute.HOME_SEARCH) {
                if (hasHomeInBackStack) {
                    popUpTo(RihlaRoute.HOME_SEARCH) { inclusive = false }
                } else {
                    popUpTo(navController.graph.id) { inclusive = true }
                }
                launchSingleTop = true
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

    val openExternalUrl: (String) -> Unit = { rawUrl ->
        val trimmed = rawUrl.trim()
        val resolved = NetworkConfig.resolveLinkUrl(trimmed)
        if (resolved != null) {
            runCatching {
                val parsed = Uri.parse(resolved)
                val scheme = parsed.scheme?.lowercase()
                if (scheme == "http" || scheme == "https") {
                    context.startActivity(Intent(Intent.ACTION_VIEW, parsed))
                }
            }
        }
    }

    val navigateAuthenticatedRoute: (String) -> Unit = { route ->
        if (sessionState is SessionState.Authenticated) {
            navController.navigate(route)
        } else {
            appViewModel.setPendingReturnRoute(route)
            navController.navigate(RihlaRoute.LOGIN)
        }
    }

    val openSectionDestination: (String) -> Unit = { rawTarget ->
        when (val dest = AppSectionVisibilityHelper.resolveDestination(rawTarget)) {
            AppSectionDestination.Home -> navigatePrimaryTab(RihlaRoute.HOME_SEARCH)
            AppSectionDestination.Bookings -> navigatePrimaryTab(RihlaRoute.BOOKINGS)
            AppSectionDestination.Tickets -> navigateAuthenticatedRoute(RihlaRoute.TICKETS)
            AppSectionDestination.SavedPassengers -> navigateAuthenticatedRoute(RihlaRoute.SAVED_PASSENGERS)
            AppSectionDestination.Profile -> navigatePrimaryTab(RihlaRoute.ACCOUNT)
            AppSectionDestination.Security -> navigateAuthenticatedRoute(RihlaRoute.CUSTOMER_SECURITY)
            AppSectionDestination.Notifications -> navController.navigate(RihlaRoute.NOTIFICATIONS)
            is AppSectionDestination.Support -> {
                navController.navigate(RihlaRoute.SUPPORT_HELP)
                dest.cmsSlug?.let { slug -> accountSupportViewModel.openCmsPage(slug) }
            }
            null -> {
                if (NetworkConfig.resolveLinkUrl(rawTarget) != null) {
                    openExternalUrl(rawTarget)
                }
            }
        }
    }

    val isMaintenanceActive = (appStatus.maintenanceMode || appSettings.maintenanceMode) &&
        currentDestination?.route != RihlaRoute.SPLASH &&
        sessionState !is SessionState.Checking

    BackHandler(enabled = drawerState.isOpen) {
        drawerScope.launch { drawerState.close() }
    }

    Box(modifier = Modifier.fillMaxSize()) {
    ModalNavigationDrawer(
        drawerState = drawerState,
        gesturesEnabled = showBottomBar && !isMaintenanceActive,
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
                onNavigateAccount = { navigatePrimaryTab(RihlaRoute.ACCOUNT) },
                onOpenEditProfile = { navController.navigate(RihlaRoute.EDIT_PROFILE) },
                onOpenLogin = { navController.navigate(RihlaRoute.LOGIN) },
                onOpenRegister = { navController.navigate(RihlaRoute.REGISTER) },
                onSetThemeMode = appViewModel::setThemeMode,
                onSetLanguage = appViewModel::setLanguage,
                onLogout = appViewModel::logout,
                onNavigateSecurity = { navigateAuthenticatedRoute(RihlaRoute.CUSTOMER_SECURITY) },
                onNavigateSupport = { navController.navigate(RihlaRoute.SUPPORT_HELP) },
                onNavigateContact = { navController.navigate(RihlaRoute.SUPPORT_HELP) },
                onNavigateFaq = { slug ->
                    navController.navigate(RihlaRoute.SUPPORT_HELP)
                    accountSupportViewModel.openCmsPage(slug)
                },
                onNavigateAbout = { openSectionDestination("about") },
                onNavigateSavedPassengers = { navigateAuthenticatedRoute(RihlaRoute.SAVED_PASSENGERS) },
                onNavigateTickets = { navigateAuthenticatedRoute(RihlaRoute.TICKETS) },
                onNavigateSettings = { navController.navigate(RihlaRoute.SETTINGS) },
                appSettings = appSettings,
                appSections = appSections,
                homeElements = homeElements,
                cmsPages = supportState.cmsPages,
                cmsMenus = supportState.cmsMenus,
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
                    val allItems = listOf(
                        Triple(
                            RihlaRoute.HOME_SEARCH,
                            AppSectionVisibilityHelper.localizedNavLabel(appSections, stringResource(R.string.nav_home), isArabic, "home", "trips"),
                            Icons.Filled.DirectionsBus to Icons.Outlined.DirectionsBus,
                        ),
                        Triple(
                            RihlaRoute.BOOKINGS,
                            AppSectionVisibilityHelper.localizedNavLabel(appSections, stringResource(R.string.nav_bookings), isArabic, "bookings"),
                            Icons.Filled.ConfirmationNumber to Icons.Outlined.ConfirmationNumber,
                        ),
                        Triple(
                            RihlaRoute.ACCOUNT,
                            AppSectionVisibilityHelper.localizedNavLabel(appSections, stringResource(R.string.nav_account), isArabic, "profile", "account"),
                            Icons.Filled.Person to Icons.Outlined.Person,
                        ),
                    )
                    val items = allItems
                        .filter { (route, _, _) ->
                            when (route) {
                                RihlaRoute.HOME_SEARCH -> true
                                RihlaRoute.BOOKINGS -> AppSectionVisibilityHelper.isVisibleInNav(appSections, "bookings")
                                RihlaRoute.ACCOUNT -> AppSectionVisibilityHelper.isVisibleInNav(appSections, "profile", "account")
                                else -> true
                            }
                        }
                        .sortedBy { (route, _, _) ->
                            when (route) {
                                RihlaRoute.HOME_SEARCH -> AppSectionVisibilityHelper.navSortOrder(appSections, 10, "home", "trips")
                                RihlaRoute.BOOKINGS -> AppSectionVisibilityHelper.navSortOrder(appSections, 20, "bookings")
                                RihlaRoute.ACCOUNT -> AppSectionVisibilityHelper.navSortOrder(appSections, 30, "profile", "account")
                                else -> 99
                            }
                        }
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
                    appStatus = appStatus,
                    appSettings = appSettings,
                    appVersion = appVersion,
                    onboardingSeen = onboardingSeen,
                    onRetry = {
                        appViewModel.bootstrapSession()
                        bookingViewModel.refreshHomeData()
                    },
                    onOpenUpdateUrl = openExternalUrl,
                    onNavigateToOnboarding = {
                        navController.navigate(RihlaRoute.ONBOARDING) {
                            popUpTo(RihlaRoute.SPLASH) { inclusive = true }
                        }
                    },
                    onNavigateToHome = {
                        val dest = if (!appSettings.allowGuestBrowsing && sessionState is SessionState.Guest) {
                            RihlaRoute.LOGIN
                        } else {
                            RihlaRoute.HOME_SEARCH
                        }
                        navController.navigate(dest) {
                            popUpTo(RihlaRoute.SPLASH) { inclusive = true }
                        }
                    },
                )
            }

            composable(RihlaRoute.ONBOARDING) {
                OnboardingScreen(
                    appSettings = appSettings,
                    homeElements = homeElements,
                    isArabic = isArabic,
                    onFinish = {
                        appViewModel.markOnboardingSeen()
                        val dest = if (!appSettings.allowGuestBrowsing && sessionState is SessionState.Guest) {
                            RihlaRoute.LOGIN
                        } else {
                            RihlaRoute.HOME_SEARCH
                        }
                        navController.navigate(dest) {
                            popUpTo(RihlaRoute.ONBOARDING) { inclusive = true }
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
                    allowGuestBrowsing = appSettings.allowGuestBrowsing,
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
                            onFieldVerified = { updatedUser ->
                                if (updatedUser != null) {
                                    appViewModel.onAuthenticated(updatedUser)
                                } else {
                                    appViewModel.bootstrapSession()
                                }
                                navController.popBackStack()
                            },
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
                    onLoadPolicy = authViewModel::loadRegistrationSettings,
                )
            }

            composable(RihlaRoute.HOME_SEARCH) {
                val upcomingBookings = bookingsState.bookings.filter {
                    it.status != BookingStatus.CANCELLED &&
                        it.status != BookingStatus.REJECTED &&
                        it.status != BookingStatus.COMPLETED &&
                        it.status != BookingStatus.EXPIRED
                }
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
                        bookingViewModel.loadTripDetail(trip.id, preloadedSummary = trip)
                        navController.navigate(RihlaRoute.tripDetails(trip.id))
                    },
                    onSelectOrigin = bookingViewModel::selectOriginCity,
                    onSelectDestination = bookingViewModel::selectDestinationCity,
                    onSwapCities = bookingViewModel::swapCities,
                    onSelectDate = bookingViewModel::selectTravelDate,
                    onSetPassengersCount = bookingViewModel::setPassengersCount,
                    onReloadCities = bookingViewModel::loadCities,
                    onReloadUpcomingTrips = { bookingViewModel.loadUpcomingTrips() },
                    onSearchTrips = {
                        bookingViewModel.searchTrips(isArabic) {
                            navController.navigate(RihlaRoute.TRIP_RESULTS)
                        }
                    },
                    onOpenNotifications = { navController.navigate(RihlaRoute.NOTIFICATIONS) },
                    onOpenLogin = { navController.navigate(RihlaRoute.LOGIN) },
                    onOpenDrawer = { drawerScope.launch { drawerState.open() } },
                    unreadNotificationsCount = unreadNotificationsCount,
                    appSettings = appSettings,
                    appSections = appSections,
                    homeElements = homeElements,
                    visualLayout = visualLayouts["home"],
                    onOpenSection = { key ->
                        if (AppSectionVisibilityHelper.canonicalKey(key) !in setOf("home", "trips")) {
                            openSectionDestination(key)
                        }
                    },
                    onOpenExternalUrl = { rawLink ->
                        val dest = AppSectionVisibilityHelper.resolveDestination(rawLink)
                        if (dest != null) {
                            openSectionDestination(rawLink)
                        } else {
                            openExternalUrl(rawLink)
                        }
                    },
                )
                if (appVersion.isOptional && !optionalUpdateDismissed) {
                    OptionalUpdateDialog(
                        versionInfo = appVersion,
                        isArabic = isArabic,
                        fallbackUpdateUrl = appSettings.playStoreUrl,
                        onUpdateClick = {
                            val target = appVersion.updateUrl?.takeIf { it.isNotBlank() } ?: appSettings.playStoreUrl
                            target?.let(openExternalUrl)
                            appViewModel.dismissOptionalUpdate()
                        },
                        onDismiss = appViewModel::dismissOptionalUpdate,
                    )
                }
            }

            composable(RihlaRoute.TRIP_RESULTS) {
                TripResultsScreen(
                    state = bookingFlowState,
                    isArabic = isArabic,
                    onRetry = bookingViewModel::executeSearch,
                    onEditSearch = { navController.popBackStack() },
                    onUpdateSortFilter = bookingViewModel::updateSortAndFilter,
                    onSelectTrip = { trip ->
                        bookingViewModel.loadTripDetail(trip.id, preloadedSummary = trip)
                        navController.navigate(RihlaRoute.tripDetails(trip.id))
                    },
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
                        bookingViewModel.preparePassengerForms(
                            isAuthenticated = sessionState is SessionState.Authenticated,
                        )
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
                    onApplySavedPassenger = bookingViewModel::applySavedPassenger,
                    onUploadPassportDocument = { idx, bytes, name, mime ->
                        bookingViewModel.uploadPassengerPassportDoc(
                            index = idx,
                            bytes = bytes,
                            fileName = name,
                            mimeType = mime,
                            isArabic = isArabic,
                            onSessionExpired = handleSessionExpired,
                        )
                    },
                    onRetryPassengerFields = {
                        bookingViewModel.retryPassengerFields(
                            isAuthenticated = sessionState is SessionState.Authenticated,
                        )
                    },
                    appSettings = appSettings,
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
                    onApplySavedPassenger = bookingViewModel::applySavedPassenger,
                    onUploadPassportDocument = { idx, bytes, name, mime ->
                        bookingViewModel.uploadPassengerPassportDoc(
                            index = idx,
                            bytes = bytes,
                            fileName = name,
                            mimeType = mime,
                            isArabic = isArabic,
                            onSessionExpired = handleSessionExpired,
                        )
                    },
                    onRetryPassengerFields = {
                        bookingViewModel.retryPassengerFields(
                            isAuthenticated = sessionState is SessionState.Authenticated,
                        )
                    },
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
                    onVerifyTimeoutBooking = {
                        bookingViewModel.verifyBookingAfterTimeout(
                            isArabic = isArabic,
                            onSessionExpired = handleSessionExpired,
                        )
                    },
                    onStartHostedPayment = { bId ->
                        bookingViewModel.startHostedPayment(
                            bookingId = bId,
                            onCheckoutUrlReady = { url ->
                                runCatching {
                                    context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
                                }
                            },
                            onSessionExpired = handleSessionExpired,
                        )
                    },
                    onRefreshPaymentAttempt = { attemptId, bId ->
                        bookingViewModel.refreshHostedPaymentAttempt(
                            attemptId = attemptId,
                            bookingId = bId,
                            isArabic = isArabic,
                            onSessionExpired = handleSessionExpired,
                        )
                    },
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
                    onStartHostedPayment = { bId ->
                        bookingViewModel.startHostedPayment(
                            bookingId = bId,
                            onCheckoutUrlReady = { url ->
                                runCatching {
                                    context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
                                }
                            },
                            onSessionExpired = handleSessionExpired,
                        )
                    },
                    onRefreshPaymentAttempt = { attemptId, bId ->
                        bookingViewModel.refreshHostedPaymentAttempt(
                            attemptId = attemptId,
                            bookingId = bId,
                            isArabic = isArabic,
                            onSessionExpired = handleSessionExpired,
                        )
                    },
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
                    onSubmitReview = { id, rating, comment ->
                        bookingsTicketsViewModel.submitReview(id, rating, comment, isArabic, handleSessionExpired)
                    },
                    onSubmitBookingRequest = { id, reqType, reason ->
                        bookingsTicketsViewModel.submitBookingRequest(id, reqType, reason, isArabic, handleSessionExpired)
                    },
                    onVerifyTicketQr = { qrToken ->
                        bookingsTicketsViewModel.verifyTicketByQr(qrToken)
                    },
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
                    onOpenSecurity = { navigateAuthenticatedRoute(RihlaRoute.CUSTOMER_SECURITY) },
                    onOpenSupport = { navController.navigate(RihlaRoute.SUPPORT_HELP) },
                    unreadNotificationsCount = unreadNotificationsCount,
                    onOpenSavedPassengers = { navigateAuthenticatedRoute(RihlaRoute.SAVED_PASSENGERS) },
                    onOpenTickets = { navigateAuthenticatedRoute(RihlaRoute.TICKETS) },
                    currentTimezone = currentTimezone,
                    availableTimezones = availableTimezones,
                    isSavingTimezone = timezoneSaving,
                    timezoneMessage = timezoneMessage,
                    onLoadTimezones = appViewModel::loadTimezones,
                    onUpdateTimezone = { tz -> appViewModel.updateTimezone(tz, isArabic) },
                )
            }

            composable(RihlaRoute.CUSTOMER_SECURITY) {
                CustomerSecurityScreen(
                    securityState = securityState,
                    currentUser = (sessionState as? SessionState.Authenticated)?.user,
                    isArabic = isArabic,
                    onLoadAll = { accountSupportViewModel.loadSecurityOverview(handleSessionExpired) },
                    onUpdateCustomerProfile = accountSupportViewModel::updateCustomerProfileDraft,
                    onSaveCustomerProfile = {
                        accountSupportViewModel.saveCustomerProfile(isArabic, handleSessionExpired)
                    },
                    onRevokeSession = { sessionId ->
                        accountSupportViewModel.revokeSession(sessionId, isArabic, handleSessionExpired)
                    },
                    onRevokeOtherSessions = {
                        accountSupportViewModel.revokeOtherSessions(isArabic, handleSessionExpired)
                    },
                    onRequestFieldVerification = { field, value ->
                        authViewModel.requestFieldVerification(
                            field = field,
                            value = value,
                            channel = if (field == "email") "email" else null,
                            onChallengeReady = { navController.navigate(RihlaRoute.OTP_VERIFICATION) },
                            onError = {},
                        )
                    },
                    onBack = { navController.popBackStack() },
                    onTrustCurrentDevice = {
                        accountSupportViewModel.trustCurrentDevice(isArabic, handleSessionExpired)
                    },
                    onUntrustDevice = { deviceId ->
                        accountSupportViewModel.untrustDevice(deviceId, isArabic, handleSessionExpired)
                    },
                )
            }

            composable(RihlaRoute.SAVED_PASSENGERS) {
                SavedPassengersScreen(
                    state = savedPassengersState,
                    isArabic = isArabic,
                    onLoadAll = { savedPassengersViewModel.loadAll(handleSessionExpired) },
                    onOpenAdd = savedPassengersViewModel::openAddEditor,
                    onOpenEdit = savedPassengersViewModel::openEditEditor,
                    onCloseEditor = savedPassengersViewModel::closeEditor,
                    onUpdateEditor = savedPassengersViewModel::updateEditor,
                    onSaveEditor = { savedPassengersViewModel.saveEditor(isArabic, handleSessionExpired) },
                    onDeletePassenger = { id ->
                        savedPassengersViewModel.deletePassenger(id, isArabic, handleSessionExpired)
                    },
                    onUploadPassportDocument = { bytes, name, mime ->
                        savedPassengersViewModel.uploadPassportDocument(
                            bytes = bytes,
                            fileName = name,
                            mimeType = mime,
                            isArabic = isArabic,
                            onSessionExpired = handleSessionExpired,
                        )
                    },
                    onBack = { navController.popBackStack() },
                )
            }

            composable(RihlaRoute.TICKETS) {
                TicketsScreen(
                    state = bookingsState,
                    isArabic = isArabic,
                    onLoadTickets = { status, bFrom, bTo, tFrom, tTo ->
                        bookingsTicketsViewModel.loadFilteredTickets(
                            status = status,
                            bookingDateFrom = bFrom,
                            bookingDateTo = bTo,
                            travelDateFrom = tFrom,
                            travelDateTo = tTo,
                            onSessionExpired = handleSessionExpired,
                        )
                    },
                    onOpenTicketDetail = { ticketId ->
                        navController.navigate(RihlaRoute.ticketDetail(ticketId))
                    },
                    onBack = { navController.popBackStack() },
                )
            }

            composable(
                route = RihlaRoute.TICKET_DETAIL,
                arguments = listOf(navArgument("ticketId") { type = NavType.StringType }),
            ) { backStack ->
                val ticketId = backStack.arguments?.getString("ticketId").orEmpty()
                TicketDetailScreen(
                    ticketId = ticketId,
                    state = bookingsState,
                    isArabic = isArabic,
                    onLoadTicket = { id ->
                        bookingsTicketsViewModel.loadTicketDetailById(id, handleSessionExpired)
                    },
                    onVerifyQr = bookingsTicketsViewModel::verifyTicketByQr,
                    onBack = { navController.popBackStack() },
                )
            }

            composable(RihlaRoute.SUPPORT_HELP) {
                SupportHelpScreen(
                    supportState = supportState,
                    currentUser = (sessionState as? SessionState.Authenticated)?.user,
                    isArabic = isArabic,
                    onLoadSupport = accountSupportViewModel::loadSupportOverview,
                    onOpenCmsPage = accountSupportViewModel::openCmsPage,
                    onCloseCmsPage = accountSupportViewModel::closeCmsPage,
                    onSendMessage = { name, email, phone, subject, message ->
                        accountSupportViewModel.sendContactMessage(
                            name = name,
                            email = email,
                            phone = phone,
                            subject = subject,
                            message = message,
                            isArabic = isArabic,
                        )
                    },
                    onBack = { navController.popBackStack() },
                    appSettings = appSettings,
                    onOpenUrl = openExternalUrl,
                )
            }

            composable(RihlaRoute.SETTINGS) {
                SettingsScreen(
                    sessionState = sessionState,
                    language = language,
                    themeMode = themeMode,
                    currentTimezone = currentTimezone,
                    availableTimezones = availableTimezones,
                    isSavingTimezone = timezoneSaving,
                    timezoneMessage = timezoneMessage,
                    onSetThemeMode = appViewModel::setThemeMode,
                    onSetLanguage = appViewModel::setLanguage,
                    onLoadTimezones = appViewModel::loadTimezones,
                    onUpdateTimezone = { tz -> appViewModel.updateTimezone(tz, isArabic) },
                    onOpenEditProfile = { navController.navigate(RihlaRoute.EDIT_PROFILE) },
                    onOpenLogin = { navController.navigate(RihlaRoute.LOGIN) },
                    onBack = { navController.popBackStack() },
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
                    onStagePhoto = { bytes, name, mime ->
                        authViewModel.stageProfilePhoto(bytes, name, mime, isArabic)
                    },
                    onClearPendingPhoto = authViewModel::clearPendingProfilePhoto,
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
        }
        }
    }

    if (isMaintenanceActive) {
        Box(
            modifier = Modifier
                .fillMaxSize()
                .background(MaterialTheme.colorScheme.background.copy(alpha = 0.96f))
                .systemBarsPadding()
                .padding(24.dp),
            contentAlignment = Alignment.Center,
        ) {
            Box(modifier = Modifier.widthIn(max = 480.dp)) {
                MaintenanceBlockView(
                    appName = appStatus.appName.ifBlank { appSettings.appName },
                    message = appStatus.maintenanceMessage.ifBlank { appSettings.maintenanceMessage },
                    isArabic = isArabic,
                    onRetry = { appViewModel.bootstrapSession() },
                )
            }
        }
    }
    }
}
