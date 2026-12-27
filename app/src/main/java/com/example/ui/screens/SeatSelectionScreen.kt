package com.example.ui.screens

import android.net.Uri
import android.provider.OpenableColumns
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.BorderStroke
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
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.Refresh
import androidx.compose.material.icons.outlined.CheckCircle
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.material3.minimumInteractiveComponentSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.layout.positionInParent
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import com.example.R
import com.example.core.validation.SeatLayoutCalculator
import com.example.domain.model.AndroidAppSettings
import com.example.domain.model.BankAccountOption
import com.example.domain.model.BusSeat
import com.example.domain.model.PassengerForm
import com.example.domain.model.PaymentChannelOption
import com.example.domain.model.SavedPassenger
import com.example.domain.model.SeatType
import com.example.domain.model.UserProfile
import com.example.ui.components.BusSeatMapView
import com.example.ui.components.InlineErrorBanner
import com.example.ui.components.InlinePassengerBookingCard
import com.example.ui.components.LoadingSkeletonList
import com.example.ui.components.NetworkErrorState
import com.example.ui.components.SeatLegendBar
import com.example.ui.components.TripCardFormatters
import com.example.ui.theme.LocalRihlaSemanticColors
import com.example.ui.viewmodel.BookingFlowUiState

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun SeatSelectionScreen(
    state: BookingFlowUiState,
    isArabic: Boolean,
    onRefreshSeats: () -> Unit,
    onToggleSeat: (BusSeat) -> Unit,
    onContinueToPassengers: () -> Unit = {},
    onBack: () -> Unit,
    currentUser: UserProfile? = null,
    onUpdatePassenger: (Int, (PassengerForm) -> PassengerForm) -> Unit = { _, _ -> },
    onPrefillFromAccount: () -> Unit = {},
    onSelectPaymentChannel: (PaymentChannelOption) -> Unit = {},
    onSelectBankAccount: (BankAccountOption) -> Unit = {},
    onTransferReferenceChange: (String) -> Unit = {},
    onReceiptPicked: (String?, String?, String?, Long) -> Unit = { _, _, _, _ -> },
    onClearReceipt: () -> Unit = {},
    onSubmitBookingRequest: (ByteArray?, String?) -> Unit = { _, _ -> onContinueToPassengers() },
    onApplySavedPassenger: (Int, SavedPassenger) -> Unit = { _, _ -> },
    onUploadPassportDocument: (Int, ByteArray, String, String) -> Unit = { _, _, _, _ -> },
    onRetryPassengerFields: () -> Unit = {},
    appSettings: AndroidAppSettings = AndroidAppSettings(),
) {
    val context = LocalContext.current
    val semantic = LocalRihlaSemanticColors.current
    val scrollState = rememberScrollState()
    val coroutineScope = rememberCoroutineScope()
    var passengerFormOffsetY by remember { mutableIntStateOf(0) }
    var previousSelectedCount by remember { mutableIntStateOf(state.selectedSeats.size) }
    val targetPassengers = state.searchQuery.passengersCount.coerceAtLeast(1)

    LaunchedEffect(state.selectedSeats.size) {
        val currentCount = state.selectedSeats.size
        if (currentCount > previousSelectedCount &&
            (currentCount >= targetPassengers || previousSelectedCount == 0) &&
            passengerFormOffsetY > 0
        ) {
            // Wait a moment for the inline form expand animation to begin, then reveal it cleanly
            delay(180)
            scrollState.animateScrollTo(passengerFormOffsetY)
        }
        previousSelectedCount = currentCount
    }

    val seatMap = state.seatMap
    val selectedIds = state.selectedSeats.map { it.id }.toSet()
    val unitPrice = state.selectedSegment?.priceAmount ?: state.tripDetail?.summary?.priceAmount ?: 0.0
    val currency = seatMap?.currencyCode?.ifBlank { null }
        ?: state.selectedSegment?.currencyCode
        ?: state.tripDetail?.summary?.currencyCode.orEmpty()
    val serverEstimatedSubtotal = state.selectedSeats.sumOf { it.priceAmount ?: unitPrice }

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
        containerColor = semantic.seatCanvasBg,
        topBar = {
            TopAppBar(
                title = {},
                navigationIcon = {
                    IconButton(
                        onClick = onBack,
                        modifier = Modifier.minimumInteractiveComponentSize(),
                    ) {
                        Icon(
                            imageVector = Icons.AutoMirrored.Filled.ArrowBack,
                            contentDescription = stringResource(R.string.cd_back),
                            tint = semantic.tripCardTextPrimary,
                        )
                    }
                },
                actions = {
                    IconButton(
                        onClick = onRefreshSeats,
                        modifier = Modifier
                            .minimumInteractiveComponentSize()
                            .testTag("seats_refresh_button"),
                    ) {
                        Icon(
                            imageVector = Icons.Filled.Refresh,
                            contentDescription = stringResource(R.string.cd_refresh),
                            tint = semantic.tripCardTextPrimary,
                        )
                    }
                },
                colors = TopAppBarDefaults.topAppBarColors(
                    containerColor = semantic.seatCanvasBg,
                ),
            )
        },
    ) { padding ->
        Box(
            modifier = Modifier
                .fillMaxSize()
                .padding(padding)
                .imePadding()
                .navigationBarsPadding(),
            contentAlignment = Alignment.TopCenter,
        ) {
            Column(
                modifier = Modifier
                    .widthIn(max = 640.dp)
                    .fillMaxWidth()
                    .verticalScroll(scrollState)
                    .padding(horizontal = 16.dp, vertical = 4.dp),
                verticalArrangement = Arrangement.spacedBy(16.dp),
            ) {
                // Header: small gold label + bold white title (single instance matching screenshot)
                Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
                    Text(
                        text = if (isArabic) "مخطط الرحلة" else "Trip Map",
                        color = semantic.tripCardGoldStart,
                        fontSize = 13.sp,
                        fontWeight = FontWeight.Bold,
                    )
                    Text(
                        text = if (isArabic) "اختر المكان المناسب لك" else "Choose the seat that suits you",
                        color = semantic.tripCardTextPrimary,
                        fontSize = 22.sp,
                        fontWeight = FontWeight.ExtraBold,
                    )
                }

                // Selected seats status box matching screenshot 1
                Surface(
                    modifier = Modifier.fillMaxWidth(),
                    shape = RoundedCornerShape(16.dp),
                    color = semantic.tripCardSurface,
                    border = BorderStroke(1.dp, semantic.tripCardBorder),
                ) {
                    Column(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(horizontal = 14.dp, vertical = 12.dp),
                        verticalArrangement = Arrangement.spacedBy(8.dp),
                    ) {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(8.dp),
                        ) {
                            Icon(
                                imageVector = Icons.Outlined.CheckCircle,
                                contentDescription = null,
                                tint = semantic.tripCardGoldStart,
                                modifier = Modifier.size(16.dp),
                            )
                            Text(
                                text = if (isArabic) "المقاعد المختارة" else "Selected seats",
                                color = semantic.tripCardTextPrimary,
                                fontSize = 13.5.sp,
                                fontWeight = FontWeight.SemiBold,
                            )
                            Text(
                                text = if (state.selectedSeats.isEmpty()) {
                                    if (isArabic) "لم تختر بعد" else "None yet"
                                } else {
                                    val separator = if (isArabic) "، " else ", "
                                    state.selectedSeats.joinToString(separator) {
                                        SeatLayoutCalculator.formatSeatDisplay(it.displayNumber.ifBlank { it.seatNumber }, isArabic)
                                    }
                                },
                                color = semantic.tripCardCyanAccent,
                                fontSize = 13.5.sp,
                                fontWeight = FontWeight.Bold,
                            )
                        }

                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(8.dp),
                        ) {
                            Icon(
                                imageVector = Icons.Outlined.CheckCircle,
                                contentDescription = null,
                                tint = semantic.tripCardTextMuted,
                                modifier = Modifier.size(16.dp),
                            )
                            val subPrompt = if (state.selectedSeats.isEmpty()) {
                                if (isArabic) "اختر مقعدًا من المخطط" else "Select a seat from the map"
                            } else {
                                val priceText = if (appSettings.seatMapShowPrices && serverEstimatedSubtotal > 0.0) {
                                    " • ${TripCardFormatters.formatPrice(serverEstimatedSubtotal, currency)}"
                                } else {
                                    ""
                                }
                                if (isArabic) {
                                    "تم تحديد ${state.selectedSeats.size} مقعد$priceText"
                                } else {
                                    "${state.selectedSeats.size} seat(s) selected$priceText"
                                }
                            }
                            Text(
                                text = subPrompt,
                                color = semantic.tripCardTextMuted,
                                fontSize = 13.sp,
                            )
                        }
                    }
                }

                InlineErrorBanner(message = state.seatConflictMessage)

                when {
                    state.isLoadingSeats -> LoadingSkeletonList(count = 3, darkWebsiteStyle = semantic.isDarkPalette)
                    state.seatsError != null -> NetworkErrorState(
                        message = state.seatsError,
                        onRetry = onRefreshSeats,
                        darkWebsiteStyle = semantic.isDarkPalette,
                    )
                    seatMap != null -> {
                        BusSeatMapView(
                            seatMap = seatMap,
                            selectedSeatIds = selectedIds,
                            onSeatClick = onToggleSeat,
                            isArabic = isArabic,
                            appSettings = appSettings,
                        )

                        if (appSettings.seatMapShowLegend) {
                            SeatLegendBar(
                                hasVip = seatMap.seats.any { it.type == SeatType.VIP },
                                hasLadies = seatMap.seats.any { it.type == SeatType.LADIES },
                                hasAccessible = seatMap.seats.any { it.type == SeatType.ACCESSIBLE },
                                showGender = appSettings.seatMapShowGender,
                                isArabic = isArabic,
                            )
                        }

                        InlinePassengerBookingCard(
                            state = state,
                            currentUser = currentUser,
                            isArabic = isArabic,
                            onUpdatePassenger = onUpdatePassenger,
                            onPrefillFromAccount = onPrefillFromAccount,
                            onSelectPaymentChannel = onSelectPaymentChannel,
                            onSelectBankAccount = onSelectBankAccount,
                            onTransferReferenceChange = onTransferReferenceChange,
                            onPickReceiptImage = {
                                photoPickerLauncher.launch(
                                    PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly),
                                )
                            },
                            onClearReceiptImage = onClearReceipt,
                            onEditSeats = {
                                coroutineScope.launch { scrollState.animateScrollTo(0) }
                            },
                            onApplySavedPassenger = onApplySavedPassenger,
                            onUploadPassportDocument = onUploadPassportDocument,
                            onRetryPassengerFields = onRetryPassengerFields,
                            modifier = Modifier.onGloballyPositioned { coords ->
                                passengerFormOffsetY = coords.positionInParent().y.toInt()
                            },
                            onSubmitBookingRequest = {
                                val uriStr = state.receiptUriString
                                var bytes: ByteArray? = null
                                var mime: String? = null
                                if (!uriStr.isNullOrBlank()) {
                                    val parsed = Uri.parse(uriStr)
                                    mime = context.contentResolver.getType(parsed)
                                    bytes = context.contentResolver.openInputStream(parsed)?.use { it.readBytes() }
                                }
                                onSubmitBookingRequest(bytes, mime)
                            },
                        )
                    }
                }

                Spacer(Modifier.height(18.dp))
            }
        }
    }
}
