package com.example.ui.screens

import com.example.core.validation.SeatLayoutCalculator

import android.content.Intent
import android.net.Uri
import android.provider.OpenableColumns
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.AccountBalance
import androidx.compose.material.icons.filled.Check
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.CloudUpload
import androidx.compose.material.icons.filled.ContentCopy
import androidx.compose.material.icons.filled.DeleteOutline
import androidx.compose.material.icons.filled.Schedule
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.RadioButton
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
import com.example.domain.model.BankAccountOption
import com.example.domain.model.BookingStatus
import com.example.domain.model.PaymentChannelOption
import com.example.ui.components.BookingStatusChip
import com.example.ui.components.InlineErrorBanner
import com.example.ui.components.LoadingSkeletonList
import com.example.ui.components.LtrOutlinedTextField
import com.example.ui.components.NetworkErrorState
import com.example.ui.components.RihlaPrimaryButton
import com.example.ui.components.RihlaTopAppBar
import com.example.ui.theme.LocalRihlaSemanticColors
import com.example.ui.viewmodel.BookingFlowUiState

@Composable
fun BookingReviewPaymentScreen(
    state: BookingFlowUiState,
    isArabic: Boolean,
    onRetryPaymentChannels: () -> Unit,
    onSelectPaymentChannel: (PaymentChannelOption) -> Unit,
    onSelectBankAccount: (BankAccountOption) -> Unit,
    onTransferReferenceChange: (String) -> Unit,
    onReceiptPicked: (String?, String?, String?, Long) -> Unit,
    onClearReceipt: () -> Unit,
    onEditData: () -> Unit,
    onSubmitBooking: (ByteArray?, String?) -> Unit,
    onGoToMyBookings: () -> Unit,
    onOpenPaymentProofScreen: (String) -> Unit,
    onBack: () -> Unit,
    onVerifyTimeoutBooking: () -> Unit = {},
    onStartHostedPayment: (String) -> Unit = {},
    onRefreshPaymentAttempt: (String, String) -> Unit = { _, _ -> },
) {
    val context = LocalContext.current
    val clipboard = LocalClipboardManager.current
    val semantic = LocalRihlaSemanticColors.current

    val photoPickerLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.PickVisualMedia(),
    ) { uri ->
        if (uri != null) {
            val mimeType = context.contentResolver.getType(uri)
            var fileName: String? = null
            var fileSize = 0L
            context.contentResolver.query(uri, null, null, null, null)?.use { cursor ->
                val nameIdx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                val sizeIdx = cursor.getColumnIndex(OpenableColumns.SIZE)
                if (cursor.moveToFirst()) {
                    if (nameIdx >= 0) fileName = cursor.getString(nameIdx)
                    if (sizeIdx >= 0) fileSize = cursor.getLong(sizeIdx)
                }
            }
            onReceiptPicked(uri.toString(), fileName, mimeType, fileSize)
        }
    }

    val createdBooking = state.createdBooking

    Scaffold(
        topBar = {
            RihlaTopAppBar(
                title = stringResource(R.string.review_payment_title),
                onBack = onBack,
            )
        },
        bottomBar = {
            if (createdBooking == null) {
                Surface(
                    tonalElevation = 4.dp,
                    shadowElevation = 6.dp,
                    color = MaterialTheme.colorScheme.surface,
                ) {
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .navigationBarsPadding()
                            .padding(horizontal = 16.dp, vertical = 12.dp),
                        horizontalArrangement = Arrangement.spacedBy(10.dp),
                    ) {
                        OutlinedButton(
                            onClick = onEditData,
                            enabled = !state.isSubmittingBooking,
                            modifier = Modifier
                                .weight(0.38f)
                                .minimumInteractiveComponentSize()
                                .testTag("review_edit_data_button"),
                        ) {
                            Text(if (isArabic) "تعديل البيانات" else "Edit Data")
                        }
                        RihlaPrimaryButton(
                            text = stringResource(R.string.action_submit_booking),
                            onClick = {
                                val uriStr = state.receiptUriString
                                var bytes: ByteArray? = null
                                var mime: String? = null
                                if (!uriStr.isNullOrBlank()) {
                                    val parsed = Uri.parse(uriStr)
                                    mime = context.contentResolver.getType(parsed)
                                    bytes = context.contentResolver.openInputStream(parsed)?.use { it.readBytes() }
                                }
                                onSubmitBooking(bytes, mime)
                            },
                            isLoading = state.isSubmittingBooking,
                            enabled = !state.isSubmittingBooking && !state.bookingTimeoutUnconfirmed && state.tripDetail != null,
                            modifier = Modifier.weight(0.62f),
                            testTag = "submit_booking_button",
                        )
                    }
                }
            }
        },
    ) { padding ->
        Box(
            modifier = Modifier
                .fillMaxSize()
                .padding(padding)
                .imePadding(),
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
                if (createdBooking != null) {
                    val isConfirmed = createdBooking.status == BookingStatus.CONFIRMED
                    Card(
                        modifier = Modifier.fillMaxWidth(),
                        shape = MaterialTheme.shapes.large,
                        colors = CardDefaults.cardColors(
                            containerColor = if (isConfirmed) semantic.successContainer else semantic.warningContainer,
                        ),
                    ) {
                        Column(
                            modifier = Modifier.padding(20.dp),
                            verticalArrangement = Arrangement.spacedBy(10.dp),
                        ) {
                            Row(
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(8.dp),
                            ) {
                                Icon(
                                    imageVector = if (isConfirmed) Icons.Filled.CheckCircle else Icons.Filled.Schedule,
                                    contentDescription = null,
                                    tint = if (isConfirmed) semantic.success else semantic.warning,
                                )
                                Text(
                                    text = if (isConfirmed) {
                                        if (isArabic) "تأكد الحجز وصدرت التذكرة" else "Booking Confirmed"
                                    } else {
                                        if (isArabic) "تم إرسال الطلب — الحجز غير مؤكد بعد" else "Request Submitted — Pending Confirmation"
                                    },
                                    style = MaterialTheme.typography.titleMedium,
                                    fontWeight = FontWeight.Bold,
                                )
                            }
                            Text(
                                text = if (isArabic) "رقم الحجز: ${createdBooking.bookingNumber}" else "Booking #: ${createdBooking.bookingNumber}",
                                style = MaterialTheme.typography.bodyLarge,
                            )
                            BookingStatusChip(
                                status = createdBooking.status,
                                label = createdBooking.statusLabel,
                                isArabic = isArabic,
                            )
                            if (!createdBooking.serverMessage.isNullOrBlank()) {
                                Text(
                                    text = createdBooking.serverMessage,
                                    style = MaterialTheme.typography.bodyMedium,
                                )
                            }
                            if (!isConfirmed) {
                                val supportsGateway = state.selectedPaymentChannel?.code.equals("gateway", ignoreCase = true) ||
                                    state.paymentChannels.any { it.code.equals("gateway", ignoreCase = true) }
                                if (supportsGateway) {
                                    HostedPaymentSection(
                                        bookingId = createdBooking.id,
                                        state = state,
                                        isArabic = isArabic,
                                        onStartHostedPayment = { onStartHostedPayment(createdBooking.id) },
                                        onOpenCheckoutUrl = { url ->
                                            runCatching {
                                                context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
                                            }
                                        },
                                        onRefreshAttempt = { attemptId ->
                                            onRefreshPaymentAttempt(attemptId, createdBooking.id)
                                        },
                                    )
                                }
                                OutlinedButton(
                                    onClick = { onOpenPaymentProofScreen(createdBooking.id) },
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .minimumInteractiveComponentSize()
                                        .testTag("complete_payment_after_booking_button"),
                                ) {
                                    Text(if (isArabic) "إكمال الدفع وإرسال الإثبات" else "Complete Payment Proof")
                                }
                            }
                            RihlaPrimaryButton(
                                text = stringResource(R.string.nav_bookings),
                                onClick = onGoToMyBookings,
                                testTag = "go_to_bookings_after_submit",
                            )
                        }
                    }
                } else {
                    Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                        Text(
                            text = if (isArabic) "الخطوة 3 من 3 • مراجعة الحجز والدفع" else "Step 3 of 3 • Review & Payment",
                            style = MaterialTheme.typography.labelLarge,
                            color = MaterialTheme.colorScheme.primary,
                        )
                        LinearProgressIndicator(
                            progress = { 1f },
                            modifier = Modifier.fillMaxWidth(),
                        )
                    }

                    InlineErrorBanner(message = state.bookingSubmitError)

                    if (state.bookingTimeoutUnconfirmed) {
                        Card(
                            modifier = Modifier.fillMaxWidth(),
                            shape = MaterialTheme.shapes.medium,
                            colors = CardDefaults.cardColors(containerColor = semantic.warningContainer),
                            border = BorderStroke(1.dp, semantic.warning.copy(alpha = 0.45f)),
                        ) {
                            Column(
                                modifier = Modifier.padding(14.dp),
                                verticalArrangement = Arrangement.spacedBy(8.dp),
                            ) {
                                Text(
                                    text = if (isArabic) {
                                        "تحقق من الحجوزات قبل المحاولة مجددًا لمنع التكرار"
                                    } else {
                                        "Verify Existing Bookings Before Retrying"
                                    },
                                    style = MaterialTheme.typography.titleSmall,
                                    fontWeight = FontWeight.Bold,
                                )
                                RihlaPrimaryButton(
                                    text = if (isArabic) "التحقق من حالة الحجز على الخادم" else "Check Server Bookings",
                                    onClick = onVerifyTimeoutBooking,
                                    isLoading = state.isCheckingPendingBooking,
                                    testTag = "verify_timeout_booking_button",
                                )
                            }
                        }
                    }

                    state.tripDetail?.summary?.let { summary ->
                        val unitPrice = state.selectedSegment?.priceAmount ?: summary.priceAmount
                        val currency = state.selectedSegment?.currencyCode ?: summary.currencyCode
                        val subtotalAmount = state.selectedSeats.sumOf { it.priceAmount ?: unitPrice }
                        val taxSettings = state.selectedPaymentChannel?.taxSettings
                        val taxEnabled = taxSettings?.enabled == true && taxSettings.rate > 0.0
                        val isInclusive = taxSettings?.invoiceMode.equals("inclusive", ignoreCase = true)
                        val taxAmount = if (taxEnabled) {
                            if (isInclusive) {
                                subtotalAmount - (subtotalAmount / (1.0 + taxSettings!!.rate / 100.0))
                            } else {
                                subtotalAmount * (taxSettings!!.rate / 100.0)
                            }
                        } else {
                            0.0
                        }
                        val totalAmount = if (taxEnabled && !isInclusive) subtotalAmount + taxAmount else subtotalAmount
                        Card(
                            modifier = Modifier.fillMaxWidth(),
                            shape = MaterialTheme.shapes.large,
                            colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
                            border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
                        ) {
                            Column(
                                modifier = Modifier.padding(16.dp),
                                verticalArrangement = Arrangement.spacedBy(8.dp),
                            ) {
                                Text(
                                    text = if (isArabic) "ملخص الرحلة والأسعار" else "Trip & Pricing Summary",
                                    style = MaterialTheme.typography.titleMedium,
                                    fontWeight = FontWeight.Bold,
                                )
                                Text(
                                    text = "${summary.carrierName} • ${summary.originCityName} ← ${summary.destinationCityName}",
                                    style = MaterialTheme.typography.bodyLarge,
                                    fontWeight = FontWeight.SemiBold,
                                )
                                Text(
                                    text = "${state.searchQuery.travelDate} • ${summary.departureTime} - ${summary.arrivalTime}",
                                    style = MaterialTheme.typography.bodySmall,
                                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                                )
                                state.selectedSegment?.let { seg ->
                                    Text(
                                        text = "${seg.fromStation} ← ${seg.toStation} (${seg.departureTime})",
                                        style = MaterialTheme.typography.bodySmall,
                                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                                    )
                                }
                                Text(
                                    text = if (isArabic) {
                                        "المقاعد (${state.selectedSeats.size}): ${state.selectedSeats.joinToString("، ") { SeatLayoutCalculator.toArabicNumerals(it.displayNumber.ifBlank { it.seatNumber }) }}"
                                    } else {
                                        "Seats (${state.selectedSeats.size}): ${state.selectedSeats.joinToString(", ") { it.displayNumber.ifBlank { it.seatNumber } }}"
                                    },
                                    style = MaterialTheme.typography.bodyMedium,
                                    fontWeight = FontWeight.SemiBold,
                                )
                                if (subtotalAmount > 0.0) {
                                    HorizontalDivider(color = MaterialTheme.colorScheme.outlineVariant)
                                    if (taxEnabled) {
                                        Row(
                                            modifier = Modifier.fillMaxWidth(),
                                            horizontalArrangement = Arrangement.SpaceBetween,
                                        ) {
                                            Text(
                                                text = if (isArabic) "المجموع الفرعي" else "Subtotal",
                                                style = MaterialTheme.typography.bodySmall,
                                                color = MaterialTheme.colorScheme.onSurfaceVariant,
                                            )
                                            Text(
                                                text = com.example.ui.components.TripCardFormatters.formatPrice(subtotalAmount, currency),
                                                style = MaterialTheme.typography.bodySmall,
                                            )
                                        }
                                        Row(
                                            modifier = Modifier.fillMaxWidth(),
                                            horizontalArrangement = Arrangement.SpaceBetween,
                                        ) {
                                            val label = taxSettings?.labelAr?.takeIf { it.isNotBlank() }
                                                ?: if (isArabic) "الضريبة" else "Tax"
                                            Text(
                                                text = "$label (${taxSettings?.rate}%)" + if (isInclusive) {
                                                    if (isArabic) " (شاملة)" else " (incl.)"
                                                } else "",
                                                style = MaterialTheme.typography.bodySmall,
                                                color = MaterialTheme.colorScheme.onSurfaceVariant,
                                            )
                                            Text(
                                                text = com.example.ui.components.TripCardFormatters.formatPrice(taxAmount, currency),
                                                style = MaterialTheme.typography.bodySmall,
                                            )
                                        }
                                    }
                                    Row(
                                        modifier = Modifier.fillMaxWidth(),
                                        horizontalArrangement = Arrangement.SpaceBetween,
                                        verticalAlignment = Alignment.CenterVertically,
                                    ) {
                                        Text(
                                            text = if (isArabic) "الإجمالي التقديري (يتحقق منه الخادم)" else "Estimated Total (server-verified)",
                                            style = MaterialTheme.typography.bodySmall,
                                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                                        )
                                        Text(
                                            text = com.example.ui.components.TripCardFormatters.formatPrice(totalAmount, currency),
                                            style = MaterialTheme.typography.titleLarge,
                                            color = MaterialTheme.colorScheme.secondary,
                                            fontWeight = FontWeight.Bold,
                                        )
                                    }
                                }
                            }
                        }
                    }

                    Card(
                        modifier = Modifier.fillMaxWidth(),
                        shape = MaterialTheme.shapes.large,
                        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
                        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
                    ) {
                        Column(
                            modifier = Modifier.padding(16.dp),
                            verticalArrangement = Arrangement.spacedBy(8.dp),
                        ) {
                            Text(
                                text = if (isArabic) "المسافرون" else "Passengers",
                                style = MaterialTheme.typography.titleMedium,
                                fontWeight = FontWeight.Bold,
                            )
                            state.passengers.forEach { p ->
                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    horizontalArrangement = Arrangement.SpaceBetween,
                                ) {
                                    Text(p.fullNameAr, style = MaterialTheme.typography.bodyMedium)
                                    Text(
                                        text = if (isArabic) {
                                            "مقعد ${SeatLayoutCalculator.toArabicNumerals(p.seatNumber)}"
                                        } else {
                                            "Seat ${p.seatNumber}"
                                        },
                                        style = MaterialTheme.typography.labelMedium,
                                        color = MaterialTheme.colorScheme.primary,
                                    )
                                }
                                HorizontalDivider()
                            }
                        }
                    }

                    PaymentProofSectionCard(
                        state = state,
                        isArabic = isArabic,
                        onRetryPaymentChannels = onRetryPaymentChannels,
                        onSelectPaymentChannel = onSelectPaymentChannel,
                        onSelectBankAccount = onSelectBankAccount,
                        onCopyAccountNumber = { num -> clipboard.setText(AnnotatedString(num)) },
                        onTransferReferenceChange = onTransferReferenceChange,
                        onPickImage = {
                            photoPickerLauncher.launch(
                                PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly),
                            )
                        },
                        onClearImage = onClearReceipt,
                    )
                }
                Spacer(Modifier.height(20.dp))
            }
        }
    }
}

@Composable
fun PaymentProofScreen(
    bookingId: String,
    state: BookingFlowUiState,
    isArabic: Boolean,
    onRetryPaymentChannels: () -> Unit,
    onSelectPaymentChannel: (PaymentChannelOption) -> Unit,
    onSelectBankAccount: (BankAccountOption) -> Unit,
    onTransferReferenceChange: (String) -> Unit,
    onReceiptPicked: (String?, String?, String?, Long) -> Unit,
    onClearReceipt: () -> Unit,
    onSubmitPaymentProof: (ByteArray?, String?) -> Unit,
    onBack: () -> Unit,
    onStartHostedPayment: (String) -> Unit = {},
    onRefreshPaymentAttempt: (String, String) -> Unit = { _, _ -> },
) {
    val context = LocalContext.current
    val clipboard = LocalClipboardManager.current

    val photoPickerLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.PickVisualMedia(),
    ) { uri ->
        if (uri != null) {
            val mimeType = context.contentResolver.getType(uri)
            var fileName: String? = null
            var fileSize = 0L
            context.contentResolver.query(uri, null, null, null, null)?.use { cursor ->
                val nameIdx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                val sizeIdx = cursor.getColumnIndex(OpenableColumns.SIZE)
                if (cursor.moveToFirst()) {
                    if (nameIdx >= 0) fileName = cursor.getString(nameIdx)
                    if (sizeIdx >= 0) fileSize = cursor.getLong(sizeIdx)
                }
            }
            onReceiptPicked(uri.toString(), fileName, mimeType, fileSize)
        }
    }

    Scaffold(
        topBar = {
            RihlaTopAppBar(
                title = if (isArabic) "إتمام الدفع" else "Complete Payment",
                onBack = onBack,
            )
        },
        bottomBar = {
            Surface(
                tonalElevation = 4.dp,
                shadowElevation = 6.dp,
                color = MaterialTheme.colorScheme.surface,
            ) {
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .navigationBarsPadding()
                        .padding(horizontal = 16.dp, vertical = 12.dp),
                ) {
                    RihlaPrimaryButton(
                        text = if (isArabic) "إرسال إثبات الدفع" else "Submit Payment Proof",
                        onClick = {
                            val uriStr = state.receiptUriString
                            var bytes: ByteArray? = null
                            var mime: String? = null
                            if (!uriStr.isNullOrBlank()) {
                                val parsed = Uri.parse(uriStr)
                                mime = context.contentResolver.getType(parsed)
                                bytes = context.contentResolver.openInputStream(parsed)?.use { it.readBytes() }
                            }
                            onSubmitPaymentProof(bytes, mime)
                        },
                        isLoading = state.isSubmittingBooking,
                        testTag = "submit_payment_proof_button",
                    )
                }
            }
        },
    ) { padding ->
        Box(
            modifier = Modifier
                .fillMaxSize()
                .padding(padding)
                .imePadding(),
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
                Text(
                    text = if (isArabic) "رقم الحجز: #$bookingId" else "Booking #$bookingId",
                    style = MaterialTheme.typography.titleMedium,
                    fontWeight = FontWeight.Bold,
                )

                if (state.createdBooking?.id == bookingId && state.bookingSubmitError == null) {
                    val semantic = LocalRihlaSemanticColors.current
                    Card(
                        modifier = Modifier.fillMaxWidth(),
                        shape = MaterialTheme.shapes.medium,
                        colors = CardDefaults.cardColors(containerColor = semantic.successContainer),
                    ) {
                        Row(
                            modifier = Modifier.padding(12.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(8.dp),
                        ) {
                            Icon(Icons.Filled.CheckCircle, contentDescription = null, tint = semantic.success)
                            Text(
                                text = if (isArabic) {
                                    "تم رفع إيصال التحويل بنجاح وبانتظار مراجعة المنصة."
                                } else {
                                    "Payment receipt uploaded successfully and awaiting review."
                                },
                                style = MaterialTheme.typography.bodyMedium,
                                color = semantic.success,
                                fontWeight = FontWeight.SemiBold,
                            )
                        }
                    }
                }

                InlineErrorBanner(message = state.bookingSubmitError)

                PaymentProofSectionCard(
                    state = state,
                    isArabic = isArabic,
                    onRetryPaymentChannels = onRetryPaymentChannels,
                    onSelectPaymentChannel = onSelectPaymentChannel,
                    onSelectBankAccount = onSelectBankAccount,
                    onCopyAccountNumber = { num -> clipboard.setText(AnnotatedString(num)) },
                    onTransferReferenceChange = onTransferReferenceChange,
                    onPickImage = {
                        photoPickerLauncher.launch(
                            PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly),
                        )
                    },
                    onClearImage = onClearReceipt,
                )

                val supportsGateway = state.selectedPaymentChannel?.code.equals("gateway", ignoreCase = true) ||
                    state.paymentChannels.any { it.code.equals("gateway", ignoreCase = true) }
                if (supportsGateway) {
                    HostedPaymentSection(
                        bookingId = bookingId,
                        state = state,
                        isArabic = isArabic,
                        onStartHostedPayment = { onStartHostedPayment(bookingId) },
                        onOpenCheckoutUrl = { url ->
                            runCatching {
                                context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
                            }
                        },
                        onRefreshAttempt = { attemptId ->
                            onRefreshPaymentAttempt(attemptId, bookingId)
                        },
                    )
                }
            }
        }
    }
}

@Composable
private fun HostedPaymentSection(
    bookingId: String,
    state: BookingFlowUiState,
    isArabic: Boolean,
    onStartHostedPayment: () -> Unit,
    onOpenCheckoutUrl: (String) -> Unit,
    onRefreshAttempt: (String) -> Unit,
) {
    val semantic = LocalRihlaSemanticColors.current
    val attempt = state.hostedPaymentAttempt
    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = MaterialTheme.shapes.medium,
        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
        border = BorderStroke(1.dp, MaterialTheme.colorScheme.primary.copy(alpha = 0.35f)),
    ) {
        Column(
            modifier = Modifier.padding(14.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            Text(
                text = if (isArabic) "الدفع الإلكتروني المباشر" else "Online Hosted Checkout",
                style = MaterialTheme.typography.titleSmall,
                fontWeight = FontWeight.Bold,
            )
            InlineErrorBanner(message = state.hostedPaymentError)
            if (attempt == null) {
                RihlaPrimaryButton(
                    text = if (isArabic) "الدفع الإلكتروني الآن" else "Pay Online Now",
                    onClick = onStartHostedPayment,
                    isLoading = state.isCreatingHostedPayment,
                    testTag = "start_hosted_payment_button",
                )
            } else {
                val statusLabel = when {
                    attempt.isPaid -> if (isArabic) "تم تأكيد الدفع بنجاح" else "Payment Paid & Confirmed"
                    attempt.isTerminalFailure -> if (isArabic) "فشلت أو انتهت محاولة الدفع (${attempt.state})" else "Payment ${attempt.state}"
                    else -> if (isArabic) "بانتظار إتمام الدفع (${attempt.state})" else "Awaiting Payment (${attempt.state})"
                }
                Text(
                    text = statusLabel,
                    style = MaterialTheme.typography.bodyMedium,
                    fontWeight = FontWeight.SemiBold,
                    color = if (attempt.isPaid) semantic.success else MaterialTheme.colorScheme.onSurface,
                )
                if (!attempt.checkoutUrl.isNullOrBlank() && !attempt.isPaid && !attempt.isTerminalFailure) {
                    OutlinedButton(
                        onClick = { onOpenCheckoutUrl(attempt.checkoutUrl) },
                        modifier = Modifier
                            .fillMaxWidth()
                            .minimumInteractiveComponentSize()
                            .testTag("open_checkout_url_button"),
                    ) {
                        Text(if (isArabic) "فتح صفحة الدفع في المتصفح" else "Open Payment Page")
                    }
                }
                if (!attempt.isPaid) {
                    RihlaPrimaryButton(
                        text = if (isArabic) "التحقق من حالة الدفع" else "Verify Payment Status",
                        onClick = { onRefreshAttempt(attempt.id) },
                        isLoading = state.isPollingPayment,
                        testTag = "refresh_hosted_payment_button",
                    )
                }
            }
        }
    }
}

@Composable
private fun PaymentProofSectionCard(
    state: BookingFlowUiState,
    isArabic: Boolean,
    onRetryPaymentChannels: () -> Unit,
    onSelectPaymentChannel: (PaymentChannelOption) -> Unit,
    onSelectBankAccount: (BankAccountOption) -> Unit,
    onCopyAccountNumber: (String) -> Unit,
    onTransferReferenceChange: (String) -> Unit,
    onPickImage: () -> Unit,
    onClearImage: () -> Unit,
) {
    var copiedBankId by remember { mutableStateOf<String?>(null) }
    LaunchedEffect(copiedBankId) {
        if (copiedBankId != null) {
            kotlinx.coroutines.delay(1800L)
            copiedBankId = null
        }
    }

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
                text = if (isArabic) "طرق الدفع المتاحة من الخادم" else "Server Payment Channels",
                style = MaterialTheme.typography.titleMedium,
                fontWeight = FontWeight.Bold,
            )

            when {
                state.isLoadingPaymentChannels -> LoadingSkeletonList(count = 2)
                state.paymentChannelsError != null -> NetworkErrorState(
                    message = state.paymentChannelsError,
                    onRetry = onRetryPaymentChannels,
                )
                state.paymentChannels.isEmpty() -> {
                    Text(
                        text = if (isArabic) {
                            "قنوات الدفع غير متاحة حاليًا لأن الخادم لم يُرجع طرق دفع بعد."
                        } else {
                            "Payment channels are currently unavailable from the server."
                        },
                        style = MaterialTheme.typography.bodyMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                    )
                }
                else -> {
                    state.paymentChannels.forEach { channel ->
                        val isSelected = state.selectedPaymentChannel?.id == channel.id
                        Surface(
                            modifier = Modifier
                                .fillMaxWidth()
                                .clickable { onSelectPaymentChannel(channel) },
                            shape = MaterialTheme.shapes.small,
                            border = BorderStroke(
                                1.dp,
                                if (isSelected) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.outlineVariant,
                            ),
                        ) {
                            Row(
                                modifier = Modifier.padding(12.dp),
                                verticalAlignment = Alignment.CenterVertically,
                            ) {
                                RadioButton(
                                    selected = isSelected,
                                    onClick = { onSelectPaymentChannel(channel) },
                                )
                                Text(channel.name, style = MaterialTheme.typography.bodyLarge)
                            }
                        }
                    }

                    val selectedChannel = state.selectedPaymentChannel
                    if (selectedChannel != null && selectedChannel.gatewayProviders.isNotEmpty()) {
                        Surface(
                            modifier = Modifier.fillMaxWidth(),
                            shape = MaterialTheme.shapes.small,
                            color = MaterialTheme.colorScheme.primaryContainer.copy(alpha = 0.25f),
                        ) {
                            Column(
                                modifier = Modifier.padding(10.dp),
                                verticalArrangement = Arrangement.spacedBy(4.dp),
                            ) {
                                Text(
                                    text = if (isArabic) "مزوّدو البوابة الإلكترونية المتاحون:" else "Available Gateway Providers:",
                                    style = MaterialTheme.typography.labelMedium,
                                    fontWeight = FontWeight.Bold,
                                )
                                selectedChannel.gatewayProviders.forEach { gp ->
                                    Text(
                                        text = "• ${gp.displayName}" + if (gp.description.isNotBlank()) " (${gp.description})" else "",
                                        style = MaterialTheme.typography.bodySmall,
                                    )
                                }
                            }
                        }
                    }
                    if (selectedChannel != null && selectedChannel.bankAccounts.isNotEmpty()) {
                        Text(
                            text = if (isArabic) "اختيار الحساب البنكي للتحويل" else "Select Bank Account",
                            style = MaterialTheme.typography.titleSmall,
                        )
                        selectedChannel.bankAccounts.forEach { bank ->
                            val isBankSelected = state.selectedBankAccount?.id == bank.id
                            val isCopied = copiedBankId == bank.id
                            Surface(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .clickable { onSelectBankAccount(bank) }
                                    .testTag("select_bank_${bank.id}"),
                                shape = MaterialTheme.shapes.small,
                                color = if (isBankSelected) MaterialTheme.colorScheme.primaryContainer.copy(alpha = 0.4f) else MaterialTheme.colorScheme.surface,
                                border = BorderStroke(
                                    1.dp,
                                    if (isBankSelected) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.outlineVariant,
                                ),
                            ) {
                                Row(
                                    modifier = Modifier.padding(12.dp),
                                    verticalAlignment = Alignment.CenterVertically,
                                ) {
                                    RadioButton(
                                        selected = isBankSelected,
                                        onClick = { onSelectBankAccount(bank) },
                                    )
                                    Icon(Icons.Filled.AccountBalance, contentDescription = null, tint = MaterialTheme.colorScheme.primary)
                                    Spacer(Modifier.width(10.dp))
                                    Column(modifier = Modifier.weight(1f)) {
                                        Text(bank.bankName, fontWeight = FontWeight.Bold)
                                        Text(bank.accountHolder, style = MaterialTheme.typography.bodySmall)
                                        Text(bank.accountNumber, style = MaterialTheme.typography.bodySmall)
                                        bank.iban?.let { Text(it, style = MaterialTheme.typography.labelSmall) }
                                    }
                                    IconButton(
                                        onClick = {
                                            onCopyAccountNumber(bank.iban ?: bank.accountNumber)
                                            copiedBankId = bank.id
                                        },
                                        modifier = Modifier
                                            .minimumInteractiveComponentSize()
                                            .testTag("copy_bank_${bank.id}"),
                                    ) {
                                        Icon(
                                            imageVector = if (isCopied) Icons.Filled.Check else Icons.Filled.ContentCopy,
                                            contentDescription = if (isArabic) "نسخ رقم الحساب" else "Copy account number",
                                            tint = if (isCopied) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.onSurfaceVariant,
                                        )
                                    }
                                }
                            }
                        }
                    }

                    if (selectedChannel?.requiresTransferReference == true) {
                        LtrOutlinedTextField(
                            value = state.transferReference,
                            onValueChange = onTransferReferenceChange,
                            label = if (isArabic) "رقم العملية / مرجع التحويل" else "Transaction Reference",
                            testTag = "transfer_reference_input",
                        )
                    }

                    if (selectedChannel?.requiresReceiptUpload == true) {
                        InlineErrorBanner(message = state.receiptError)
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.spacedBy(8.dp),
                            verticalAlignment = Alignment.CenterVertically,
                        ) {
                            OutlinedButton(
                                onClick = onPickImage,
                                modifier = Modifier
                                    .weight(1f)
                                    .minimumInteractiveComponentSize()
                                    .testTag("upload_receipt_button"),
                            ) {
                                Icon(Icons.Filled.CloudUpload, contentDescription = null, modifier = Modifier.size(18.dp))
                                Spacer(Modifier.width(8.dp))
                                Text(
                                    text = state.receiptFileName ?: if (isArabic) "اختيار صورة" else "Choose Image",
                                )
                            }
                            if (state.receiptUriString != null) {
                                TextButton(
                                    onClick = onClearImage,
                                    modifier = Modifier
                                        .minimumInteractiveComponentSize()
                                        .testTag("delete_receipt_button"),
                                ) {
                                    Icon(
                                        Icons.Filled.DeleteOutline,
                                        contentDescription = null,
                                        tint = MaterialTheme.colorScheme.error,
                                    )
                                    Spacer(Modifier.width(4.dp))
                                    Text(
                                        text = if (isArabic) "حذف الصورة" else "Delete Image",
                                        color = MaterialTheme.colorScheme.error,
                                    )
                                }
                            }
                        }
                        if (!state.receiptUriString.isNullOrBlank()) {
                            Surface(
                                shape = MaterialTheme.shapes.medium,
                                border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
                                color = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.35f),
                            ) {
                                AsyncImage(
                                    model = state.receiptUriString,
                                    contentDescription = if (isArabic) "معاينة إشعار الدفع" else "Receipt preview",
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .height(180.dp)
                                        .clip(RoundedCornerShape(14.dp)),
                                    contentScale = ContentScale.Crop,
                                )
                            }
                        }
                    }
                }
            }
        }
    }
}
