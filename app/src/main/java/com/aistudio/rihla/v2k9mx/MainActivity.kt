package com.aistudio.rihla.v2k9mx

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.ConfirmationNumber
import androidx.compose.material.icons.filled.Home
import androidx.compose.material.icons.filled.Person
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Snackbar
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import com.aistudio.rihla.v2k9mx.ui.BottomTab
import com.aistudio.rihla.v2k9mx.ui.MainViewModel
import com.aistudio.rihla.v2k9mx.ui.screens.AccountScreen
import com.aistudio.rihla.v2k9mx.ui.screens.BookingsScreen
import com.aistudio.rihla.v2k9mx.ui.screens.HomeScreen
import com.aistudio.rihla.v2k9mx.ui.screens.NotificationsScreen
import com.aistudio.rihla.v2k9mx.ui.screens.TripResultsScreen
import com.aistudio.rihla.v2k9mx.ui.theme.BrandBlue
import com.aistudio.rihla.v2k9mx.ui.theme.BrandNavy
import com.aistudio.rihla.v2k9mx.ui.theme.BrandSkyTint
import com.aistudio.rihla.v2k9mx.ui.theme.HayyaNsafferTheme

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent {
            CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Rtl) {
                HayyaNsafferTheme {
                    HayyaAppRoot()
                }
            }
        }
    }
}

@Composable
private fun HayyaAppRoot(vm: MainViewModel = viewModel()) {
    val state by vm.uiState.collectAsStateWithLifecycle()
    val snackbarHostState = remember { SnackbarHostState() }

    LaunchedEffect(state.feedbackMessage) {
        val msg = state.feedbackMessage ?: return@LaunchedEffect
        snackbarHostState.showSnackbar(msg)
        vm.clearFeedback()
    }

    Box(modifier = Modifier.fillMaxSize()) {
        Scaffold(
            contentWindowInsets = WindowInsets.safeDrawing,
            containerColor = MaterialTheme.colorScheme.background,
            snackbarHost = {
                SnackbarHost(
                    hostState = snackbarHostState,
                    modifier = Modifier.padding(bottom = 86.dp)
                ) { data ->
                    Snackbar(
                        snackbarData = data,
                        containerColor = if (state.isFeedbackError) MaterialTheme.colorScheme.error else BrandNavy,
                        contentColor = Color.White,
                        shape = RoundedCornerShape(14.dp)
                    )
                }
            }
        ) { innerPadding ->
            val contentModifier = Modifier.padding(innerPadding)
            when {
                state.showingNotifications -> NotificationsScreen(
                    state = state,
                    onBack = { vm.openNotifications(false) },
                    onGoToAccount = { vm.selectTab(BottomTab.ACCOUNT) },
                    modifier = contentModifier
                )
                state.showingTripResults -> TripResultsScreen(
                    state = state,
                    onBack = vm::closeTripResults,
                    onRetry = vm::searchTrips,
                    modifier = contentModifier
                )
                else -> when (state.activeTab) {
                    BottomTab.HOME -> HomeScreen(
                        state = state,
                        onOriginSelected = vm::setOriginCity,
                        onDestinationSelected = vm::setDestinationCity,
                        onSwapCities = vm::swapCities,
                        onBusTypeSelected = vm::setBusType,
                        onPassengerCountChanged = vm::setPassengerCount,
                        onDateSelected = vm::setTravelDate,
                        onSearchClick = vm::searchTrips,
                        onNotificationsClick = { vm.openNotifications(true) },
                        onMenuClick = { vm.selectTab(BottomTab.ACCOUNT) },
                        onRefresh = vm::refreshAll,
                        modifier = contentModifier
                    )
                    BottomTab.BOOKINGS -> BookingsScreen(
                        state = state,
                        onGoToAccount = { vm.selectTab(BottomTab.ACCOUNT) },
                        onRefresh = vm::loadBookings,
                        modifier = contentModifier
                    )
                    BottomTab.ACCOUNT -> AccountScreen(
                        state = state,
                        onLogin = vm::login,
                        onVerifyLoginOtp = vm::verifyLoginOtp,
                        onCancelLoginOtp = vm::cancelLoginOtp,
                        onOpenRegister = vm::openRegisterFlow,
                        onRegisterBack = vm::registerBackStep,
                        onSelectRegisterMethod = vm::selectRegisterMethod,
                        onSubmitRegisterIdentity = vm::submitRegisterIdentity,
                        onVerifyRegisterOtp = vm::verifyRegisterOtp,
                        onCompleteRegistration = vm::completeRegistration,
                        onRefreshAuthConfig = vm::refreshAuthConfig,
                        onLogout = vm::logout,
                        modifier = contentModifier
                    )
                }
            }
        }

        if (!state.showingNotifications && !state.showingRegisterFlow) {
            FloatingBottomDock(
                activeTab = state.activeTab,
                onSelectTab = vm::selectTab,
                modifier = Modifier
                    .align(Alignment.BottomCenter)
                    .navigationBarsPadding()
                    .padding(horizontal = 20.dp, vertical = 12.dp)
            )
        }
    }
}

@Composable
private fun FloatingBottomDock(
    activeTab: BottomTab,
    onSelectTab: (BottomTab) -> Unit,
    modifier: Modifier = Modifier
) {
    Surface(
        shape = RoundedCornerShape(999.dp),
        color = Color.White.copy(alpha = 0.96f),
        border = BorderStroke(1.dp, Color(0xFFE4EEF8)),
        modifier = modifier
            .fillMaxWidth()
            .height(68.dp)
            .shadow(14.dp, RoundedCornerShape(999.dp), spotColor = BrandNavy.copy(alpha = 0.14f))
    ) {
        Row(
            modifier = Modifier
                .fillMaxSize()
                .padding(horizontal = 8.dp, vertical = 6.dp),
            horizontalArrangement = Arrangement.SpaceEvenly,
            verticalAlignment = Alignment.CenterVertically
        ) {
            DockItem(
                label = stringResource(R.string.nav_home),
                icon = Icons.Filled.Home,
                selected = activeTab == BottomTab.HOME,
                onClick = { onSelectTab(BottomTab.HOME) },
                testTag = "nav_home_tab",
                modifier = Modifier.weight(1f)
            )
            DockItem(
                label = stringResource(R.string.nav_bookings),
                icon = Icons.Filled.ConfirmationNumber,
                selected = activeTab == BottomTab.BOOKINGS,
                onClick = { onSelectTab(BottomTab.BOOKINGS) },
                testTag = "nav_bookings_tab",
                modifier = Modifier.weight(1f)
            )
            DockItem(
                label = stringResource(R.string.nav_account),
                icon = Icons.Filled.Person,
                selected = activeTab == BottomTab.ACCOUNT,
                onClick = { onSelectTab(BottomTab.ACCOUNT) },
                testTag = "nav_account_tab",
                modifier = Modifier.weight(1f)
            )
        }
    }
}

@Composable
private fun DockItem(
    label: String,
    icon: ImageVector,
    selected: Boolean,
    onClick: () -> Unit,
    testTag: String,
    modifier: Modifier = Modifier
) {
    Box(
        modifier = modifier
            .height(54.dp)
            .clip(RoundedCornerShape(999.dp))
            .background(if (selected) BrandSkyTint else Color.Transparent)
            .clickable(onClick = onClick)
            .testTag(testTag),
        contentAlignment = Alignment.Center
    ) {
        Column(
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.Center
        ) {
            Icon(
                imageVector = icon,
                contentDescription = label,
                tint = if (selected) BrandBlue else Color(0xFF475569),
                modifier = Modifier.size(22.dp)
            )
            Text(
                text = label,
                style = MaterialTheme.typography.labelSmall,
                color = if (selected) BrandBlue else Color(0xFF1E293B),
                fontWeight = if (selected) FontWeight.Bold else FontWeight.Medium
            )
        }
    }
}
