package com.aistudio.rihla.v2k9mx.ui.screens

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.Cancel
import androidx.compose.material.icons.filled.ConfirmationNumber
import androidx.compose.material.icons.filled.DirectionsBus
import androidx.compose.material.icons.filled.Notifications
import androidx.compose.material.icons.filled.QrCode2
import androidx.compose.material.icons.filled.Refresh
import androidx.compose.material.icons.filled.Star
import androidx.compose.material.icons.outlined.StarBorder
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.aistudio.rihla.v2k9mx.R
import com.aistudio.rihla.v2k9mx.data.BookingItem
import com.aistudio.rihla.v2k9mx.data.TicketItem
import com.aistudio.rihla.v2k9mx.data.TripItem
import com.aistudio.rihla.v2k9mx.ui.BookingExtrasState
import com.aistudio.rihla.v2k9mx.ui.HayyaUiState
import com.aistudio.rihla.v2k9mx.ui.theme.BrandBlue
import com.aistudio.rihla.v2k9mx.ui.theme.BrandGold
import com.aistudio.rihla.v2k9mx.ui.theme.BrandNavy
import com.aistudio.rihla.v2k9mx.ui.theme.BrandSkyTint
import com.aistudio.rihla.v2k9mx.ui.theme.LightBorder
import com.aistudio.rihla.v2k9mx.ui.theme.LightSurfaceAlt
import com.aistudio.rihla.v2k9mx.ui.theme.StatusError
import com.aistudio.rihla.v2k9mx.ui.theme.StatusErrorSoft
import com.aistudio.rihla.v2k9mx.ui.theme.StatusSuccess
import com.aistudio.rihla.v2k9mx.ui.theme.StatusSuccessSoft

@Composable
fun TripResultsScreen(
    state: HayyaUiState,
    onBack: () -> Unit,
    onRetry: () -> Unit,
    onBookTrip: ((TripItem) -> Unit)? = null,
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
                    TripCardItem(trip = trip, onBookClick = onBookTrip)
                }
            }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun BookingsScreen(
    state: HayyaUiState,
    extrasState: BookingExtrasState,
    selectedSegment: Int,
    onSegmentChanged: (Int) -> Unit,
    onGoToAccount: () -> Unit,
    onRefreshBookings: () -> Unit,
    onRefreshTickets: () -> Unit,
    onCancelBooking: (bookingId: String, reason: String, onDone: () -> Unit) -> Unit,
    onSubmitReview: (bookingId: String, rating: Int, comment: String, onDone: () -> Unit) -> Unit,
    modifier: Modifier = Modifier
) {
    var activeBooking by remember { mutableStateOf<BookingItem?>(null) }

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
                text = if (selectedSegment == 1) "تذاكري الإلكترونية" else stringResource(R.string.nav_bookings),
                style = MaterialTheme.typography.headlineSmall,
                color = BrandNavy,
                fontWeight = FontWeight.ExtraBold
            )
            if (state.currentUser != null) {
                IconButton(
                    onClick = { if (selectedSegment == 1) onRefreshTickets() else onRefreshBookings() },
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

        // Segmented control: Bookings / Tickets
        if (state.currentUser != null) {
            Surface(
                shape = RoundedCornerShape(16.dp),
                color = LightSurfaceAlt,
                border = BorderStroke(1.dp, LightBorder),
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(bottom = 12.dp)
            ) {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(4.dp),
                    horizontalArrangement = Arrangement.spacedBy(4.dp)
                ) {
                    SegmentTabButton(
                        label = "حجوزاتي",
                        selected = selectedSegment == 0,
                        onClick = { onSegmentChanged(0) },
                        testTag = "segment_bookings_tab",
                        modifier = Modifier.weight(1f)
                    )
                    SegmentTabButton(
                        label = "تذاكري",
                        selected = selectedSegment == 1,
                        onClick = {
                            onSegmentChanged(1)
                            onRefreshTickets()
                        },
                        testTag = "segment_tickets_tab",
                        modifier = Modifier.weight(1f)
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
            selectedSegment == 1 -> TicketsTabContent(
                tickets = extrasState.tickets,
                isLoading = extrasState.isLoadingTickets,
                error = extrasState.ticketsError,
                onRefresh = onRefreshTickets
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
                onAction = onRefreshBookings,
                testTag = "bookings_retry_button"
            )
            state.bookings.isEmpty() -> CenterStatusCard(
                icon = Icons.Filled.ConfirmationNumber,
                title = "لا توجد حجوزات بعد",
                subtitle = "ابحث عن رحلتك القادمة من الصفحة الرئيسية وابدأ الحجز.",
                buttonLabel = stringResource(R.string.retry),
                onAction = onRefreshBookings,
                testTag = "bookings_empty_refresh_button"
            )
            else -> LazyColumn(
                contentPadding = PaddingValues(bottom = 112.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                items(state.bookings, key = { it.id }) { booking ->
                    BookingCard(
                        booking = booking,
                        onClick = { activeBooking = booking }
                    )
                }
            }
        }
    }

    val selected = activeBooking
    if (selected != null) {
        ModalBottomSheet(
            onDismissRequest = { activeBooking = null },
            containerColor = MaterialTheme.colorScheme.surface
        ) {
            BookingDetailSheetContent(
                booking = selected,
                isBusy = extrasState.isBookingActionBusy,
                onCancelBooking = { reason ->
                    onCancelBooking(selected.id, reason) {
                        activeBooking = null
                        onRefreshBookings()
                    }
                },
                onSubmitReview = { rating, comment ->
                    onSubmitReview(selected.id, rating, comment) {
                        activeBooking = null
                        onRefreshBookings()
                    }
                },
                onClose = { activeBooking = null }
            )
        }
    }
}

@Composable
private fun SegmentTabButton(
    label: String,
    selected: Boolean,
    onClick: () -> Unit,
    testTag: String,
    modifier: Modifier = Modifier
) {
    Surface(
        shape = RoundedCornerShape(12.dp),
        color = if (selected) MaterialTheme.colorScheme.surface else Color.Transparent,
        shadowElevation = if (selected) 2.dp else 0.dp,
        modifier = modifier
            .height(48.dp)
            .clip(RoundedCornerShape(12.dp))
            .clickable(onClick = onClick)
            .testTag(testTag)
    ) {
        Box(contentAlignment = Alignment.Center) {
            Text(
                text = label,
                color = if (selected) BrandNavy else MaterialTheme.colorScheme.onSurfaceVariant,
                fontWeight = if (selected) FontWeight.ExtraBold else FontWeight.SemiBold,
                fontSize = 14.sp
            )
        }
    }
}

@Composable
private fun BookingCard(
    booking: BookingItem,
    onClick: () -> Unit
) {
    val isCancelled = booking.status.contains("cancel", ignoreCase = true) || booking.status.contains("ملغ")
    val isConfirmed = booking.status.contains("confirm", ignoreCase = true) || booking.status.contains("مؤكد") || booking.status.contains("paid", ignoreCase = true)

    val badgeBg = when {
        isCancelled -> StatusErrorSoft
        isConfirmed -> StatusSuccessSoft
        else -> BrandSkyTint
    }
    val badgeFg = when {
        isCancelled -> StatusError
        isConfirmed -> StatusSuccess
        else -> BrandBlue
    }

    Surface(
        shape = RoundedCornerShape(20.dp),
        color = MaterialTheme.colorScheme.surface,
        border = BorderStroke(1.dp, LightBorder),
        shadowElevation = 2.dp,
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(20.dp))
            .clickable(onClick = onClick)
            .testTag("booking_card_${booking.id}")
    ) {
        Column(
            modifier = Modifier.padding(14.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    text = booking.bookingCode,
                    style = MaterialTheme.typography.titleMedium,
                    color = BrandNavy,
                    fontWeight = FontWeight.ExtraBold
                )
                Surface(shape = RoundedCornerShape(10.dp), color = badgeBg) {
                    Text(
                        text = booking.status,
                        style = MaterialTheme.typography.labelSmall,
                        color = badgeFg,
                        fontWeight = FontWeight.Bold,
                        modifier = Modifier.padding(horizontal = 8.dp, vertical = 4.dp)
                    )
                }
            }
            Text(
                text = "${booking.originCity} ← ${booking.destinationCity}",
                style = MaterialTheme.typography.bodyLarge,
                color = BrandNavy,
                fontWeight = FontWeight.Bold
            )
            if (booking.companyName.isNotBlank()) {
                Text(
                    text = booking.companyName,
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
            }
            HorizontalDivider(color = LightBorder)
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    text = "${booking.travelDate} • ${booking.departureTime}",
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
                Text(
                    text = "${booking.totalAmount} ${booking.currency}",
                    style = MaterialTheme.typography.titleSmall,
                    color = BrandBlue,
                    fontWeight = FontWeight.Black
                )
            }
        }
    }
}

@Composable
private fun TicketsTabContent(
    tickets: List<TicketItem>,
    isLoading: Boolean,
    error: String?,
    onRefresh: () -> Unit
) {
    when {
        isLoading -> Box(modifier = Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
            CircularProgressIndicator(color = BrandNavy)
        }
        error != null -> CenterStatusCard(
            icon = Icons.Filled.QrCode2,
            title = "تعذّر تحميل التذاكر",
            subtitle = error,
            buttonLabel = stringResource(R.string.retry),
            onAction = onRefresh,
            testTag = "tickets_retry_button"
        )
        tickets.isEmpty() -> CenterStatusCard(
            icon = Icons.Filled.QrCode2,
            title = "لا توجد تذاكر مصدرة بعد",
            subtitle = "تظهر تذاكرك الإلكترونية هنا فور تأكيد الدفع وإصدار التذكرة.",
            buttonLabel = stringResource(R.string.retry),
            onAction = onRefresh,
            testTag = "tickets_empty_refresh_button"
        )
        else -> LazyColumn(
            contentPadding = PaddingValues(bottom = 112.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            items(tickets, key = { it.id }) { ticket ->
                TicketCard(ticket = ticket)
            }
        }
    }
}

@Composable
private fun TicketCard(ticket: TicketItem) {
    Surface(
        shape = RoundedCornerShape(22.dp),
        color = MaterialTheme.colorScheme.surface,
        border = BorderStroke(1.dp, LightBorder),
        shadowElevation = 3.dp,
        modifier = Modifier
            .fillMaxWidth()
            .testTag("ticket_card_${ticket.id}")
    ) {
        Column(modifier = Modifier.fillMaxWidth()) {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .background(BrandNavy)
                    .padding(horizontal = 16.dp, vertical = 12.dp),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    Icon(Icons.Filled.QrCode2, contentDescription = null, tint = Color.White, modifier = Modifier.size(20.dp))
                    Text(
                        text = ticket.ticketCode.ifBlank { "تذكرة إلكترونية" },
                        color = Color.White,
                        fontWeight = FontWeight.ExtraBold,
                        fontSize = 14.sp
                    )
                }
                Surface(shape = RoundedCornerShape(999.dp), color = Color.White.copy(alpha = 0.2f)) {
                    Text(
                        text = ticket.status.ifBlank { "فعّالة" },
                        color = Color.White,
                        fontSize = 11.sp,
                        fontWeight = FontWeight.Bold,
                        modifier = Modifier.padding(horizontal = 10.dp, vertical = 4.dp)
                    )
                }
            }

            Column(
                modifier = Modifier.padding(14.dp),
                verticalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Column(modifier = Modifier.weight(1f)) {
                        Text(
                            text = ticket.passengerName.ifBlank { "الراكب" },
                            fontWeight = FontWeight.ExtraBold,
                            color = BrandNavy,
                            fontSize = 15.sp,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis
                        )
                        if (ticket.companyName.isNotBlank()) {
                            Text(
                                text = ticket.companyName,
                                fontSize = 12.sp,
                                color = MaterialTheme.colorScheme.onSurfaceVariant
                            )
                        }
                    }
                    if (ticket.seatNumber.isNotBlank()) {
                        Surface(shape = RoundedCornerShape(10.dp), color = BrandSkyTint) {
                            Text(
                                text = "مقعد ${ticket.seatNumber}",
                                color = BrandBlue,
                                fontWeight = FontWeight.Bold,
                                fontSize = 12.sp,
                                modifier = Modifier.padding(horizontal = 10.dp, vertical = 5.dp)
                            )
                        }
                    }
                }
                Text(
                    text = "${ticket.originCity} ← ${ticket.destinationCity}",
                    color = BrandNavy,
                    fontWeight = FontWeight.Bold,
                    fontSize = 14.sp
                )
                Text(
                    text = "${ticket.travelDate} • ${ticket.departureTime}",
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    fontSize = 12.5.sp
                )
                if (ticket.qrToken.isNotBlank()) {
                    Surface(
                        shape = RoundedCornerShape(12.dp),
                        color = LightSurfaceAlt,
                        border = BorderStroke(1.dp, LightBorder),
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Row(
                            modifier = Modifier.padding(horizontal = 12.dp, vertical = 8.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(8.dp)
                        ) {
                            Icon(Icons.Filled.QrCode2, contentDescription = null, tint = BrandNavy, modifier = Modifier.size(22.dp))
                            Text(
                                text = "رمز التحقق: ${ticket.qrToken}",
                                fontSize = 12.sp,
                                fontWeight = FontWeight.SemiBold,
                                color = BrandNavy,
                                maxLines = 1,
                                overflow = TextOverflow.Ellipsis
                            )
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun BookingDetailSheetContent(
    booking: BookingItem,
    isBusy: Boolean,
    onCancelBooking: (String) -> Unit,
    onSubmitReview: (Int, String) -> Unit,
    onClose: () -> Unit
) {
    var mode by remember { mutableStateOf("info") } // info, cancel, review
    var cancelReason by remember { mutableStateOf("") }
    var rating by remember { mutableIntStateOf(5) }
    var reviewComment by remember { mutableStateOf("") }

    Column(
        modifier = Modifier
            .fillMaxWidth()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 20.dp, vertical = 8.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        Text(
            text = "تفاصيل الحجز ${booking.bookingCode}",
            style = MaterialTheme.typography.titleLarge,
            color = BrandNavy,
            fontWeight = FontWeight.ExtraBold
        )
        BookingInfoLine("الحالة", booking.status)
        if (booking.paymentStatus.isNotBlank()) BookingInfoLine("حالة الدفع", booking.paymentStatus)
        if (booking.paymentChannel.isNotBlank()) BookingInfoLine("طريقة الدفع", booking.paymentChannel)
        BookingInfoLine("المسار", "${booking.originCity} ← ${booking.destinationCity}")
        if (booking.companyName.isNotBlank()) BookingInfoLine("الشركة", booking.companyName)
        BookingInfoLine("التاريخ والوقت", "${booking.travelDate} • ${booking.departureTime}")
        BookingInfoLine("عدد الركاب", "${booking.passengersCount}")
        BookingInfoLine("الإجمالي", "${booking.totalAmount} ${booking.currency}")

        HorizontalDivider(color = LightBorder)

        when (mode) {
            "cancel" -> {
                Text("طلب إلغاء الحجز", fontWeight = FontWeight.Bold, color = StatusError, fontSize = 15.sp)
                OutlinedTextField(
                    value = cancelReason,
                    onValueChange = { cancelReason = it },
                    label = { Text("سبب الإلغاء *") },
                    minLines = 2,
                    shape = RoundedCornerShape(14.dp),
                    modifier = Modifier
                        .fillMaxWidth()
                        .testTag("cancel_reason_input")
                )
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    OutlinedButton(
                        onClick = { mode = "info" },
                        shape = RoundedCornerShape(14.dp),
                        modifier = Modifier.weight(1f).height(48.dp)
                    ) {
                        Text("رجوع")
                    }
                    Button(
                        onClick = { onCancelBooking(cancelReason) },
                        enabled = !isBusy,
                        shape = RoundedCornerShape(14.dp),
                        colors = ButtonDefaults.buttonColors(containerColor = StatusError),
                        modifier = Modifier
                            .weight(1f)
                            .height(48.dp)
                            .testTag("confirm_cancel_booking_button")
                    ) {
                        if (isBusy) CircularProgressIndicator(Modifier.size(18.dp), color = Color.White, strokeWidth = 2.dp)
                        else Text("تأكيد الإلغاء", color = Color.White, fontWeight = FontWeight.Bold)
                    }
                }
            }
            "review" -> {
                Text("تقييم الرحلة", fontWeight = FontWeight.Bold, color = BrandNavy, fontSize = 15.sp)
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.Center
                ) {
                    (1..5).forEach { star ->
                        IconButton(
                            onClick = { rating = star },
                            modifier = Modifier.testTag("review_star_$star")
                        ) {
                            Icon(
                                imageVector = if (star <= rating) Icons.Filled.Star else Icons.Outlined.StarBorder,
                                contentDescription = "تقييم $star من 5",
                                tint = BrandGold,
                                modifier = Modifier.size(32.dp)
                            )
                        }
                    }
                }
                OutlinedTextField(
                    value = reviewComment,
                    onValueChange = { reviewComment = it },
                    label = { Text("اكتب ملاحظاتك (اختياري)") },
                    minLines = 2,
                    shape = RoundedCornerShape(14.dp),
                    modifier = Modifier
                        .fillMaxWidth()
                        .testTag("review_comment_input")
                )
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    OutlinedButton(
                        onClick = { mode = "info" },
                        shape = RoundedCornerShape(14.dp),
                        modifier = Modifier.weight(1f).height(48.dp)
                    ) {
                        Text("رجوع")
                    }
                    Button(
                        onClick = { onSubmitReview(rating, reviewComment) },
                        enabled = !isBusy,
                        shape = RoundedCornerShape(14.dp),
                        colors = ButtonDefaults.buttonColors(containerColor = BrandNavy),
                        modifier = Modifier
                            .weight(1f)
                            .height(48.dp)
                            .testTag("submit_review_button")
                    ) {
                        if (isBusy) CircularProgressIndicator(Modifier.size(18.dp), color = Color.White, strokeWidth = 2.dp)
                        else Text("إرسال التقييم", color = Color.White, fontWeight = FontWeight.Bold)
                    }
                }
            }
            else -> {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    OutlinedButton(
                        onClick = { mode = "review" },
                        shape = RoundedCornerShape(14.dp),
                        modifier = Modifier
                            .weight(1f)
                            .height(48.dp)
                            .testTag("open_review_form_button")
                    ) {
                        Icon(Icons.Filled.Star, contentDescription = null, tint = BrandGold, modifier = Modifier.size(18.dp))
                        Spacer(Modifier.width(4.dp))
                        Text("تقييم الرحلة", color = BrandNavy, fontWeight = FontWeight.SemiBold)
                    }
                    OutlinedButton(
                        onClick = { mode = "cancel" },
                        shape = RoundedCornerShape(14.dp),
                        modifier = Modifier
                            .weight(1f)
                            .height(48.dp)
                            .testTag("open_cancel_form_button")
                    ) {
                        Icon(Icons.Filled.Cancel, contentDescription = null, tint = StatusError, modifier = Modifier.size(18.dp))
                        Spacer(Modifier.width(4.dp))
                        Text("إلغاء الحجز", color = StatusError, fontWeight = FontWeight.SemiBold)
                    }
                }
                Button(
                    onClick = onClose,
                    shape = RoundedCornerShape(16.dp),
                    colors = ButtonDefaults.buttonColors(containerColor = BrandNavy),
                    modifier = Modifier.fillMaxWidth().height(50.dp)
                ) {
                    Text("إغلاق", color = Color.White, fontWeight = FontWeight.Bold)
                }
            }
        }
        Spacer(Modifier.height(18.dp))
    }
}

@Composable
private fun BookingInfoLine(label: String, value: String) {
    Row(
        modifier = Modifier.fillMaxWidth(),
        horizontalArrangement = Arrangement.SpaceBetween
    ) {
        Text(label, fontSize = 13.sp, color = MaterialTheme.colorScheme.onSurfaceVariant)
        Text(value, fontSize = 13.5.sp, fontWeight = FontWeight.Bold, color = BrandNavy)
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
                    Text(buttonLabel, color = Color.White)
                }
            }
        }
    }
}
