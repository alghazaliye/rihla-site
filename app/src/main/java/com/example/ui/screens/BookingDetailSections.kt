package com.example.ui.screens

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.AccountBalance
import androidx.compose.material.icons.filled.CalendarMonth
import androidx.compose.material.icons.filled.Check
import androidx.compose.material.icons.filled.ContentCopy
import androidx.compose.material.icons.filled.DirectionsBus
import androidx.compose.material.icons.filled.ErrorOutline
import androidx.compose.material.icons.filled.EventSeat
import androidx.compose.material.icons.filled.Groups
import androidx.compose.material.icons.filled.Info
import androidx.compose.material.icons.filled.Payments
import androidx.compose.material.icons.filled.Person
import androidx.compose.material.icons.filled.ReceiptLong
import androidx.compose.material.icons.filled.Schedule
import androidx.compose.material.icons.filled.Share
import androidx.compose.material.icons.filled.SwapHoriz
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.minimumInteractiveComponentSize
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import com.example.R
import com.example.core.validation.SeatLayoutCalculator
import com.example.domain.model.BookingFormatters
import com.example.domain.model.BookingRecord
import com.example.domain.model.BookingRequestRecord
import com.example.domain.model.BookingStatus
import com.example.domain.model.FeePolicy
import com.example.ui.components.BookingStatusChip
import com.example.ui.components.InlineErrorBanner
import com.example.ui.components.RihlaPrimaryButton
import com.example.ui.components.TripCardFormatters
import com.example.ui.theme.LocalRihlaSemanticColors

@OptIn(ExperimentalLayoutApi::class)
@Composable
internal fun BookingDetailHeroCard(
    booking: BookingRecord,
    isArabic: Boolean,
    copiedBooking: Boolean,
    onCopyBookingNumber: () -> Unit,
    onShareBooking: () -> Unit,
) {
    val semantic = LocalRihlaSemanticColors.current
    val accentColor = when (booking.status) {
        BookingStatus.CONFIRMED, BookingStatus.COMPLETED -> semantic.success
        BookingStatus.PENDING -> semantic.warning
        BookingStatus.REJECTED, BookingStatus.CANCELLED, BookingStatus.EXPIRED -> semantic.error
        BookingStatus.UNKNOWN -> MaterialTheme.colorScheme.outline
    }

    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(20.dp),
        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
    ) {
        Column(modifier = Modifier.fillMaxWidth()) {
            // Subtle semantic status top accent bar
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .height(5.dp)
                    .background(accentColor),
            )

            Column(
                modifier = Modifier.padding(16.dp),
                verticalArrangement = Arrangement.spacedBy(14.dp),
            ) {
                // Booking number & localized status chip
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.Top,
                ) {
                    Column(
                        modifier = Modifier.weight(1f),
                        verticalArrangement = Arrangement.spacedBy(2.dp),
                    ) {
                        Text(
                            text = if (isArabic) "رقم الحجز" else "Booking Number",
                            style = MaterialTheme.typography.labelMedium,
                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                        )
                        Text(
                            text = "#${booking.bookingNumber}",
                            style = MaterialTheme.typography.headlineSmall,
                            fontWeight = FontWeight.Bold,
                            color = MaterialTheme.colorScheme.onSurface,
                        )
                    }
                    Spacer(Modifier.width(8.dp))
                    BookingStatusChip(
                        status = booking.status,
                        label = booking.statusLabel,
                        isArabic = isArabic,
                    )
                }

                // Route visual block
                BookingRouteHighlightBox(
                    routeSummary = booking.routeSummary,
                    carrierName = booking.carrierName,
                    isArabic = isArabic,
                )

                // Schedule metadata pills
                FlowRow(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    if (booking.travelDate.isNotBlank()) {
                        BookingMetaPill(
                            icon = Icons.Filled.CalendarMonth,
                            label = if (isArabic) "تاريخ السفر" else "Travel Date",
                            value = booking.travelDate,
                        )
                    }
                    if (booking.departureTime.isNotBlank()) {
                        BookingMetaPill(
                            icon = Icons.Filled.Schedule,
                            label = if (isArabic) "الانطلاق" else "Departure",
                            value = booking.departureTime,
                        )
                    }
                    if (booking.status == BookingStatus.PENDING && !booking.heldUntil.isNullOrBlank()) {
                        BookingMetaPill(
                            icon = Icons.Filled.Schedule,
                            label = if (isArabic) "صالح حتى" else "Held Until",
                            value = booking.heldUntil,
                            containerColor = semantic.warningContainer,
                            contentColor = semantic.warning,
                        )
                    }
                }

                // Server message notice
                booking.serverMessage?.takeIf { it.isNotBlank() }?.let { msg ->
                    Surface(
                        shape = RoundedCornerShape(12.dp),
                        color = MaterialTheme.colorScheme.primaryContainer.copy(alpha = 0.35f),
                        border = BorderStroke(0.5.dp, MaterialTheme.colorScheme.primary.copy(alpha = 0.25f)),
                    ) {
                        Row(
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(12.dp),
                            verticalAlignment = Alignment.Top,
                            horizontalArrangement = Arrangement.spacedBy(8.dp),
                        ) {
                            Icon(
                                imageVector = Icons.Filled.Info,
                                contentDescription = null,
                                tint = MaterialTheme.colorScheme.primary,
                                modifier = Modifier.size(18.dp),
                            )
                            Text(
                                text = msg,
                                style = MaterialTheme.typography.bodySmall,
                                color = MaterialTheme.colorScheme.onSurface,
                            )
                        }
                    }
                }

                // Cancellation / Rejection reason callout
                booking.cancellationReason?.takeIf { it.isNotBlank() }?.let { reason ->
                    Surface(
                        shape = RoundedCornerShape(12.dp),
                        color = semantic.errorContainer,
                        border = BorderStroke(0.5.dp, semantic.error.copy(alpha = 0.3f)),
                    ) {
                        Row(
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(12.dp),
                            verticalAlignment = Alignment.Top,
                            horizontalArrangement = Arrangement.spacedBy(8.dp),
                        ) {
                            Icon(
                                imageVector = Icons.Filled.ErrorOutline,
                                contentDescription = null,
                                tint = semantic.error,
                                modifier = Modifier.size(18.dp),
                            )
                            Column(verticalArrangement = Arrangement.spacedBy(2.dp)) {
                                Text(
                                    text = if (isArabic) "سبب الإلغاء / الرفض" else "Cancellation / Rejection Reason",
                                    style = MaterialTheme.typography.labelMedium,
                                    color = semantic.error,
                                    fontWeight = FontWeight.Bold,
                                )
                                Text(
                                    text = reason,
                                    style = MaterialTheme.typography.bodySmall,
                                    color = semantic.error,
                                )
                            }
                        }
                    }
                }

                // Copy & Share action row
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(10.dp),
                ) {
                    OutlinedButton(
                        onClick = onCopyBookingNumber,
                        modifier = Modifier
                            .weight(1f)
                            .minimumInteractiveComponentSize()
                            .testTag("copy_booking_number_button"),
                    ) {
                        Icon(
                            imageVector = if (copiedBooking) Icons.Filled.Check else Icons.Filled.ContentCopy,
                            contentDescription = null,
                            modifier = Modifier.size(16.dp),
                        )
                        Spacer(Modifier.width(6.dp))
                        Text(
                            text = when {
                                copiedBooking -> if (isArabic) "تم النسخ" else "Copied"
                                else -> if (isArabic) "نسخ الرقم" else "Copy Number"
                            },
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis,
                        )
                    }
                    OutlinedButton(
                        onClick = onShareBooking,
                        modifier = Modifier
                            .weight(1f)
                            .minimumInteractiveComponentSize()
                            .testTag("share_booking_button"),
                    ) {
                        Icon(
                            imageVector = Icons.Filled.Share,
                            contentDescription = null,
                            modifier = Modifier.size(16.dp),
                        )
                        Spacer(Modifier.width(6.dp))
                        Text(
                            text = if (isArabic) "مشاركة" else "Share",
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis,
                        )
                    }
                }
            }
        }
    }
}

@Composable
private fun BookingRouteHighlightBox(
    routeSummary: String,
    carrierName: String,
    isArabic: Boolean,
) {
    val parts = routeSummary
        .split("←", "→", "->", "—", "–")
        .map { it.trim() }
        .filter { it.isNotEmpty() }

    Surface(
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(14.dp),
        color = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.45f),
    ) {
        Column(
            modifier = Modifier.padding(14.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp),
        ) {
            if (parts.size == 2) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(10.dp),
                ) {
                    Column(
                        modifier = Modifier.weight(1f),
                        horizontalAlignment = Alignment.Start,
                    ) {
                        Text(
                            text = if (isArabic) "من" else "From",
                            style = MaterialTheme.typography.labelSmall,
                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                        )
                        Text(
                            text = parts[0],
                            style = MaterialTheme.typography.titleMedium,
                            fontWeight = FontWeight.Bold,
                            maxLines = 2,
                            overflow = TextOverflow.Ellipsis,
                        )
                    }

                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(4.dp),
                    ) {
                        Box(
                            modifier = Modifier
                                .size(7.dp)
                                .clip(CircleShape)
                                .background(MaterialTheme.colorScheme.primary),
                        )
                        Box(
                            modifier = Modifier
                                .width(18.dp)
                                .height(1.5.dp)
                                .background(MaterialTheme.colorScheme.primary.copy(alpha = 0.45f)),
                        )
                        Icon(
                            imageVector = Icons.Filled.DirectionsBus,
                            contentDescription = null,
                            tint = MaterialTheme.colorScheme.primary,
                            modifier = Modifier.size(18.dp),
                        )
                        Box(
                            modifier = Modifier
                                .width(18.dp)
                                .height(1.5.dp)
                                .background(MaterialTheme.colorScheme.primary.copy(alpha = 0.45f)),
                        )
                        Box(
                            modifier = Modifier
                                .size(7.dp)
                                .clip(CircleShape)
                                .background(MaterialTheme.colorScheme.secondary),
                        )
                    }

                    Column(
                        modifier = Modifier.weight(1f),
                        horizontalAlignment = Alignment.End,
                    ) {
                        Text(
                            text = if (isArabic) "إلى" else "To",
                            style = MaterialTheme.typography.labelSmall,
                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                        )
                        Text(
                            text = parts[1],
                            style = MaterialTheme.typography.titleMedium,
                            fontWeight = FontWeight.Bold,
                            textAlign = TextAlign.End,
                            maxLines = 2,
                            overflow = TextOverflow.Ellipsis,
                        )
                    }
                }
            } else if (routeSummary.isNotBlank()) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    Icon(
                        imageVector = Icons.Filled.DirectionsBus,
                        contentDescription = null,
                        tint = MaterialTheme.colorScheme.primary,
                        modifier = Modifier.size(20.dp),
                    )
                    Text(
                        text = routeSummary,
                        style = MaterialTheme.typography.titleMedium,
                        fontWeight = FontWeight.Bold,
                    )
                }
            }

            if (carrierName.isNotBlank()) {
                HorizontalDivider(color = MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.7f))
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp),
                ) {
                    Icon(
                        imageVector = Icons.Filled.DirectionsBus,
                        contentDescription = null,
                        tint = MaterialTheme.colorScheme.onSurfaceVariant,
                        modifier = Modifier.size(16.dp),
                    )
                    Text(
                        text = if (isArabic) "الشركة الناقلة:" else "Carrier:",
                        style = MaterialTheme.typography.labelSmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                    )
                    Text(
                        text = carrierName,
                        style = MaterialTheme.typography.bodySmall,
                        fontWeight = FontWeight.SemiBold,
                        color = MaterialTheme.colorScheme.onSurface,
                    )
                }
            }
        }
    }
}

@Composable
private fun BookingMetaPill(
    icon: ImageVector,
    label: String,
    value: String,
    containerColor: Color = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.5f),
    contentColor: Color = MaterialTheme.colorScheme.onSurface,
) {
    Surface(
        shape = RoundedCornerShape(10.dp),
        color = containerColor,
    ) {
        Row(
            modifier = Modifier.padding(horizontal = 10.dp, vertical = 7.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(6.dp),
        ) {
            Icon(
                imageVector = icon,
                contentDescription = null,
                tint = if (contentColor == MaterialTheme.colorScheme.onSurface) {
                    MaterialTheme.colorScheme.primary
                } else {
                    contentColor
                },
                modifier = Modifier.size(15.dp),
            )
            Column {
                Text(
                    text = label,
                    style = MaterialTheme.typography.labelSmall,
                    color = contentColor.copy(alpha = 0.75f),
                )
                Text(
                    text = value,
                    style = MaterialTheme.typography.labelMedium,
                    fontWeight = FontWeight.Bold,
                    color = contentColor,
                )
            }
        }
    }
}

@Composable
internal fun BookingPassengersCard(
    booking: BookingRecord,
    isArabic: Boolean,
) {
    val count = maxOf(booking.passengerNames.size, booking.seatNumbers.size)
    if (count == 0) return

    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(20.dp),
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
                    Icon(
                        imageVector = Icons.Filled.Groups,
                        contentDescription = null,
                        tint = MaterialTheme.colorScheme.primary,
                    )
                    Text(
                        text = if (isArabic) "المسافرون والمقاعد" else "Passengers & Seats",
                        style = MaterialTheme.typography.titleMedium,
                        fontWeight = FontWeight.Bold,
                    )
                }
                Surface(
                    shape = RoundedCornerShape(50),
                    color = MaterialTheme.colorScheme.primaryContainer,
                ) {
                    val countText = if (isArabic) {
                        "${SeatLayoutCalculator.toArabicNumerals(count.toString())} مسافر"
                    } else {
                        "$count passenger${if (count > 1) "s" else ""}"
                    }
                    Text(
                        text = countText,
                        style = MaterialTheme.typography.labelSmall,
                        color = MaterialTheme.colorScheme.onPrimaryContainer,
                        fontWeight = FontWeight.Bold,
                        modifier = Modifier.padding(horizontal = 10.dp, vertical = 4.dp),
                    )
                }
            }

            for (index in 0 until count) {
                if (index > 0) {
                    HorizontalDivider(color = MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.6f))
                }
                val name = booking.passengerNames.getOrNull(index)?.takeIf { it.isNotBlank() }
                    ?: if (isArabic) "مسافر ${SeatLayoutCalculator.toArabicNumerals((index + 1).toString())}" else "Passenger ${index + 1}"
                val seat = booking.seatNumbers.getOrNull(index)?.takeIf { it.isNotBlank() }

                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Row(
                        modifier = Modifier.weight(1f),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(10.dp),
                    ) {
                        Box(
                            modifier = Modifier
                                .size(34.dp)
                                .clip(CircleShape)
                                .background(MaterialTheme.colorScheme.surfaceVariant),
                            contentAlignment = Alignment.Center,
                        ) {
                            Icon(
                                imageVector = Icons.Filled.Person,
                                contentDescription = null,
                                tint = MaterialTheme.colorScheme.onSurfaceVariant,
                                modifier = Modifier.size(18.dp),
                            )
                        }
                        Text(
                            text = name,
                            style = MaterialTheme.typography.bodyMedium,
                            fontWeight = FontWeight.SemiBold,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis,
                        )
                    }
                    if (seat != null) {
                        Spacer(Modifier.width(8.dp))
                        Surface(
                            shape = RoundedCornerShape(10.dp),
                            color = MaterialTheme.colorScheme.secondaryContainer.copy(alpha = 0.65f),
                        ) {
                            Row(
                                modifier = Modifier.padding(horizontal = 10.dp, vertical = 6.dp),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(5.dp),
                            ) {
                                Icon(
                                    imageVector = Icons.Filled.EventSeat,
                                    contentDescription = null,
                                    tint = MaterialTheme.colorScheme.onSecondaryContainer,
                                    modifier = Modifier.size(14.dp),
                                )
                                Text(
                                    text = if (isArabic) {
                                        "مقعد ${SeatLayoutCalculator.formatSeatDisplay(seat, true)}"
                                    } else {
                                        "Seat $seat"
                                    },
                                    style = MaterialTheme.typography.labelMedium,
                                    fontWeight = FontWeight.Bold,
                                    color = MaterialTheme.colorScheme.onSecondaryContainer,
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
internal fun BookingPaymentSummaryCard(
    booking: BookingRecord,
    isArabic: Boolean,
    isCancellingBooking: Boolean,
    cancelBookingError: String?,
    onCompletePayment: () -> Unit,
    onOpenCancelDialog: () -> Unit,
) {
    val semantic = LocalRihlaSemanticColors.current
    val paymentStatusLabel = BookingFormatters.paymentStatusLabel(booking.paymentStatus, isArabic)
    val paymentChannelLabel = BookingFormatters.paymentChannelLabel(booking.paymentChannel, isArabic)
    val hasBankInfo = !booking.paymentBankName.isNullOrBlank() ||
        !booking.paymentBankAccount.isNullOrBlank() ||
        !booking.paymentReferenceNumber.isNullOrBlank()

    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(20.dp),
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
                    Icon(
                        imageVector = Icons.Filled.ReceiptLong,
                        contentDescription = null,
                        tint = MaterialTheme.colorScheme.primary,
                    )
                    Text(
                        text = if (isArabic) "ملخص الدفع والسعر" else "Payment & Fare Summary",
                        style = MaterialTheme.typography.titleMedium,
                        fontWeight = FontWeight.Bold,
                    )
                }
                if (paymentStatusLabel.isNotBlank()) {
                    val lower = booking.paymentStatus?.trim()?.lowercase().orEmpty()
                    val (bg, fg) = when (lower) {
                        "paid", "completed", "confirmed", "succeeded", "settled" ->
                            semantic.successContainer to semantic.success
                        "failed", "declined", "error", "expired", "cancelled", "canceled", "refunded" ->
                            semantic.errorContainer to semantic.error
                        else -> semantic.warningContainer to semantic.warning
                    }
                    Surface(
                        shape = RoundedCornerShape(50),
                        color = bg,
                    ) {
                        Text(
                            text = paymentStatusLabel,
                            style = MaterialTheme.typography.labelSmall,
                            color = fg,
                            fontWeight = FontWeight.Bold,
                            modifier = Modifier.padding(horizontal = 10.dp, vertical = 4.dp),
                        )
                    }
                }
            }

            if (paymentChannelLabel.isNotBlank()) {
                BookingDetailInfoRow(
                    label = if (isArabic) "طريقة الدفع" else "Payment Method",
                    value = paymentChannelLabel,
                    leadingIcon = Icons.Filled.Payments,
                )
            }

            if (hasBankInfo) {
                Surface(
                    shape = RoundedCornerShape(12.dp),
                    color = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.4f),
                ) {
                    Column(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(12.dp),
                        verticalArrangement = Arrangement.spacedBy(6.dp),
                    ) {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(6.dp),
                        ) {
                            Icon(
                                imageVector = Icons.Filled.AccountBalance,
                                contentDescription = null,
                                tint = MaterialTheme.colorScheme.primary,
                                modifier = Modifier.size(16.dp),
                            )
                            Text(
                                text = if (isArabic) "بيانات التحويل" else "Transfer Details",
                                style = MaterialTheme.typography.labelMedium,
                                fontWeight = FontWeight.Bold,
                            )
                        }
                        booking.paymentBankName?.takeIf { it.isNotBlank() }?.let {
                            BookingDetailInfoRow(
                                label = if (isArabic) "البنك" else "Bank",
                                value = it,
                            )
                        }
                        booking.paymentBankAccount?.takeIf { it.isNotBlank() }?.let {
                            BookingDetailInfoRow(
                                label = if (isArabic) "رقم الحساب" else "Account",
                                value = it,
                            )
                        }
                        booking.paymentReferenceNumber?.takeIf { it.isNotBlank() }?.let {
                            BookingDetailInfoRow(
                                label = if (isArabic) "رقم المرجع" else "Reference #",
                                value = it,
                            )
                        }
                    }
                }
            }

            if (booking.subtotalAmount != null && booking.subtotalAmount > 0.0) {
                BookingDetailInfoRow(
                    label = if (isArabic) "المبلغ قبل الضريبة" else "Subtotal",
                    value = TripCardFormatters.formatPrice(booking.subtotalAmount, booking.currencyCode),
                )
            }
            if (booking.taxAmount != null && booking.taxAmount > 0.0) {
                val taxLabel = if (booking.taxRate != null && booking.taxRate > 0.0) {
                    if (isArabic) "الضريبة (${booking.taxRate}%)" else "Tax (${booking.taxRate}%)"
                } else {
                    if (isArabic) "الضريبة" else "Tax"
                }
                BookingDetailInfoRow(
                    label = taxLabel,
                    value = TripCardFormatters.formatPrice(booking.taxAmount, booking.currencyCode),
                )
            }

            HorizontalDivider(color = MaterialTheme.colorScheme.outlineVariant)

            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Text(
                    text = if (isArabic) "الإجمالي الكلي" else "Total Amount",
                    style = MaterialTheme.typography.titleMedium,
                    fontWeight = FontWeight.Bold,
                )
                Text(
                    text = TripCardFormatters.formatPrice(booking.totalAmount, booking.currencyCode),
                    style = MaterialTheme.typography.titleLarge,
                    color = MaterialTheme.colorScheme.primary,
                    fontWeight = FontWeight.Bold,
                )
            }

            InlineErrorBanner(message = cancelBookingError)

            if (booking.status == BookingStatus.PENDING) {
                Spacer(Modifier.height(2.dp))
                RihlaPrimaryButton(
                    text = if (isArabic) "إكمال الدفع" else "Complete Payment",
                    onClick = onCompletePayment,
                    testTag = "complete_payment_button",
                )
                OutlinedButton(
                    onClick = onOpenCancelDialog,
                    enabled = !isCancellingBooking,
                    modifier = Modifier
                        .fillMaxWidth()
                        .minimumInteractiveComponentSize()
                        .testTag("cancel_booking_button"),
                    border = BorderStroke(1.dp, MaterialTheme.colorScheme.error),
                ) {
                    Text(
                        text = if (isCancellingBooking) {
                            stringResource(R.string.loading)
                        } else if (isArabic) {
                            "إلغاء الحجز"
                        } else {
                            "Cancel Booking"
                        },
                        color = MaterialTheme.colorScheme.error,
                    )
                }
            }
        }
    }
}

@Composable
internal fun BookingRequestsPolicyCard(
    booking: BookingRecord,
    feePolicy: FeePolicy?,
    requests: List<BookingRequestRecord>,
    requestMessage: String?,
    isArabic: Boolean,
    onOpenRequestDialog: () -> Unit,
) {
    val semantic = LocalRihlaSemanticColors.current

    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(20.dp),
        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
    ) {
        Column(
            modifier = Modifier.padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                Icon(
                    imageVector = Icons.Filled.SwapHoriz,
                    contentDescription = null,
                    tint = MaterialTheme.colorScheme.primary,
                )
                Text(
                    text = if (isArabic) "سياسة الرسوم وطلبات التعديل" else "Fee Policy & Requests",
                    style = MaterialTheme.typography.titleMedium,
                    fontWeight = FontWeight.Bold,
                )
            }

            feePolicy?.let { fee ->
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    FeeMetricTile(
                        modifier = Modifier.weight(1f),
                        label = if (isArabic) "رسوم الإلغاء" else "Cancel Fee",
                        value = "${fee.cancellationFeePercent}%",
                    )
                    FeeMetricTile(
                        modifier = Modifier.weight(1f),
                        label = if (isArabic) "إلغاء مجاني قبل" else "Free Window",
                        value = if (isArabic) "${fee.cancellationFreeHours} س" else "${fee.cancellationFreeHours}h",
                    )
                    FeeMetricTile(
                        modifier = Modifier.weight(1f),
                        label = if (isArabic) "رسوم التعديل" else "Change Fee",
                        value = "${fee.changeFeePercent}%",
                    )
                }
                if (fee.notes.isNotBlank()) {
                    Text(
                        text = fee.notes,
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                    )
                }
            }

            if (!requestMessage.isNullOrBlank()) {
                Surface(
                    shape = RoundedCornerShape(12.dp),
                    color = MaterialTheme.colorScheme.primaryContainer.copy(alpha = 0.45f),
                ) {
                    Text(
                        text = requestMessage,
                        style = MaterialTheme.typography.bodySmall,
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(12.dp),
                    )
                }
            }

            requests.forEach { req ->
                val reqStatusLower = req.status.trim().lowercase()
                val (badgeBg, badgeFg) = when (reqStatusLower) {
                    "approved", "accepted", "executed", "completed", "done" ->
                        semantic.successContainer to semantic.success
                    "rejected", "declined", "denied", "cancelled", "canceled" ->
                        semantic.errorContainer to semantic.error
                    else -> semantic.warningContainer to semantic.warning
                }
                Surface(
                    shape = RoundedCornerShape(12.dp),
                    color = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.45f),
                    border = BorderStroke(0.5.dp, MaterialTheme.colorScheme.outlineVariant),
                ) {
                    Column(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(12.dp),
                        verticalArrangement = Arrangement.spacedBy(6.dp),
                    ) {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically,
                        ) {
                            Text(
                                text = BookingFormatters.bookingRequestTypeLabel(req.requestType, isArabic),
                                style = MaterialTheme.typography.labelLarge,
                                fontWeight = FontWeight.Bold,
                            )
                            Surface(
                                shape = RoundedCornerShape(50),
                                color = badgeBg,
                            ) {
                                Text(
                                    text = BookingFormatters.bookingRequestStatusLabel(req.status, isArabic),
                                    style = MaterialTheme.typography.labelSmall,
                                    color = badgeFg,
                                    fontWeight = FontWeight.Bold,
                                    modifier = Modifier.padding(horizontal = 8.dp, vertical = 3.dp),
                                )
                            }
                        }
                        if (req.reason.isNotBlank()) {
                            Text(
                                text = req.reason,
                                style = MaterialTheme.typography.bodySmall,
                                color = MaterialTheme.colorScheme.onSurface,
                            )
                        }
                        if (!req.adminNotes.isNullOrBlank()) {
                            Text(
                                text = if (isArabic) "ملاحظة الإدارة: ${req.adminNotes}" else "Note: ${req.adminNotes}",
                                style = MaterialTheme.typography.labelSmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant,
                            )
                        }
                        if (req.createdAt.isNotBlank()) {
                            Text(
                                text = req.createdAt,
                                style = MaterialTheme.typography.labelSmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant,
                            )
                        }
                    }
                }
            }

            if (booking.status == BookingStatus.CONFIRMED) {
                OutlinedButton(
                    onClick = onOpenRequestDialog,
                    modifier = Modifier
                        .fillMaxWidth()
                        .minimumInteractiveComponentSize()
                        .testTag("open_booking_request_button"),
                ) {
                    Text(if (isArabic) "تقديم طلب تعديل أو إلغاء" else "Request Modification / Cancellation")
                }
            }
        }
    }
}

@Composable
private fun FeeMetricTile(
    label: String,
    value: String,
    modifier: Modifier = Modifier,
) {
    Surface(
        modifier = modifier,
        shape = RoundedCornerShape(12.dp),
        color = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.5f),
    ) {
        Column(
            modifier = Modifier.padding(horizontal = 8.dp, vertical = 10.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(2.dp),
        ) {
            Text(
                text = value,
                style = MaterialTheme.typography.titleSmall,
                fontWeight = FontWeight.Bold,
                color = MaterialTheme.colorScheme.primary,
            )
            Text(
                text = label,
                style = MaterialTheme.typography.labelSmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                textAlign = TextAlign.Center,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )
        }
    }
}

@Composable
internal fun BookingDetailInfoRow(
    label: String,
    value: String,
    leadingIcon: ImageVector? = null,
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
            if (leadingIcon != null) {
                Icon(
                    imageVector = leadingIcon,
                    contentDescription = null,
                    tint = MaterialTheme.colorScheme.onSurfaceVariant,
                    modifier = Modifier.size(16.dp),
                )
            }
            Text(
                text = label,
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
        }
        Spacer(Modifier.width(12.dp))
        Text(
            text = value,
            style = MaterialTheme.typography.bodyMedium,
            fontWeight = FontWeight.SemiBold,
            textAlign = TextAlign.End,
        )
    }
}
