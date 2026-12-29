package com.aistudio.rihla.v2k9mx.ui.screens

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.ConfirmationNumber
import androidx.compose.material.icons.filled.DirectionsBus
import androidx.compose.material.icons.filled.Notifications
import androidx.compose.material.icons.filled.Refresh
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import com.aistudio.rihla.v2k9mx.R
import com.aistudio.rihla.v2k9mx.ui.HayyaUiState
import com.aistudio.rihla.v2k9mx.ui.theme.BrandBlue
import com.aistudio.rihla.v2k9mx.ui.theme.BrandNavy
import com.aistudio.rihla.v2k9mx.ui.theme.BrandSkyTint
import com.aistudio.rihla.v2k9mx.ui.theme.LightBorder

@Composable
fun TripResultsScreen(
    state: HayyaUiState,
    onBack: () -> Unit,
    onRetry: () -> Unit,
    modifier: Modifier = Modifier
) {
    BackHandler(onBack = onBack)

    Column(
        modifier = modifier
            .fillMaxSize()
            .background(MaterialTheme.colorScheme.background)
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 8.dp, vertical = 8.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            IconButton(
                onClick = onBack,
                modifier = Modifier.testTag("trip_results_back_button")
            ) {
                Icon(
                    imageVector = Icons.AutoMirrored.Filled.ArrowBack,
                    contentDescription = stringResource(R.string.cd_back),
                    tint = BrandNavy
                )
            }
            Column(modifier = Modifier.weight(1f)) {
                Text(
                    text = if (state.originCity != null && state.destinationCity != null) {
                        "${state.originCity.displayName} ← ${state.destinationCity.displayName}"
                    } else {
                        "الرحلات المتاحة"
                    },
                    style = MaterialTheme.typography.titleLarge,
                    color = BrandNavy
                )
                Text(
                    text = "${state.travelDate} • ${state.passengerCount} راكب",
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
            }
            IconButton(
                onClick = onRetry,
                modifier = Modifier.testTag("trip_results_refresh_button")
            ) {
                Icon(
                    imageVector = Icons.Filled.Refresh,
                    contentDescription = stringResource(R.string.retry),
                    tint = BrandBlue
                )
            }
        }

        when {
            state.isSearchingTrips -> Box(
                modifier = Modifier.fillMaxSize(),
                contentAlignment = Alignment.Center
            ) {
                CircularProgressIndicator(color = BrandNavy)
            }
            state.tripsError != null -> CenterStatusCard(
                icon = Icons.Filled.DirectionsBus,
                title = "تعذّر جلب الرحلات",
                subtitle = state.tripsError,
                buttonLabel = stringResource(R.string.retry),
                onAction = onRetry,
                testTag = "trip_results_retry_button"
            )
            state.searchResults.isEmpty() -> CenterStatusCard(
                icon = Icons.Filled.DirectionsBus,
                title = "لا توجد رحلات مطابقة",
                subtitle = "جرّب تاريخًا آخر أو مدينة أخرى للعثور على رحلات متاحة.",
                buttonLabel = "تعديل البحث",
                onAction = onBack,
                testTag = "trip_results_modify_button"
            )
            else -> LazyColumn(
                contentPadding = PaddingValues(start = 16.dp, end = 16.dp, top = 8.dp, bottom = 112.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                items(state.searchResults, key = { it.id }) { trip ->
                    TripCardItem(trip = trip)
                }
            }
        }
    }
}

@Composable
fun BookingsScreen(
    state: HayyaUiState,
    onGoToAccount: () -> Unit,
    onRefresh: () -> Unit,
    modifier: Modifier = Modifier
) {
    Column(
        modifier = modifier
            .fillMaxSize()
            .background(MaterialTheme.colorScheme.background)
            .padding(horizontal = 16.dp)
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(vertical = 12.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Text(
                text = stringResource(R.string.nav_bookings),
                style = MaterialTheme.typography.headlineSmall,
                color = BrandNavy,
                fontWeight = FontWeight.ExtraBold
            )
            if (state.currentUser != null) {
                IconButton(
                    onClick = onRefresh,
                    modifier = Modifier.testTag("bookings_refresh_button")
                ) {
                    Icon(
                        imageVector = Icons.Filled.Refresh,
                        contentDescription = stringResource(R.string.retry),
                        tint = BrandBlue
                    )
                }
            }
        }

        when {
            state.currentUser == null -> CenterStatusCard(
                icon = Icons.Filled.ConfirmationNumber,
                title = "سجّل الدخول لعرض حجوزاتك",
                subtitle = "تابع تذاكرك وحالة الحجوزات الحالية والسابقة فور تسجيل الدخول.",
                buttonLabel = stringResource(R.string.login_title),
                onAction = onGoToAccount,
                testTag = "bookings_login_button"
            )
            state.isLoadingBookings -> Box(
                modifier = Modifier.fillMaxSize(),
                contentAlignment = Alignment.Center
            ) {
                CircularProgressIndicator(color = BrandNavy)
            }
            state.bookingsError != null -> CenterStatusCard(
                icon = Icons.Filled.ConfirmationNumber,
                title = "تعذّر تحميل الحجوزات",
                subtitle = state.bookingsError,
                buttonLabel = stringResource(R.string.retry),
                onAction = onRefresh,
                testTag = "bookings_retry_button"
            )
            state.bookings.isEmpty() -> CenterStatusCard(
                icon = Icons.Filled.ConfirmationNumber,
                title = "لا توجد حجوزات بعد",
                subtitle = "ابحث عن رحلتك القادمة من الصفحة الرئيسية وابدأ الحجز.",
                buttonLabel = stringResource(R.string.retry),
                onAction = onRefresh,
                testTag = "bookings_empty_refresh_button"
            )
            else -> LazyColumn(
                contentPadding = PaddingValues(bottom = 112.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                items(state.bookings, key = { it.id }) { booking ->
                    Surface(
                        shape = RoundedCornerShape(20.dp),
                        color = MaterialTheme.colorScheme.surface,
                        border = BorderStroke(1.dp, LightBorder),
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Column(
                            modifier = Modifier.padding(14.dp),
                            verticalArrangement = Arrangement.spacedBy(6.dp)
                        ) {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween
                            ) {
                                Text(
                                    text = booking.bookingCode,
                                    style = MaterialTheme.typography.titleMedium,
                                    color = BrandNavy,
                                    fontWeight = FontWeight.Bold
                                )
                                Surface(shape = RoundedCornerShape(10.dp), color = BrandSkyTint) {
                                    Text(
                                        text = booking.status,
                                        style = MaterialTheme.typography.labelSmall,
                                        color = BrandBlue,
                                        modifier = Modifier.padding(horizontal = 8.dp, vertical = 4.dp)
                                    )
                                }
                            }
                            Text(
                                text = "${booking.originCity} ← ${booking.destinationCity}",
                                style = MaterialTheme.typography.bodyLarge,
                                color = BrandNavy
                            )
                            Text(
                                text = "${booking.travelDate} • ${booking.departureTime} • ${booking.totalAmount} ${booking.currency}",
                                style = MaterialTheme.typography.bodyMedium,
                                color = MaterialTheme.colorScheme.onSurfaceVariant
                            )
                        }
                    }
                }
            }
        }
    }
}

@Composable
fun NotificationsScreen(
    state: HayyaUiState,
    onBack: () -> Unit,
    onGoToAccount: () -> Unit,
    modifier: Modifier = Modifier
) {
    BackHandler(onBack = onBack)

    Column(
        modifier = modifier
            .fillMaxSize()
            .background(MaterialTheme.colorScheme.background)
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 8.dp, vertical = 8.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            IconButton(
                onClick = onBack,
                modifier = Modifier.testTag("notifications_back_button")
            ) {
                Icon(
                    imageVector = Icons.AutoMirrored.Filled.ArrowBack,
                    contentDescription = stringResource(R.string.cd_back),
                    tint = BrandNavy
                )
            }
            Text(
                text = stringResource(R.string.cd_notifications),
                style = MaterialTheme.typography.titleLarge,
                color = BrandNavy
            )
        }

        if (state.currentUser == null) {
            CenterStatusCard(
                icon = Icons.Filled.Notifications,
                title = "سجّل الدخول لعرض الإشعارات",
                subtitle = "ستصلك هنا تنبيهات الحجوزات وتحديثات الرحلات.",
                buttonLabel = stringResource(R.string.login_title),
                onAction = onGoToAccount,
                testTag = "notifications_login_button"
            )
        } else if (state.notifications.isEmpty()) {
            CenterStatusCard(
                icon = Icons.Filled.Notifications,
                title = "لا توجد إشعارات حاليًا",
                subtitle = "كل جديد حول رحلاتك وحجوزاتك سيظهر هنا.",
                buttonLabel = "عودة",
                onAction = onBack,
                testTag = "notifications_empty_back_button"
            )
        } else {
            LazyColumn(
                contentPadding = PaddingValues(16.dp),
                verticalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                items(state.notifications, key = { it.id }) { n ->
                    Surface(
                        shape = RoundedCornerShape(16.dp),
                        color = if (n.isRead) MaterialTheme.colorScheme.surface else BrandSkyTint,
                        border = BorderStroke(1.dp, LightBorder),
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Column(
                            modifier = Modifier.padding(14.dp),
                            verticalArrangement = Arrangement.spacedBy(4.dp)
                        ) {
                            Text(n.title, style = MaterialTheme.typography.titleMedium, color = BrandNavy)
                            Text(n.message, style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun CenterStatusCard(
    icon: androidx.compose.ui.graphics.vector.ImageVector,
    title: String,
    subtitle: String,
    buttonLabel: String,
    onAction: () -> Unit,
    testTag: String
) {
    Box(
        modifier = Modifier
            .fillMaxSize()
            .padding(24.dp),
        contentAlignment = Alignment.Center
    ) {
        Surface(
            shape = RoundedCornerShape(24.dp),
            color = MaterialTheme.colorScheme.surface,
            border = BorderStroke(1.dp, LightBorder),
            modifier = Modifier.fillMaxWidth()
        ) {
            Column(
                modifier = Modifier.padding(24.dp),
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                Icon(
                    imageVector = icon,
                    contentDescription = null,
                    tint = BrandBlue,
                    modifier = Modifier.size(48.dp)
                )
                Text(
                    text = title,
                    style = MaterialTheme.typography.titleLarge,
                    color = BrandNavy,
                    textAlign = TextAlign.Center
                )
                Text(
                    text = subtitle,
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    textAlign = TextAlign.Center
                )
                Spacer(Modifier.height(4.dp))
                Button(
                    onClick = onAction,
                    shape = RoundedCornerShape(16.dp),
                    colors = ButtonDefaults.buttonColors(containerColor = BrandNavy),
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(50.dp)
                        .testTag(testTag)
                ) {
                    Text(buttonLabel, color = androidx.compose.ui.graphics.Color.White)
                }
            }
        }
    }
}
