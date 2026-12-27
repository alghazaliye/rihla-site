package com.example.ui.screens

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.Image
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
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.ConfirmationNumber
import androidx.compose.material.icons.filled.DirectionsBus
import androidx.compose.material.icons.filled.QrCode2
import androidx.compose.material.icons.filled.VerifiedUser
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.FilterChip
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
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
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import coil.compose.AsyncImage
import com.example.R
import com.example.core.validation.SeatLayoutCalculator
import com.example.core.validation.Validators
import com.example.domain.model.TicketRecord
import com.example.ui.components.EmptyStateCard
import com.example.ui.components.InlineErrorBanner
import com.example.ui.components.LoadingSkeletonList
import com.example.ui.components.LtrOutlinedTextField
import com.example.ui.components.NetworkErrorState
import com.example.ui.components.QrCodeGenerator
import com.example.ui.components.RihlaPrimaryButton
import com.example.ui.components.RihlaTopAppBar
import com.example.ui.theme.LocalRihlaSemanticColors
import com.example.ui.viewmodel.BookingsUiState

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun TicketsScreen(
    state: BookingsUiState,
    isArabic: Boolean,
    onLoadTickets: (
        status: String?,
        bookingFrom: String?,
        bookingTo: String?,
        travelFrom: String?,
        travelTo: String?,
    ) -> Unit,
    onOpenTicketDetail: (String) -> Unit,
    onBack: () -> Unit,
) {
    var selectedStatus by remember { mutableStateOf(state.ticketStatusFilter ?: "all") }
    var bookingDateFrom by remember { mutableStateOf(state.bookingDateFrom) }
    var bookingDateTo by remember { mutableStateOf(state.bookingDateTo) }
    var travelDateFrom by remember { mutableStateOf(state.travelDateFrom) }
    var travelDateTo by remember { mutableStateOf(state.travelDateTo) }

    LaunchedEffect(Unit) {
        onLoadTickets(
            selectedStatus.takeIf { it != "all" },
            bookingDateFrom.ifBlank { null },
            bookingDateTo.ifBlank { null },
            travelDateFrom.ifBlank { null },
            travelDateTo.ifBlank { null },
        )
    }

    val statusOptions = listOf(
        "all" to (if (isArabic) "الكل" else "All"),
        "active" to (if (isArabic) "نشطة" else "Active"),
        "used" to (if (isArabic) "مستخدمة" else "Used"),
        "cancelled" to (if (isArabic) "ملغاة" else "Cancelled"),
        "void" to (if (isArabic) "لاغية" else "Void"),
        "expired" to (if (isArabic) "منتهية" else "Expired"),
    )

    Scaffold(
        topBar = {
            RihlaTopAppBar(
                title = stringResource(R.string.my_tickets_title),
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
                    .fillMaxSize()
                    .padding(horizontal = 16.dp, vertical = 12.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp),
            ) {
                FlowRow(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalArrangement = Arrangement.spacedBy(6.dp),
                ) {
                    statusOptions.forEach { (key, label) ->
                        FilterChip(
                            selected = selectedStatus == key,
                            onClick = {
                                selectedStatus = key
                                onLoadTickets(
                                    key.takeIf { it != "all" },
                                    bookingDateFrom.ifBlank { null },
                                    bookingDateTo.ifBlank { null },
                                    travelDateFrom.ifBlank { null },
                                    travelDateTo.ifBlank { null },
                                )
                            },
                            label = { Text(label) },
                            modifier = Modifier.testTag("ticket_status_chip_$key"),
                        )
                    }
                }

                Card(
                    modifier = Modifier.fillMaxWidth(),
                    shape = MaterialTheme.shapes.medium,
                    colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
                    border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
                ) {
                    Column(
                        modifier = Modifier.padding(12.dp),
                        verticalArrangement = Arrangement.spacedBy(8.dp),
                    ) {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.spacedBy(8.dp),
                        ) {
                            LtrOutlinedTextField(
                                value = travelDateFrom,
                                onValueChange = { travelDateFrom = Validators.normalizeAsciiDigits(it).replace('/', '-') },
                                label = if (isArabic) "تاريخ السفر من" else "Travel From",
                                placeholder = "YYYY-MM-DD",
                                keyboardType = KeyboardType.Number,
                                modifier = Modifier.weight(1f),
                                testTag = "tickets_travel_from_input",
                            )
                            LtrOutlinedTextField(
                                value = travelDateTo,
                                onValueChange = { travelDateTo = Validators.normalizeAsciiDigits(it).replace('/', '-') },
                                label = if (isArabic) "تاريخ السفر إلى" else "Travel To",
                                placeholder = "YYYY-MM-DD",
                                keyboardType = KeyboardType.Number,
                                modifier = Modifier.weight(1f),
                                testTag = "tickets_travel_to_input",
                            )
                        }
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.spacedBy(8.dp),
                        ) {
                            LtrOutlinedTextField(
                                value = bookingDateFrom,
                                onValueChange = { bookingDateFrom = Validators.normalizeAsciiDigits(it).replace('/', '-') },
                                label = if (isArabic) "تاريخ الحجز من" else "Booked From",
                                placeholder = "YYYY-MM-DD",
                                keyboardType = KeyboardType.Number,
                                modifier = Modifier.weight(1f),
                                testTag = "tickets_booking_from_input",
                            )
                            LtrOutlinedTextField(
                                value = bookingDateTo,
                                onValueChange = { bookingDateTo = Validators.normalizeAsciiDigits(it).replace('/', '-') },
                                label = if (isArabic) "تاريخ الحجز إلى" else "Booked To",
                                placeholder = "YYYY-MM-DD",
                                keyboardType = KeyboardType.Number,
                                modifier = Modifier.weight(1f),
                                testTag = "tickets_booking_to_input",
                            )
                        }
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically,
                        ) {
                            TextButton(
                                onClick = {
                                    selectedStatus = "all"
                                    bookingDateFrom = ""
                                    bookingDateTo = ""
                                    travelDateFrom = ""
                                    travelDateTo = ""
                                    onLoadTickets(null, null, null, null, null)
                                },
                                modifier = Modifier.testTag("tickets_clear_filters_button"),
                            ) {
                                Text(if (isArabic) "مسح الفلاتر" else "Clear Filters")
                            }
                            RihlaPrimaryButton(
                                text = if (isArabic) "تطبيق الفلترة" else "Apply Filters",
                                onClick = {
                                    onLoadTickets(
                                        selectedStatus.takeIf { it != "all" },
                                        bookingDateFrom.ifBlank { null },
                                        bookingDateTo.ifBlank { null },
                                        travelDateFrom.ifBlank { null },
                                        travelDateTo.ifBlank { null },
                                    )
                                },
                                modifier = Modifier.widthIn(min = 130.dp),
                                testTag = "tickets_apply_filters_button",
                            )
                        }
                    }
                }

                when {
                    state.isLoadingAllTickets -> LoadingSkeletonList(count = 3)
                    state.allTicketsError != null -> NetworkErrorState(
                        message = state.allTicketsError,
                        onRetry = {
                            onLoadTickets(
                                selectedStatus.takeIf { it != "all" },
                                bookingDateFrom.ifBlank { null },
                                bookingDateTo.ifBlank { null },
                                travelDateFrom.ifBlank { null },
                                travelDateTo.ifBlank { null },
                            )
                        },
                    )
                    state.allTickets.isEmpty() -> EmptyStateCard(
                        title = if (isArabic) "لا توجد تذاكر مطابقة" else "No matching tickets",
                        subtitle = if (isArabic) {
                            "لم يتم العثور على تذاكر ضمن نطاق البحث المحدد."
                        } else {
                            "No electronic tickets found for the selected filters."
                        },
                    )
                    else -> {
                        LazyColumn(
                            verticalArrangement = Arrangement.spacedBy(10.dp),
                            contentPadding = PaddingValues(bottom = 24.dp),
                        ) {
                            items(state.allTickets, key = { it.id }) { ticket ->
                                TicketListCard(
                                    ticket = ticket,
                                    isArabic = isArabic,
                                    onClick = { onOpenTicketDetail(ticket.id) },
                                )
                            }
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun TicketListCard(
    ticket: TicketRecord,
    isArabic: Boolean,
    onClick: () -> Unit,
) {
    Card(
        modifier = Modifier
            .fillMaxWidth()
            .clickable(onClick = onClick)
            .testTag("ticket_card_${ticket.id}"),
        shape = MaterialTheme.shapes.large,
        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
    ) {
        Column(
            modifier = Modifier.padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp),
                ) {
                    Icon(Icons.Filled.ConfirmationNumber, contentDescription = null, tint = MaterialTheme.colorScheme.primary)
                    Text(
                        text = "#${ticket.ticketNumber}",
                        style = MaterialTheme.typography.titleMedium,
                        fontWeight = FontWeight.Bold,
                    )
                }
                Surface(
                    shape = RoundedCornerShape(50),
                    color = MaterialTheme.colorScheme.primaryContainer,
                ) {
                    Text(
                        text = com.example.domain.model.BookingFormatters.ticketStatusLabel(ticket.status, isArabic),
                        style = MaterialTheme.typography.labelSmall,
                        color = MaterialTheme.colorScheme.onPrimaryContainer,
                        fontWeight = FontWeight.Bold,
                        modifier = Modifier.padding(horizontal = 10.dp, vertical = 4.dp),
                    )
                }
            }
            if (ticket.routeSummary.isNotBlank()) {
                Text(ticket.routeSummary, style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold)
            }
            Text(
                text = "${ticket.passengerName} • ${if (isArabic) "مقعد ${SeatLayoutCalculator.formatSeatDisplay(ticket.seatNumber, true)}" else "Seat ${ticket.seatNumber}"}",
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
            if (ticket.companyName.isNotBlank() || ticket.departureTime.isNotBlank()) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp),
                ) {
                    Icon(Icons.Filled.DirectionsBus, contentDescription = null, modifier = Modifier.size(15.dp), tint = MaterialTheme.colorScheme.primary)
                    Text(
                        text = listOf(ticket.companyName, ticket.departureTime).filter { it.isNotBlank() }.joinToString(" • "),
                        style = MaterialTheme.typography.labelMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                    )
                }
            }
        }
    }
}

@Composable
fun TicketDetailScreen(
    ticketId: String,
    state: BookingsUiState,
    isArabic: Boolean,
    onLoadTicket: (String) -> Unit,
    onVerifyQr: (String) -> Unit,
    onBack: () -> Unit,
) {
    val semantic = LocalRihlaSemanticColors.current
    val template = state.ticketTemplate

    LaunchedEffect(ticketId) {
        onLoadTicket(ticketId)
    }

    Scaffold(
        topBar = {
            RihlaTopAppBar(
                title = template.titleAr.takeIf { isArabic && it.isNotBlank() }
                    ?: template.titleEn.takeIf { !isArabic && it.isNotBlank() }
                    ?: stringResource(R.string.ticket_detail_title),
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
                    state.isLoadingTicket -> LoadingSkeletonList(count = 2)
                    state.selectedTicketDetail == null -> NetworkErrorState(
                        message = state.allTicketsError ?: if (isArabic) "تعذر تحميل التذكرة" else "Unable to load ticket",
                        onRetry = { onLoadTicket(ticketId) },
                    )
                    else -> {
                        val ticket = state.selectedTicketDetail
                        Card(
                            modifier = Modifier.fillMaxWidth(),
                            shape = MaterialTheme.shapes.large,
                            colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
                            border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
                        ) {
                            Column(
                                modifier = Modifier.padding(18.dp),
                                verticalArrangement = Arrangement.spacedBy(10.dp),
                            ) {
                                if (template.headerText.isNotBlank()) {
                                    Text(
                                        text = template.headerText,
                                        style = MaterialTheme.typography.labelMedium,
                                        color = MaterialTheme.colorScheme.primary,
                                        fontWeight = FontWeight.Bold,
                                    )
                                }

                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    horizontalArrangement = Arrangement.SpaceBetween,
                                    verticalAlignment = Alignment.CenterVertically,
                                ) {
                                    Text(
                                        text = "#${ticket.ticketNumber}",
                                        style = MaterialTheme.typography.titleLarge,
                                        fontWeight = FontWeight.Bold,
                                    )
                                    Surface(
                                        shape = RoundedCornerShape(50),
                                        color = MaterialTheme.colorScheme.primaryContainer,
                                    ) {
                                        Text(
                                            text = com.example.domain.model.BookingFormatters.ticketStatusLabel(ticket.status, isArabic),
                                            style = MaterialTheme.typography.labelSmall,
                                            color = MaterialTheme.colorScheme.onPrimaryContainer,
                                            fontWeight = FontWeight.Bold,
                                            modifier = Modifier.padding(horizontal = 10.dp, vertical = 4.dp),
                                        )
                                    }
                                }

                                if (ticket.routeSummary.isNotBlank()) {
                                    Text(
                                        text = ticket.routeSummary,
                                        style = MaterialTheme.typography.titleMedium,
                                        fontWeight = FontWeight.SemiBold,
                                    )
                                }

                                HorizontalDivider()

                                if (template.showPassengerName && ticket.passengerName.isNotBlank()) {
                                    TicketInfoRow(
                                        label = if (isArabic) "المسافر" else "Passenger",
                                        value = ticket.passengerName,
                                    )
                                }
                                if (template.showSeatNumber && ticket.seatNumber.isNotBlank()) {
                                    TicketInfoRow(
                                        label = if (isArabic) "المقعد" else "Seat",
                                        value = SeatLayoutCalculator.formatSeatDisplay(ticket.seatNumber, isArabic),
                                    )
                                }
                                if (template.showCompanyName && ticket.companyName.isNotBlank()) {
                                    TicketInfoRow(
                                        label = if (isArabic) "الشركة الناقلة" else "Carrier",
                                        value = ticket.companyName,
                                    )
                                }
                                if (template.showBookingNumber && ticket.bookingNumber.isNotBlank()) {
                                    TicketInfoRow(
                                        label = if (isArabic) "رقم الحجز" else "Booking #",
                                        value = ticket.bookingNumber,
                                    )
                                }
                                if (template.showPrice && ticket.amount != null) {
                                    TicketInfoRow(
                                        label = if (isArabic) "السعر" else "Price",
                                        value = "${ticket.amount} ${ticket.currencyCode}".trim(),
                                    )
                                }
                                if (template.showPaymentStatus && ticket.paymentStatus.isNotBlank()) {
                                    TicketInfoRow(
                                        label = if (isArabic) "حالة الدفع" else "Payment Status",
                                        value = com.example.domain.model.BookingFormatters.paymentStatusLabel(ticket.paymentStatus, isArabic),
                                    )
                                }
                                if (ticket.departureTime.isNotBlank()) {
                                    TicketInfoRow(
                                        label = if (isArabic) "موعد الانطلاق" else "Departure",
                                        value = ticket.departureTime,
                                    )
                                }

                                if (template.showQr) {
                                    Spacer(Modifier.height(6.dp))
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
                                        Box(modifier = Modifier.padding(16.dp), contentAlignment = Alignment.Center) {
                                            when {
                                                !ticket.qrImageUrl.isNullOrBlank() -> AsyncImage(
                                                    model = ticket.qrImageUrl,
                                                    contentDescription = if (isArabic) "رمز QR للتذكرة" else "Ticket QR code",
                                                    modifier = Modifier.size(196.dp),
                                                    contentScale = ContentScale.Fit,
                                                )
                                                qrBitmap != null -> Image(
                                                    bitmap = qrBitmap.asImageBitmap(),
                                                    contentDescription = if (isArabic) "رمز QR للتذكرة" else "Ticket QR code",
                                                    modifier = Modifier.size(196.dp).testTag("ticket_detail_qr_bitmap"),
                                                    contentScale = ContentScale.Fit,
                                                )
                                                else -> Icon(Icons.Filled.QrCode2, contentDescription = null, modifier = Modifier.size(96.dp), tint = semantic.qrInk)
                                            }
                                        }
                                    }

                                    if (!ticket.qrPayload.isNullOrBlank()) {
                                        OutlinedButton(
                                            onClick = { onVerifyQr(ticket.qrPayload) },
                                            enabled = !state.isVerifyingQr,
                                            modifier = Modifier
                                                .fillMaxWidth()
                                                .minimumInteractiveComponentSize()
                                                .testTag("ticket_detail_verify_qr_button"),
                                        ) {
                                            Icon(Icons.Filled.VerifiedUser, contentDescription = null, modifier = Modifier.size(18.dp))
                                            Spacer(Modifier.width(8.dp))
                                            Text(
                                                if (state.isVerifyingQr) stringResource(R.string.loading)
                                                else if (isArabic) "التحقق من صلاحية الرمز" else "Verify QR with Server",
                                            )
                                        }
                                    }

                                    state.verifiedTicket?.let { verified ->
                                        Surface(
                                            shape = MaterialTheme.shapes.small,
                                            color = semantic.successContainer,
                                        ) {
                                            Text(
                                                text = if (isArabic) "تذكرة صالحة ✓ (${verified.ticketNumber})" else "Valid Ticket ✓ (${verified.ticketNumber})",
                                                color = semantic.success,
                                                style = MaterialTheme.typography.bodySmall,
                                                fontWeight = FontWeight.Bold,
                                                modifier = Modifier.fillMaxWidth().padding(10.dp),
                                            )
                                        }
                                    }
                                    InlineErrorBanner(message = state.qrVerifyError)
                                }

                                if (template.footerText.isNotBlank()) {
                                    HorizontalDivider()
                                    Text(
                                        text = template.footerText,
                                        style = MaterialTheme.typography.labelSmall,
                                        color = MaterialTheme.colorScheme.onSurfaceVariant,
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
private fun TicketInfoRow(label: String, value: String) {
    Row(
        modifier = Modifier.fillMaxWidth(),
        horizontalArrangement = Arrangement.SpaceBetween,
    ) {
        Text(label, style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
        Text(value, style = MaterialTheme.typography.bodyMedium, fontWeight = FontWeight.SemiBold)
    }
}
