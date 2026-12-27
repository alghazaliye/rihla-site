package com.example.ui.screens

import com.example.core.validation.SeatLayoutCalculator

import android.content.Intent
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Check
import androidx.compose.material.icons.filled.ConfirmationNumber
import androidx.compose.material.icons.filled.ContentCopy
import androidx.compose.material.icons.filled.DirectionsBus
import androidx.compose.material.icons.filled.EventAvailable
import androidx.compose.material.icons.filled.History
import androidx.compose.material.icons.filled.Menu
import androidx.compose.material.icons.filled.QrCode2
import androidx.compose.material.icons.filled.Refresh
import androidx.compose.material.icons.filled.Schedule
import androidx.compose.material.icons.filled.Share
import androidx.compose.material.icons.filled.Star
import androidx.compose.material.icons.filled.VerifiedUser
import androidx.compose.material.icons.outlined.StarOutline
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.FilterChip
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.minimumInteractiveComponentSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalClipboardManager
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import coil.compose.AsyncImage
import com.example.R
import com.example.domain.model.BackendConfigStatus
import com.example.domain.model.BookingFormatters
import com.example.domain.model.BookingRecord
import com.example.domain.model.BookingStatus
import com.example.domain.model.TicketRecord
import com.example.ui.components.BackendStatusNoticeBanner
import com.example.ui.components.BookingStatusChip
import com.example.ui.components.EmptyStateCard
import com.example.ui.components.InlineErrorBanner
import com.example.ui.components.LoadingSkeletonList
import com.example.ui.components.NetworkErrorState
import com.example.ui.components.QrCodeGenerator
import com.example.ui.components.RihlaPrimaryButton
import com.example.ui.components.RihlaTopAppBar
import com.example.ui.theme.LocalRihlaSemanticColors
import com.example.ui.viewmodel.BookingFilterTab
import com.example.ui.viewmodel.BookingsPartition
import com.example.ui.viewmodel.BookingsUiState
import com.example.ui.viewmodel.SessionState
import kotlinx.coroutines.delay

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun BookingsScreen(
    state: BookingsUiState,
    sessionState: SessionState,
    backendStatus: BackendConfigStatus,
    isArabic: Boolean,
    contentPadding: PaddingValues,
    onLoadBookings: () -> Unit,
    onOpenBookingDetail: (String) -> Unit,
    onOpenLogin: () -> Unit,
    onNavigateToSearch: () -> Unit,
    onOpenDrawer: () -> Unit = {},
) {
    var selectedTab by remember { mutableStateOf(BookingFilterTab.ALL) }
    val partitioned = remember(state.bookings) { BookingsPartition.partition(state.bookings) }

    LaunchedEffect(sessionState) {
        if (sessionState is SessionState.Authenticated) {
            onLoadBookings()
        }
    }

    Box(
        modifier = Modifier
            .fillMaxSize()
            .padding(contentPadding)
            .statusBarsPadding(),
        contentAlignment = Alignment.TopCenter,
    ) {
        Column(
            modifier = Modifier
                .widthIn(max = 640.dp)
                .fillMaxSize()
                .padding(horizontal = 16.dp, vertical = 12.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(4.dp),
                ) {
                    IconButton(
                        onClick = onOpenDrawer,
                        modifier = Modifier
                            .minimumInteractiveComponentSize()
                            .testTag("bookings_drawer_button"),
                    ) {
                        Icon(
                            imageVector = Icons.Filled.Menu,
                            contentDescription = stringResource(R.string.cd_menu),
                        )
                    }
                    Text(
                        text = stringResource(R.string.bookings_title),
                        style = MaterialTheme.typography.headlineSmall,
                        fontWeight = FontWeight.Bold,
                    )
                }
                if (sessionState is SessionState.Authenticated) {
                    OutlinedButton(
                        onClick = onLoadBookings,
                        modifier = Modifier
                            .minimumInteractiveComponentSize()
                            .testTag("bookings_refresh_button"),
                        contentPadding = PaddingValues(horizontal = 12.dp, vertical = 6.dp),
                    ) {
                        Icon(Icons.Filled.Refresh, contentDescription = null, modifier = Modifier.size(18.dp))
                        Spacer(Modifier.width(6.dp))
                        Text(if (isArabic) "تحديث" else "Refresh")
                    }
                }
            }

            BackendStatusNoticeBanner(status = backendStatus)

            when {
                sessionState is SessionState.Guest -> {
                    EmptyStateCard(
                        title = if (isArabic) "سجّل دخولك لعرض حجوزاتك" else "Sign in to view your bookings",
                        subtitle = if (isArabic) {
                            "ستظهر هنا كافة حجوزاتك القادمة والسابقة وتذاكرك الصادرة من منصة هيّا نسافر فور تسجيل الدخول."
                        } else {
                            "Your upcoming and past HAYYA NSAFFER bookings and tickets appear here after signing in."
                        },
                        actionLabel = stringResource(R.string.action_login),
                        onAction = onOpenLogin,
                    )
                }
                state.isLoading -> {
                    LoadingSkeletonList(count = 3)
                }
                state.error != null -> {
                    NetworkErrorState(
                        message = state.error,
                        onRetry = onLoadBookings,
                    )
                }
                state.bookings.isEmpty() -> {
                    EmptyStateCard(
                        title = if (isArabic) "لا توجد حجوزات حتى الآن" else "No bookings yet",
                        subtitle = if (isArabic) {
                            "ابحث عن رحلتك القادمة بين المدن واحجز مقعدك بسهولة."
                        } else {
                            "Search for an intercity trip and book your seat."
                        },
                        actionLabel = stringResource(R.string.action_search_trips),
                        onAction = onNavigateToSearch,
                    )
                }
                else -> {
                    // Filter chips with live counts for All / Upcoming / Past
                    FlowRow(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.spacedBy(8.dp),
                        verticalArrangement = Arrangement.spacedBy(8.dp),
                    ) {
                        FilterChip(
                            selected = selectedTab == BookingFilterTab.ALL,
                            onClick = { selectedTab = BookingFilterTab.ALL },
                            label = {
                                Text(
                                    if (isArabic) "الكل (${state.bookings.size})" else "All (${state.bookings.size})",
                                )
                            },
                            modifier = Modifier.testTag("bookings_tab_all"),
                        )
                        FilterChip(
                            selected = selectedTab == BookingFilterTab.UPCOMING,
                            onClick = { selectedTab = BookingFilterTab.UPCOMING },
                            label = {
                                Text(
                                    if (isArabic) "القادمة (${partitioned.upcoming.size})" else "Upcoming (${partitioned.upcoming.size})",
                                )
                            },
                            modifier = Modifier.testTag("bookings_tab_upcoming"),
                        )
                        FilterChip(
                            selected = selectedTab == BookingFilterTab.PAST,
                            onClick = { selectedTab = BookingFilterTab.PAST },
                            label = {
                                Text(
                                    if (isArabic) "السابقة (${partitioned.past.size})" else "Past (${partitioned.past.size})",
                                )
                            },
                            modifier = Modifier.testTag("bookings_tab_past"),
                        )
                    }

                    val showUpcoming = selectedTab != BookingFilterTab.PAST
                    val showPast = selectedTab != BookingFilterTab.UPCOMING

                    if (selectedTab == BookingFilterTab.UPCOMING && partitioned.upcoming.isEmpty()) {
                        EmptyStateCard(
                            title = if (isArabic) "لا توجد حجوزات قادمة" else "No upcoming bookings",
                            subtitle = if (isArabic) {
                                "لا توجد لديك رحلات محجوزة قادمة حاليًا. يمكنك البحث عن رحلة جديدة."
                            } else {
                                "You have no upcoming trips scheduled right now."
                            },
                            actionLabel = stringResource(R.string.action_search_trips),
                            onAction = onNavigateToSearch,
                        )
                    } else if (selectedTab == BookingFilterTab.PAST && partitioned.past.isEmpty()) {
                        EmptyStateCard(
                            title = if (isArabic) "لا توجد حجوزات سابقة" else "No past bookings",
                            subtitle = if (isArabic) {
                                "ستظهر هنا الحجوزات المكتملة أو السابقة أو الملغاة."
                            } else {
                                "Completed, past, or cancelled bookings will appear here."
                            },
                        )
                    } else {
                        LazyColumn(
                            verticalArrangement = Arrangement.spacedBy(12.dp),
                            contentPadding = PaddingValues(bottom = 24.dp),
                        ) {
                            if (showUpcoming && partitioned.upcoming.isNotEmpty()) {
                                item(key = "section_upcoming_header") {
                                    BookingSectionHeader(
                                        title = if (isArabic) "الحجوزات القادمة" else "Upcoming Bookings",
                                        count = partitioned.upcoming.size,
                                        icon = Icons.Filled.EventAvailable,
                                    )
                                }
                                items(partitioned.upcoming, key = { "upcoming_${it.id}" }) { booking ->
                                    BookingSummaryCard(
                                        booking = booking,
                                        isArabic = isArabic,
                                        isUpcomingSection = true,
                                        onClick = { onOpenBookingDetail(booking.id) },
                                    )
                                }
                            }

                            if (showPast && partitioned.past.isNotEmpty()) {
                                item(key = "section_past_header") {
                                    BookingSectionHeader(
                                        title = if (isArabic) "الحجوزات السابقة" else "Past Bookings",
                                        count = partitioned.past.size,
                                        icon = Icons.Filled.History,
                                    )
                                }
                                items(partitioned.past, key = { "past_${it.id}" }) { booking ->
                                    BookingSummaryCard(
                                        booking = booking,
                                        isArabic = isArabic,
                                        isUpcomingSection = false,
                                        onClick = { onOpenBookingDetail(booking.id) },
                                    )
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun BookingSectionHeader(
    title: String,
    count: Int,
    icon: ImageVector,
) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(top = 4.dp, bottom = 2.dp),
        horizontalArrangement = Arrangement.SpaceBetween,
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Row(
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            Icon(
                imageVector = icon,
                contentDescription = null,
                tint = MaterialTheme.colorScheme.primary,
                modifier = Modifier.size(20.dp),
            )
            Text(
                text = title,
                style = MaterialTheme.typography.titleMedium,
                fontWeight = FontWeight.Bold,
                color = MaterialTheme.colorScheme.onBackground,
            )
        }
        Surface(
            shape = RoundedCornerShape(50),
            color = MaterialTheme.colorScheme.primaryContainer.copy(alpha = 0.7f),
        ) {
            Text(
                text = "$count",
                style = MaterialTheme.typography.labelMedium,
                color = MaterialTheme.colorScheme.onPrimaryContainer,
                fontWeight = FontWeight.Bold,
                modifier = Modifier.padding(horizontal = 10.dp, vertical = 3.dp),
            )
        }
    }
}

@Composable
private fun BookingSummaryCard(
    booking: BookingRecord,
    isArabic: Boolean,
    isUpcomingSection: Boolean,
    onClick: () -> Unit,
) {
    val semantic = LocalRihlaSemanticColors.current
    val hasTicketReady = booking.status == BookingStatus.CONFIRMED && !booking.ticketId.isNullOrBlank()

    Card(
        modifier = Modifier
            .fillMaxWidth()
            .clickable(onClick = onClick)
            .testTag("booking_card_${booking.id}"),
        shape = MaterialTheme.shapes.large,
        colors = CardDefaults.cardColors(
            containerColor = if (isUpcomingSection) {
                MaterialTheme.colorScheme.surface
            } else {
                MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.45f)
            },
        ),
        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
    ) {
        Column(
            modifier = Modifier.padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp),
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Text(
                    text = if (isArabic) "حجز #${booking.bookingNumber}" else "Booking #${booking.bookingNumber}",
                    style = MaterialTheme.typography.titleMedium,
                    fontWeight = FontWeight.Bold,
                )
                BookingStatusChip(
                    status = booking.status,
                    label = booking.statusLabel,
                    isArabic = isArabic,
                )
            }

            Text(
                text = booking.routeSummary,
                style = MaterialTheme.typography.bodyLarge,
                fontWeight = FontWeight.SemiBold,
            )

            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(6.dp),
            ) {
                Icon(
                    imageVector = Icons.Filled.DirectionsBus,
                    contentDescription = null,
                    tint = MaterialTheme.colorScheme.primary,
                    modifier = Modifier.size(16.dp),
                )
                Text(
                    text = "${booking.carrierName} • ${booking.travelDate} • ${booking.departureTime}",
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
            }

            if (booking.passengerNames.isNotEmpty()) {
                Text(
                    text = if (isArabic) {
                        "المسافرون: ${booking.passengerNames.joinToString("، ")}"
                    } else {
                        "Passengers: ${booking.passengerNames.joinToString(", ")}"
                    },
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
            }

            // Secondary ticket / payment readiness badge
            Surface(
                shape = RoundedCornerShape(10.dp),
                color = when {
                    hasTicketReady -> semantic.successContainer
                    booking.status == BookingStatus.PENDING -> semantic.warningContainer
                    else -> MaterialTheme.colorScheme.surfaceVariant
                },
            ) {
                Row(
                    modifier = Modifier.padding(horizontal = 10.dp, vertical = 6.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp),
                ) {
                    Icon(
                        imageVector = when {
                            hasTicketReady -> Icons.Filled.ConfirmationNumber
                            booking.status == BookingStatus.PENDING -> Icons.Filled.Schedule
                            else -> Icons.Filled.History
                        },
                        contentDescription = null,
                        tint = when {
                            hasTicketReady -> semantic.success
                            booking.status == BookingStatus.PENDING -> semantic.warning
                            else -> MaterialTheme.colorScheme.onSurfaceVariant
                        },
                        modifier = Modifier.size(15.dp),
                    )
                    Text(
                        text = when {
                            hasTicketReady -> if (isArabic) "التذكرة الإلكترونية جاهزة" else "E-Ticket Issued"
                            booking.status == BookingStatus.CONFIRMED -> if (isArabic) "الحجز مؤكد" else "Booking Confirmed"
                            booking.status == BookingStatus.PENDING -> if (isArabic) "بانتظار إكمال الدفع أو التأكيد" else "Awaiting Payment / Confirmation"
                            else -> booking.displayStatusLabel(isArabic)
                        },
                        style = MaterialTheme.typography.labelSmall,
                        color = when {
                            hasTicketReady -> semantic.success
                            booking.status == BookingStatus.PENDING -> semantic.warning
                            else -> MaterialTheme.colorScheme.onSurfaceVariant
                        },
                        fontWeight = FontWeight.SemiBold,
                    )
                }
            }

            HorizontalDivider(color = MaterialTheme.colorScheme.outlineVariant)

            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Column {
                    Text(
                        text = if (isArabic) {
                            "المقاعد: ${booking.seatNumbers.joinToString("، ") { SeatLayoutCalculator.toArabicNumerals(it) }.ifBlank { "-" }}"
                        } else {
                            "Seats: ${booking.seatNumbers.joinToString(", ").ifBlank { "-" }}"
                        },
                        style = MaterialTheme.typography.labelMedium,
                    )
                    Text(
                        text = com.example.ui.components.TripCardFormatters.formatPrice(booking.totalAmount, booking.currencyCode),
                        style = MaterialTheme.typography.titleMedium,
                        color = MaterialTheme.colorScheme.secondary,
                        fontWeight = FontWeight.Bold,
                    )
                }
                OutlinedButton(
                    onClick = onClick,
                    modifier = Modifier
                        .minimumInteractiveComponentSize()
                        .testTag("booking_details_button_${booking.id}"),
                ) {
                    Text(
                        text = if (hasTicketReady) {
                            if (isArabic) "تفاصيل التذكرة" else "Ticket Details"
                        } else {
                            if (isArabic) "عرض التفاصيل" else "View Details"
                        },
                    )
                }
            }
        }
    }
}

@Composable
fun BookingDetailScreen(
    bookingId: String,
    state: BookingsUiState,
    isArabic: Boolean,
    onLoadDetail: (String) -> Unit,
    onCompletePayment: (String) -> Unit,
    onCancelBooking: (String, String?) -> Unit = { _, _ -> },
    onSubmitReview: (String, Int, String?) -> Unit = { _, _, _ -> },
    onSubmitBookingRequest: (String, String, String) -> Unit = { _, _, _ -> },
    onVerifyTicketQr: (String) -> Unit = {},
    onBack: () -> Unit,
) {
    val clipboard = LocalClipboardManager.current
    val context = LocalContext.current
    var ticketExpanded by remember { mutableStateOf(true) }
    var copiedBooking by remember { mutableStateOf(false) }
    var copiedTicket by remember { mutableStateOf(false) }
    var showCancelDialog by remember { mutableStateOf(false) }
    var cancelReason by remember { mutableStateOf("") }
    var showRequestDialog by remember { mutableStateOf(false) }
    var requestType by remember { mutableStateOf("modification") }
    var requestReason by remember { mutableStateOf("") }
    var selectedRating by remember { mutableStateOf(5) }
    var reviewComment by remember { mutableStateOf("") }
    var selectedTicketIndex by remember { mutableStateOf(0) }

    LaunchedEffect(bookingId) {
        onLoadDetail(bookingId)
    }
    LaunchedEffect(copiedBooking) {
        if (copiedBooking) {
            delay(1800L)
            copiedBooking = false
        }
    }
    LaunchedEffect(copiedTicket) {
        if (copiedTicket) {
            delay(1800L)
            copiedTicket = false
        }
    }

    Scaffold(
        topBar = {
            RihlaTopAppBar(
                title = stringResource(R.string.booking_detail_title),
                onBack = onBack,
            )
        },
    ) { padding ->
        Box(
            modifier = Modifier
                .fillMaxSize()
                .padding(padding),
            contentAlignment = Alignment.TopCenter,
        ) {
            Column(
                modifier = Modifier
                    .widthIn(max = 640.dp)
                    .fillMaxWidth()
                    .verticalScroll(rememberScrollState())
                    .padding(16.dp),
                verticalArrangement = Arrangement.spacedBy(14.dp),
            ) {
                when {
                    state.isLoadingDetail -> LoadingSkeletonList(count = 3)
                    state.detailError != null -> NetworkErrorState(
                        message = state.detailError,
                        onRetry = { onLoadDetail(bookingId) },
                    )
                    state.selectedBooking != null -> {
                        val booking = state.selectedBooking
                        BookingDetailHeroCard(
                            booking = booking,
                            isArabic = isArabic,
                            copiedBooking = copiedBooking,
                            onCopyBookingNumber = {
                                clipboard.setText(AnnotatedString(booking.bookingNumber))
                                copiedBooking = true
                            },
                            onShareBooking = {
                                val localizedStatus = booking.displayStatusLabel(isArabic)
                                val shareText = if (isArabic) {
                                    "حجز رِحلة #${booking.bookingNumber}\nالحالة: $localizedStatus\n${booking.routeSummary}\n${booking.travelDate} - ${booking.departureTime}"
                                } else {
                                    "Rihla Booking #${booking.bookingNumber}\nStatus: $localizedStatus\n${booking.routeSummary}\n${booking.travelDate} - ${booking.departureTime}"
                                }
                                val intent = Intent(Intent.ACTION_SEND).apply {
                                    type = "text/plain"
                                    putExtra(Intent.EXTRA_TEXT, shareText)
                                }
                                context.startActivity(Intent.createChooser(intent, null))
                            },
                        )

                        BookingPassengersCard(
                            booking = booking,
                            isArabic = isArabic,
                        )

                        BookingPaymentSummaryCard(
                            booking = booking,
                            isArabic = isArabic,
                            isCancellingBooking = state.isCancellingBooking,
                            cancelBookingError = state.cancelBookingError,
                            onCompletePayment = { onCompletePayment(booking.id) },
                            onOpenCancelDialog = { showCancelDialog = true },
                        )

                        val semantic = LocalRihlaSemanticColors.current
                        val availableTickets = state.tickets.ifEmpty { listOfNotNull(state.ticket) }
                        val activeTicket = availableTickets.getOrNull(selectedTicketIndex) ?: availableTickets.firstOrNull()

                        // Ticket & QR Boarding Pass section
                        ElectronicTicketSectionCard(
                            booking = booking,
                            ticket = activeTicket,
                            allTickets = availableTickets,
                            selectedTicketIndex = selectedTicketIndex,
                            onSelectTicketIndex = { selectedTicketIndex = it },
                            isLoadingTicket = state.isLoadingTicket,
                            ticketExpanded = ticketExpanded,
                            copiedTicket = copiedTicket,
                            isArabic = isArabic,
                            isVerifyingQr = state.isVerifyingQr,
                            verifiedTicket = state.verifiedTicket,
                            qrVerifyError = state.qrVerifyError,
                            onToggleExpand = { ticketExpanded = !ticketExpanded },
                            onCopyTicketNumber = { num ->
                                clipboard.setText(AnnotatedString(num))
                                copiedTicket = true
                            },
                            onVerifyQr = onVerifyTicketQr,
                        )

                        // Completed booking review section
                        if (booking.status == BookingStatus.COMPLETED) {
                            Card(
                                modifier = Modifier.fillMaxWidth(),
                                shape = MaterialTheme.shapes.large,
                                colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
                                border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
                            ) {
                                Column(
                                    modifier = Modifier.padding(16.dp),
                                    verticalArrangement = Arrangement.spacedBy(10.dp),
                                ) {
                                    Text(
                                        text = if (isArabic) "تقييم الرحلة" else "Rate Your Trip",
                                        style = MaterialTheme.typography.titleMedium,
                                        fontWeight = FontWeight.Bold,
                                    )
                                    if (booking.reviewSubmitted || state.reviewSubmittedSuccess) {
                                        Surface(
                                            shape = MaterialTheme.shapes.small,
                                            color = semantic.successContainer,
                                        ) {
                                            Text(
                                                text = if (isArabic) "شكرًا لك! تم إرسال تقييمك لهذه الرحلة." else "Thank you! Your review has been submitted.",
                                                style = MaterialTheme.typography.bodyMedium,
                                                color = semantic.success,
                                                modifier = Modifier.padding(12.dp),
                                            )
                                        }
                                    } else {
                                        InlineErrorBanner(message = state.reviewError)
                                        Row(horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                                            for (star in 1..5) {
                                                IconButton(
                                                    onClick = { selectedRating = star },
                                                    modifier = Modifier
                                                        .minimumInteractiveComponentSize()
                                                        .testTag("review_star_$star"),
                                                ) {
                                                    Icon(
                                                        imageVector = if (star <= selectedRating) Icons.Filled.Star else Icons.Outlined.StarOutline,
                                                        contentDescription = "$star",
                                                        tint = if (star <= selectedRating) semantic.tripCardGoldStart else MaterialTheme.colorScheme.onSurfaceVariant,
                                                    )
                                                }
                                            }
                                        }
                                        OutlinedTextField(
                                            value = reviewComment,
                                            onValueChange = { reviewComment = it },
                                            label = { Text(if (isArabic) "تعليقك على الرحلة (اختياري)" else "Your comment (optional)") },
                                            modifier = Modifier
                                                .fillMaxWidth()
                                                .testTag("review_comment_input"),
                                        )
                                        RihlaPrimaryButton(
                                            text = if (isArabic) "إرسال التقييم" else "Submit Review",
                                            onClick = { onSubmitReview(booking.id, selectedRating, reviewComment) },
                                            isLoading = state.isSubmittingReview,
                                            testTag = "submit_review_button",
                                        )
                                    }
                                }
                            }
                        }

                        // Fee policy & modification / cancellation requests
                        if (booking.status == BookingStatus.CONFIRMED || booking.status == BookingStatus.PENDING || state.bookingRequests.isNotEmpty() || state.feePolicy != null) {
                            BookingRequestsPolicyCard(
                                booking = booking,
                                feePolicy = state.feePolicy,
                                requests = state.bookingRequests,
                                requestMessage = state.bookingRequestMessage,
                                isArabic = isArabic,
                                onOpenRequestDialog = { showRequestDialog = true },
                            )
                        }
                    }
                }
                Spacer(Modifier.height(20.dp))
            }
        }
    }

    if (showCancelDialog) {
        val trimmedReason = cancelReason.trim()
        val reasonInvalid = trimmedReason.isNotEmpty() && trimmedReason.length !in 3..500
        AlertDialog(
            onDismissRequest = { showCancelDialog = false },
            title = {
                Text(if (isArabic) "إلغاء الحجز" else "Cancel Booking")
            },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    Text(
                        if (isArabic) {
                            "هل تريد تأكيد إلغاء هذا الحجز؟ عند إدخال سبب يجب أن يكون بين 3 و 500 حرف."
                        } else {
                            "Confirm cancelling this booking? If provided, reason must be 3–500 characters."
                        },
                    )
                    OutlinedTextField(
                        value = cancelReason,
                        onValueChange = { cancelReason = it },
                        label = { Text(if (isArabic) "سبب الإلغاء (اختياري، 3-500 حرف)" else "Reason (optional, 3–500 chars)") },
                        isError = reasonInvalid,
                        supportingText = if (reasonInvalid) {
                            { Text(if (isArabic) "أدخل 3 أحرف على الأقل أو اتركه فارغًا" else "Enter at least 3 characters or leave blank") }
                        } else null,
                        singleLine = true,
                        modifier = Modifier
                            .fillMaxWidth()
                            .testTag("cancel_booking_reason_input"),
                    )
                }
            },
            confirmButton = {
                TextButton(
                    enabled = !reasonInvalid,
                    onClick = {
                        showCancelDialog = false
                        onCancelBooking(bookingId, trimmedReason.ifBlank { null })
                    },
                    modifier = Modifier.testTag("confirm_cancel_booking_button"),
                ) {
                    Text(stringResource(R.string.confirm), color = MaterialTheme.colorScheme.error)
                }
            },
            dismissButton = {
                TextButton(onClick = { showCancelDialog = false }) {
                    Text(stringResource(R.string.cancel))
                }
            },
        )
    }

    if (showRequestDialog) {
        val trimmedReqReason = requestReason.trim()
        val reqInvalid = trimmedReqReason.length !in 3..500
        AlertDialog(
            onDismissRequest = { showRequestDialog = false },
            title = { Text(if (isArabic) "طلب تعديل / إلغاء الحجز" else "Booking Modification / Cancel Request") },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        FilterChip(
                            selected = requestType == "modification",
                            onClick = { requestType = "modification" },
                            label = { Text(if (isArabic) "تعديل" else "Modify") },
                        )
                        FilterChip(
                            selected = requestType == "cancellation",
                            onClick = { requestType = "cancellation" },
                            label = { Text(if (isArabic) "إلغاء" else "Cancel") },
                        )
                    }
                    OutlinedTextField(
                        value = requestReason,
                        onValueChange = { requestReason = it },
                        label = { Text(if (isArabic) "السبب (3-500 حرف)" else "Reason (3–500 chars)") },
                        isError = requestReason.isNotEmpty() && reqInvalid,
                        modifier = Modifier
                            .fillMaxWidth()
                            .testTag("booking_request_reason_input"),
                    )
                }
            },
            confirmButton = {
                TextButton(
                    enabled = !reqInvalid,
                    onClick = {
                        showRequestDialog = false
                        onSubmitBookingRequest(bookingId, requestType, trimmedReqReason)
                    },
                    modifier = Modifier.testTag("confirm_booking_request_button"),
                ) {
                    Text(stringResource(R.string.confirm))
                }
            },
            dismissButton = {
                TextButton(onClick = { showRequestDialog = false }) {
                    Text(stringResource(R.string.cancel))
                }
            },
        )
    }
}

@Composable
private fun ElectronicTicketSectionCard(
    booking: BookingRecord,
    ticket: TicketRecord?,
    allTickets: List<TicketRecord>,
    selectedTicketIndex: Int,
    onSelectTicketIndex: (Int) -> Unit,
    isLoadingTicket: Boolean,
    ticketExpanded: Boolean,
    copiedTicket: Boolean,
    isArabic: Boolean,
    isVerifyingQr: Boolean,
    verifiedTicket: TicketRecord?,
    qrVerifyError: String?,
    onToggleExpand: () -> Unit,
    onCopyTicketNumber: (String) -> Unit,
    onVerifyQr: (String) -> Unit,
) {
    val semantic = LocalRihlaSemanticColors.current
    val hasIssuedStatus = booking.status == BookingStatus.CONFIRMED || booking.status == BookingStatus.COMPLETED

    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = MaterialTheme.shapes.large,
        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
    ) {
        Column(
            modifier = Modifier.padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    Icon(Icons.Filled.ConfirmationNumber, contentDescription = null, tint = MaterialTheme.colorScheme.primary)
                    Text(
                        text = if (isArabic) "التذكرة الإلكترونية" else "Electronic Ticket",
                        style = MaterialTheme.typography.titleMedium,
                        fontWeight = FontWeight.Bold,
                    )
                }
                if (hasIssuedStatus && ticket != null) {
                    OutlinedButton(
                        onClick = onToggleExpand,
                        modifier = Modifier
                            .minimumInteractiveComponentSize()
                            .testTag("view_ticket_button"),
                    ) {
                        Text(
                            text = if (ticketExpanded) {
                                if (isArabic) "إخفاء التذكرة" else "Hide Ticket"
                            } else {
                                if (isArabic) "عرض التذكرة" else "View Ticket"
                            },
                        )
                    }
                }
            }

            if (allTickets.size > 1 && ticketExpanded) {
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    allTickets.forEachIndexed { idx, item ->
                        FilterChip(
                            selected = idx == selectedTicketIndex,
                            onClick = { onSelectTicketIndex(idx) },
                            label = {
                                val formattedSeat = SeatLayoutCalculator.formatSeatDisplay(item.seatNumber, isArabic)
                                Text(
                                    if (isArabic) "مقعد $formattedSeat" else "Seat $formattedSeat",
                                )
                            },
                        )
                    }
                }
            }

            when {
                isLoadingTicket -> LoadingSkeletonList(count = 1)
                !hasIssuedStatus || ticket == null -> {
                    Surface(
                        shape = MaterialTheme.shapes.small,
                        color = MaterialTheme.colorScheme.surfaceVariant,
                    ) {
                        Row(
                            modifier = Modifier.padding(14.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(10.dp),
                        ) {
                            Icon(Icons.Filled.QrCode2, contentDescription = null, tint = MaterialTheme.colorScheme.onSurfaceVariant)
                            Text(
                                text = stringResource(R.string.ticket_pending_notice),
                                style = MaterialTheme.typography.bodyMedium,
                                color = MaterialTheme.colorScheme.onSurfaceVariant,
                            )
                        }
                    }
                }
                ticketExpanded -> {
                    // Authentic boarding-pass header
                    Surface(
                        shape = RoundedCornerShape(16.dp),
                        color = MaterialTheme.colorScheme.primaryContainer.copy(alpha = 0.45f),
                        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
                    ) {
                        Column(
                            modifier = Modifier.padding(14.dp),
                            verticalArrangement = Arrangement.spacedBy(10.dp),
                        ) {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically,
                            ) {
                                Row(
                                    verticalAlignment = Alignment.CenterVertically,
                                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                                ) {
                                    Icon(
                                        imageVector = Icons.Filled.DirectionsBus,
                                        contentDescription = null,
                                        tint = MaterialTheme.colorScheme.primary,
                                    )
                                    Text(
                                        text = booking.carrierName,
                                        style = MaterialTheme.typography.titleSmall,
                                        fontWeight = FontWeight.Bold,
                                    )
                                }
                                Surface(
                                    shape = RoundedCornerShape(8.dp),
                                    color = MaterialTheme.colorScheme.primary,
                                ) {
                                    Text(
                                        text = if (isArabic) {
                                            "مقعد ${SeatLayoutCalculator.toArabicNumerals(ticket.seatNumber)}"
                                        } else {
                                            "Seat ${ticket.seatNumber}"
                                        },
                                        style = MaterialTheme.typography.labelMedium,
                                        color = MaterialTheme.colorScheme.onPrimary,
                                        fontWeight = FontWeight.Bold,
                                        modifier = Modifier.padding(horizontal = 10.dp, vertical = 4.dp),
                                    )
                                }
                            }

                            Text(
                                text = ticket.routeSummary.ifBlank { booking.routeSummary },
                                style = MaterialTheme.typography.titleMedium,
                                fontWeight = FontWeight.Bold,
                            )
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween,
                            ) {
                                Column {
                                    Text(
                                        text = if (isArabic) "المسافر" else "Passenger",
                                        style = MaterialTheme.typography.labelSmall,
                                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                                    )
                                    Text(
                                        text = ticket.passengerName,
                                        style = MaterialTheme.typography.bodyMedium,
                                        fontWeight = FontWeight.SemiBold,
                                    )
                                }
                                Column(horizontalAlignment = Alignment.End) {
                                    Text(
                                        text = if (isArabic) "الموعد" else "Departure",
                                        style = MaterialTheme.typography.labelSmall,
                                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                                    )
                                    Text(
                                        text = "${booking.travelDate} • ${ticket.departureTime.ifBlank { booking.departureTime }}",
                                        style = MaterialTheme.typography.bodyMedium,
                                        fontWeight = FontWeight.SemiBold,
                                    )
                                }
                            }
                            if (ticket.issuedAt.isNotBlank()) {
                                Text(
                                    text = if (isArabic) "تاريخ الإصدار: ${ticket.issuedAt}" else "Issued: ${ticket.issuedAt}",
                                    style = MaterialTheme.typography.labelSmall,
                                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                                )
                            }
                        }
                    }

                    // Perforated boarding-pass tear divider
                    val dashColor = MaterialTheme.colorScheme.outline
                    val bgColor = MaterialTheme.colorScheme.surface
                    Box(
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(22.dp),
                        contentAlignment = Alignment.Center,
                    ) {
                        Canvas(modifier = Modifier.fillMaxSize()) {
                            val y = size.height / 2f
                            drawLine(
                                color = dashColor,
                                start = Offset(16.dp.toPx(), y),
                                end = Offset(size.width - 16.dp.toPx(), y),
                                strokeWidth = 1.5.dp.toPx(),
                                pathEffect = PathEffect.dashPathEffect(floatArrayOf(12f, 10f), 0f),
                            )
                            drawCircle(
                                color = bgColor,
                                radius = 9.dp.toPx(),
                                center = Offset(0f, y),
                            )
                            drawCircle(
                                color = bgColor,
                                radius = 9.dp.toPx(),
                                center = Offset(size.width, y),
                            )
                        }
                    }

                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        Text(
                            text = if (isArabic) "رقم التذكرة: ${ticket.ticketNumber}" else "Ticket #: ${ticket.ticketNumber}",
                            style = MaterialTheme.typography.titleSmall,
                            fontWeight = FontWeight.Bold,
                        )
                        IconButton(
                            onClick = { onCopyTicketNumber(ticket.ticketNumber) },
                            modifier = Modifier
                                .minimumInteractiveComponentSize()
                                .testTag("copy_ticket_number_button"),
                        ) {
                            Icon(
                                imageVector = if (copiedTicket) Icons.Filled.Check else Icons.Filled.ContentCopy,
                                contentDescription = if (isArabic) "نسخ رقم التذكرة" else "Copy ticket number",
                                tint = if (copiedTicket) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.onSurfaceVariant,
                            )
                        }
                    }

                    // Explicit white background container for QR in both Light and Dark mode
                    val qrBitmap = remember(ticket.qrPayload) {
                        ticket.qrPayload?.takeIf { it.isNotBlank() }?.let { payload ->
                            QrCodeGenerator.generateBitmap(payload, sizePx = 512)
                        }
                    }
                    Surface(
                        modifier = Modifier.align(Alignment.CenterHorizontally),
                        shape = MaterialTheme.shapes.medium,
                        color = semantic.qrSurface,
                        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outline),
                    ) {
                        Box(
                            modifier = Modifier.padding(16.dp),
                            contentAlignment = Alignment.Center,
                        ) {
                            if (!ticket.qrImageUrl.isNullOrBlank()) {
                                AsyncImage(
                                    model = ticket.qrImageUrl,
                                    contentDescription = if (isArabic) "رمز QR للتذكرة" else "Ticket QR code",
                                    modifier = Modifier.size(196.dp),
                                    contentScale = ContentScale.Fit,
                                )
                            } else if (qrBitmap != null) {
                                Image(
                                    bitmap = qrBitmap.asImageBitmap(),
                                    contentDescription = if (isArabic) "رمز QR للتذكرة" else "Ticket QR code",
                                    modifier = Modifier
                                        .size(196.dp)
                                        .testTag("ticket_qr_bitmap"),
                                    contentScale = ContentScale.Fit,
                                )
                            } else if (!ticket.qrPayload.isNullOrBlank()) {
                                Text(
                                    text = ticket.qrPayload,
                                    style = MaterialTheme.typography.bodySmall,
                                    color = semantic.qrInk,
                                )
                            }
                        }
                    }

                    if (!ticket.qrPayload.isNullOrBlank()) {
                        OutlinedButton(
                            onClick = { onVerifyQr(ticket.qrPayload) },
                            enabled = !isVerifyingQr,
                            modifier = Modifier
                                .fillMaxWidth()
                                .minimumInteractiveComponentSize()
                                .testTag("verify_ticket_qr_button"),
                        ) {
                            Icon(Icons.Filled.VerifiedUser, contentDescription = null, modifier = Modifier.size(18.dp))
                            Spacer(Modifier.width(8.dp))
                            Text(
                                text = if (isVerifyingQr) {
                                    stringResource(R.string.loading)
                                } else if (isArabic) {
                                    "التحقق من صلاحية الرمز على الخادم"
                                } else {
                                    "Verify Ticket QR with Server"
                                },
                            )
                        }
                    }

                    if (verifiedTicket != null) {
                        Surface(
                            shape = MaterialTheme.shapes.small,
                            color = semantic.successContainer,
                        ) {
                            val localizedTicketStatus = BookingFormatters.ticketStatusLabel(verifiedTicket.status, isArabic)
                            Text(
                                text = if (isArabic) {
                                    "تذكرة صالحة ✓ (${verifiedTicket.ticketNumber} • $localizedTicketStatus)"
                                } else {
                                    "Valid Ticket ✓ (${verifiedTicket.ticketNumber} • $localizedTicketStatus)"
                                },
                                style = MaterialTheme.typography.bodySmall,
                                color = semantic.success,
                                fontWeight = FontWeight.Bold,
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .padding(10.dp),
                            )
                        }
                    }
                    InlineErrorBanner(message = qrVerifyError)
                }
            }
        }
    }
}
