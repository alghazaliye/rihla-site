package com.example.ui.components

import android.provider.OpenableColumns
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.AnimatedVisibility
import com.example.core.validation.SeatLayoutCalculator
import androidx.compose.animation.expandVertically
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.shrinkVertically
import androidx.compose.foundation.BorderStroke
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
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.Send
import androidx.compose.material.icons.filled.AccountBalance
import androidx.compose.material.icons.filled.CalendarMonth
import androidx.compose.material.icons.filled.CloudUpload
import androidx.compose.material.icons.filled.DeleteOutline
import androidx.compose.material.icons.filled.KeyboardArrowDown
import androidx.compose.material.icons.filled.PersonAdd
import androidx.compose.material.icons.outlined.Person
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.minimumInteractiveComponentSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import coil.compose.AsyncImage
import com.example.R
import com.example.domain.model.BankAccountOption
import com.example.domain.model.PassengerFieldErrors
import com.example.domain.model.PassengerFieldType
import com.example.domain.model.PassengerForm
import com.example.domain.model.PassengerGender
import com.example.domain.model.PaymentChannelOption
import com.example.domain.model.SavedPassenger
import com.example.domain.model.UserProfile
import com.example.ui.theme.LocalRihlaSemanticColors
import com.example.ui.viewmodel.BookingFlowUiState

private enum class InlineDateTarget { BIRTH_DATE, PASSPORT_ISSUE_DATE }

private data class DialCountryChoice(
    val flag: String,
    val dialCode: String,
    val labelAr: String,
)

private val dialCountries = listOf(
    DialCountryChoice("\uD83C\uDDFE\uD83C\uDDEA", "+967", "اليمن"),
    DialCountryChoice("\uD83C\uDDF8\uD83C\uDDE6", "+966", "السعودية"),
    DialCountryChoice("\uD83C\uDDE6\uD83C\uDDEA", "+971", "الإمارات"),
    DialCountryChoice("\uD83C\uDDF0\uD83C\uDDFC", "+965", "الكويت"),
    DialCountryChoice("\uD83C\uDDF6\uD83C\uDDE6", "+974", "قطر"),
    DialCountryChoice("\uD83C\uDDF4\uD83C\uDDF2", "+968", "عُمان"),
    DialCountryChoice("\uD83C\uDDE7\uD83C\uDDED", "+973", "البحرين"),
    DialCountryChoice("\uD83C\uDDEF\uD83C\uDDF4", "+962", "الأردن"),
    DialCountryChoice("\uD83C\uDDEA\uD83C\uDDEC", "+20", "مصر"),
)

@OptIn(ExperimentalMaterial3Api::class, ExperimentalLayoutApi::class)
@Composable
fun InlinePassengerBookingCard(
    state: BookingFlowUiState,
    currentUser: UserProfile?,
    isArabic: Boolean,
    onUpdatePassenger: (Int, (PassengerForm) -> PassengerForm) -> Unit,
    onPrefillFromAccount: () -> Unit,
    onSelectPaymentChannel: (PaymentChannelOption) -> Unit,
    onSelectBankAccount: (BankAccountOption) -> Unit,
    onTransferReferenceChange: (String) -> Unit,
    onPickReceiptImage: () -> Unit,
    onClearReceiptImage: () -> Unit,
    onSubmitBookingRequest: () -> Unit,
    onEditSeats: () -> Unit = {},
    onApplySavedPassenger: (Int, SavedPassenger) -> Unit = { _, _ -> },
    onUploadPassportDocument: (Int, ByteArray, String, String) -> Unit = { _, _, _, _ -> },
    modifier: Modifier = Modifier,
) {
    val context = LocalContext.current
    val semantic = LocalRihlaSemanticColors.current
    val hasSelectedSeats = state.selectedSeats.isNotEmpty()
    var activePassengerIndex by remember(state.passengers.size) { mutableIntStateOf(0) }
    var dateDialogTarget by remember { mutableStateOf<Pair<Int, InlineDateTarget>?>(null) }

    val handlePassportDocUri: (android.net.Uri) -> Unit = { uri ->
        val safeIdx = activePassengerIndex.coerceIn(0, (state.passengers.size - 1).coerceAtLeast(0))
        val mime = context.contentResolver.getType(uri) ?: "image/jpeg"
        var fileName = "passport.jpg"
        context.contentResolver.query(uri, null, null, null, null)?.use { cursor ->
            val col = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
            if (cursor.moveToFirst() && col >= 0) fileName = cursor.getString(col) ?: fileName
        }
        val bytes = context.contentResolver.openInputStream(uri)?.use { it.readBytes() }
        if (bytes != null) onUploadPassportDocument(safeIdx, bytes, fileName, mime)
    }

    val passportPhotoLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.PickVisualMedia(),
    ) { uri -> if (uri != null) handlePassportDocUri(uri) }

    val passportPdfLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.OpenDocument(),
    ) { uri -> if (uri != null) handlePassportDocUri(uri) }

    LaunchedEffect(state.passengerErrors) {
        val firstInvalid = state.passengerErrors.entries.firstOrNull { it.value.hasErrors }?.key
        if (firstInvalid != null && firstInvalid in state.passengers.indices) {
            activePassengerIndex = firstInvalid
        }
    }

    Surface(
        modifier = modifier.fillMaxWidth(),
        shape = RoundedCornerShape(22.dp),
        color = semantic.tripCardSurface,
        border = BorderStroke(1.dp, semantic.tripCardBorder),
        shadowElevation = 6.dp,
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 18.dp, vertical = 18.dp),
            verticalArrangement = Arrangement.spacedBy(14.dp),
        ) {
            // Card Header: person icon + amber title "بيانات المسافرين" + compact action chips
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween,
            ) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    Icon(
                        imageVector = Icons.Outlined.Person,
                        contentDescription = null,
                        tint = semantic.tripCardGoldStart,
                        modifier = Modifier.size(18.dp),
                    )
                    Text(
                        text = if (isArabic) "بيانات المسافرين" else "Passenger Details",
                        color = semantic.tripCardGoldStart,
                        fontSize = 14.5.sp,
                        fontWeight = FontWeight.Bold,
                    )
                }

                if (hasSelectedSeats) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(6.dp),
                    ) {
                        if (currentUser != null && activePassengerIndex == 0 && state.passengers.isNotEmpty()) {
                            Surface(
                                modifier = Modifier
                                    .clip(RoundedCornerShape(50))
                                    .clickable(onClick = onPrefillFromAccount)
                                    .testTag("prefill_account_button"),
                                shape = RoundedCornerShape(50),
                                color = semantic.formFieldBg,
                                border = BorderStroke(1.dp, semantic.tripCardCyanAccent.copy(alpha = 0.55f)),
                            ) {
                                Row(
                                    modifier = Modifier.padding(horizontal = 9.dp, vertical = 5.dp),
                                    verticalAlignment = Alignment.CenterVertically,
                                    horizontalArrangement = Arrangement.spacedBy(4.dp),
                                ) {
                                    Icon(
                                        imageVector = Icons.Filled.PersonAdd,
                                        contentDescription = null,
                                        tint = semantic.tripCardCyanAccent,
                                        modifier = Modifier.size(13.dp),
                                    )
                                    Text(
                                        text = if (isArabic) "من حسابي" else "Prefill",
                                        color = semantic.tripCardCyanAccent,
                                        fontSize = 11.5.sp,
                                        fontWeight = FontWeight.SemiBold,
                                    )
                                }
                            }
                        }
                        Surface(
                            modifier = Modifier
                                .clip(RoundedCornerShape(50))
                                .clickable(onClick = onEditSeats)
                                .testTag("edit_seats_chip"),
                            shape = RoundedCornerShape(50),
                            color = semantic.formFieldBg,
                            border = BorderStroke(1.dp, semantic.formFieldBorder),
                        ) {
                            Text(
                                text = if (isArabic) "تغيير المقاعد" else "Seats",
                                color = semantic.tripCardTextMuted,
                                fontSize = 11.5.sp,
                                fontWeight = FontWeight.Medium,
                                modifier = Modifier.padding(horizontal = 9.dp, vertical = 5.dp),
                            )
                        }
                    }
                }
            }

            if (!hasSelectedSeats) {
                Text(
                    text = if (isArabic) "ابدأ باختيار مقعدك" else "Start by selecting your seat",
                    color = semantic.tripCardTextPrimary,
                    fontSize = 20.sp,
                    fontWeight = FontWeight.ExtraBold,
                    textAlign = TextAlign.Center,
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(vertical = 10.dp)
                        .testTag("passenger_prompt_select_seat"),
                )
            }

            AnimatedVisibility(
                visible = hasSelectedSeats,
                enter = fadeIn() + expandVertically(),
                exit = fadeOut() + shrinkVertically(),
            ) {
                Column(
                    modifier = Modifier.fillMaxWidth(),
                    verticalArrangement = Arrangement.spacedBy(14.dp),
                ) {
                    HorizontalDivider(color = semantic.tripCardBorder)

                    if (state.passengers.size > 1) {
                        FlowRow(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.spacedBy(8.dp),
                            verticalArrangement = Arrangement.spacedBy(8.dp),
                        ) {
                            state.passengers.forEachIndexed { idx, pForm ->
                                val selected = idx == activePassengerIndex
                                val hasErr = state.passengerErrors[idx]?.hasErrors == true
                                Surface(
                                    modifier = Modifier
                                        .minimumInteractiveComponentSize()
                                        .clip(RoundedCornerShape(50))
                                        .clickable { activePassengerIndex = idx }
                                        .testTag("passenger_tab_$idx"),
                                    shape = RoundedCornerShape(50),
                                    color = when {
                                        selected -> semantic.tripCardElectricBlue
                                        hasErr -> if (semantic.isDarkPalette) Color(0xFF451A1A) else Color(0xFFFEE2E2)
                                        else -> semantic.formFieldBg
                                    },
                                    border = BorderStroke(
                                        1.dp,
                                        when {
                                            selected -> semantic.tripCardElectricBlue
                                            hasErr -> semantic.formRequiredRed
                                            else -> semantic.formFieldBorder
                                        },
                                    ),
                                ) {
                                    Row(
                                        modifier = Modifier.padding(horizontal = 12.dp, vertical = 8.dp),
                                        verticalAlignment = Alignment.CenterVertically,
                                        horizontalArrangement = Arrangement.spacedBy(6.dp),
                                    ) {
                                        Text(
                                            text = if (isArabic) {
                                                "مسافر ${idx + 1} (مقعد ${SeatLayoutCalculator.toArabicNumerals(pForm.seatNumber)})"
                                            } else {
                                                "Passenger ${idx + 1} (${pForm.seatNumber})"
                                            },
                                            color = if (selected) Color.White else semantic.tripCardTextPrimary,
                                            fontSize = 12.5.sp,
                                            fontWeight = FontWeight.SemiBold,
                                        )
                                        if (hasErr) {
                                            Box(
                                                modifier = Modifier
                                                    .size(7.dp)
                                                    .clip(CircleShape)
                                                    .background(semantic.formRequiredRed),
                                            )
                                        }
                                    }
                                }
                            }
                        }
                    }

                    val safeIdx = activePassengerIndex.coerceIn(0, (state.passengers.size - 1).coerceAtLeast(0))
                    val form = state.passengers.getOrNull(safeIdx)
                    val errors = state.passengerErrors[safeIdx] ?: PassengerFieldErrors()

                    if (form != null) {
                        // Saved passengers quick-fill chips
                        if (state.savedPassengers.isNotEmpty()) {
                            Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                                Text(
                                    text = if (isArabic) "تعبئة من المسافرين المحفوظين" else "Fill from Saved Passengers",
                                    color = semantic.tripCardCyanAccent,
                                    fontSize = 12.sp,
                                    fontWeight = FontWeight.SemiBold,
                                )
                                FlowRow(
                                    modifier = Modifier.fillMaxWidth(),
                                    horizontalArrangement = Arrangement.spacedBy(6.dp),
                                    verticalArrangement = Arrangement.spacedBy(6.dp),
                                ) {
                                    state.savedPassengers.forEach { saved ->
                                        val isPicked = form.savedPassengerId == saved.id
                                        Surface(
                                            modifier = Modifier
                                                .minimumInteractiveComponentSize()
                                                .clip(RoundedCornerShape(50))
                                                .clickable { onApplySavedPassenger(safeIdx, saved) }
                                                .testTag("inline_saved_passenger_${safeIdx}_${saved.id}"),
                                            shape = RoundedCornerShape(50),
                                            color = if (isPicked) semantic.tripCardElectricBlue else semantic.formFieldBg,
                                            border = BorderStroke(
                                                1.dp,
                                                if (isPicked) semantic.tripCardCyanAccent else semantic.formFieldBorder,
                                            ),
                                        ) {
                                            Text(
                                                text = saved.fullNameAr,
                                                color = if (isPicked) Color.White else semantic.tripCardTextPrimary,
                                                fontSize = 12.sp,
                                                modifier = Modifier.padding(horizontal = 12.dp, vertical = 8.dp),
                                            )
                                        }
                                    }
                                }
                            }
                        }

                        // 1. الاسم الكامل *
                        DarkFormTextField(
                            label = if (isArabic) "الاسم الكامل" else "Full Name",
                            value = form.fullNameAr,
                            placeholder = if (isArabic) "اكتب الاسم الكامل للمسافر" else "Enter passenger full name",
                            error = errors.fullNameAr,
                            onValueChange = { v -> onUpdatePassenger(safeIdx) { it.copy(fullNameAr = v) } },
                            testTag = "passenger_${safeIdx}_fullname",
                        )

                        // 2. الجنس *
                        DarkGenderDropdown(
                            label = if (isArabic) "الجنس" else "Gender",
                            selectedGender = form.gender,
                            isArabic = isArabic,
                            error = errors.gender,
                            onSelect = { g -> onUpdatePassenger(safeIdx) { it.copy(gender = g) } },
                            testTag = "passenger_${safeIdx}_gender_dropdown",
                        )

                        // 3. مكان الميلاد *
                        DarkFormTextField(
                            label = if (isArabic) "مكان الميلاد" else "Birth Place",
                            value = form.birthPlace,
                            placeholder = if (isArabic) "المدينة" else "City",
                            error = errors.birthPlace,
                            onValueChange = { v -> onUpdatePassenger(safeIdx) { it.copy(birthPlace = v) } },
                            testTag = "passenger_${safeIdx}_birth_place",
                        )

                        // 4. تاريخ الميلاد *
                        DarkDateSelectorField(
                            label = if (isArabic) "تاريخ الميلاد" else "Birth Date",
                            value = form.birthDate,
                            placeholder = if (isArabic) "اختر التاريخ (YYYY-MM-DD)" else "Select date (YYYY-MM-DD)",
                            error = errors.birthDate,
                            onClick = { dateDialogTarget = safeIdx to InlineDateTarget.BIRTH_DATE },
                            testTag = "passenger_${safeIdx}_birth_date",
                        )

                        // 5. رقم الجواز *
                        DarkFormTextField(
                            label = if (!form.maskedPassportHint.isNullOrBlank()) {
                                if (isArabic) "رقم الجواز (${form.maskedPassportHint})" else "Passport (${form.maskedPassportHint})"
                            } else {
                                if (isArabic) "رقم الجواز" else "Passport Number"
                            },
                            value = form.passportNumber,
                            placeholder = "",
                            error = errors.passportNumber,
                            forceLtr = true,
                            onValueChange = { v -> onUpdatePassenger(safeIdx) { it.copy(passportNumber = v) } },
                            testTag = "passenger_${safeIdx}_passport",
                        )

                        // 6. مكان إصدار الجواز *
                        DarkFormTextField(
                            label = if (isArabic) "مكان إصدار الجواز" else "Passport Issue Place",
                            value = form.passportIssuePlace,
                            placeholder = "",
                            error = errors.passportIssuePlace,
                            onValueChange = { v -> onUpdatePassenger(safeIdx) { it.copy(passportIssuePlace = v) } },
                            testTag = "passenger_${safeIdx}_passport_issue_place",
                        )

                        // 7. تاريخ إصدار الجواز *
                        DarkDateSelectorField(
                            label = if (isArabic) "تاريخ إصدار الجواز" else "Passport Issue Date",
                            value = form.passportIssueDate,
                            placeholder = if (isArabic) "اختر التاريخ (YYYY-MM-DD)" else "Select date (YYYY-MM-DD)",
                            error = errors.passportIssueDate,
                            onClick = { dateDialogTarget = safeIdx to InlineDateTarget.PASSPORT_ISSUE_DATE },
                            testTag = "passenger_${safeIdx}_passport_issue_date",
                        )

                        // 8. رقم الهاتف * (split country dial code dropdown + phone field)
                        DarkPhoneRowField(
                            label = if (isArabic) "رقم الهاتف" else "Phone Number",
                            countryCode = form.phoneCountryCode,
                            phone = form.phone,
                            error = errors.phone ?: errors.phoneCountryCode,
                            onCountryCodeChange = { code ->
                                onUpdatePassenger(safeIdx) { it.copy(phoneCountryCode = code) }
                            },
                            onPhoneChange = { phone ->
                                onUpdatePassenger(safeIdx) { it.copy(phone = phone) }
                            },
                            codeTestTag = "passenger_${safeIdx}_phone_code",
                            phoneTestTag = "passenger_${safeIdx}_phone",
                        )

                        // 9. الجنسية ونوع التأشيرة (عند توفرها من الخادم)
                        if (state.countries.isNotEmpty()) {
                            var natMenu by remember { mutableStateOf(false) }
                            Box {
                                DarkDateSelectorField(
                                    label = if (isArabic) "الجنسية" else "Nationality",
                                    value = form.nationalityName.ifBlank { form.nationalityCode },
                                    placeholder = if (isArabic) "اختر الجنسية" else "Select nationality",
                                    error = null,
                                    onClick = { natMenu = true },
                                    testTag = "passenger_${safeIdx}_nationality",
                                )
                                DropdownMenu(
                                    expanded = natMenu,
                                    onDismissRequest = { natMenu = false },
                                    containerColor = semantic.tripCardSurface,
                                ) {
                                    state.countries.forEach { country ->
                                        DropdownMenuItem(
                                            text = { Text(country.name, color = semantic.tripCardTextPrimary) },
                                            onClick = {
                                                onUpdatePassenger(safeIdx) {
                                                    it.copy(nationalityCode = country.id, nationalityName = country.name)
                                                }
                                                natMenu = false
                                            },
                                        )
                                    }
                                }
                            }
                        }

                        if (state.visaTypes.isNotEmpty()) {
                            var visaMenu by remember { mutableStateOf(false) }
                            val selectedVisa = state.visaTypes.firstOrNull { it.id == form.visaTypeId }
                            Box {
                                DarkDateSelectorField(
                                    label = if (isArabic) "نوع التأشيرة" else "Visa Type",
                                    value = selectedVisa?.localizedName(isArabic).orEmpty(),
                                    placeholder = if (isArabic) "اختر نوع التأشيرة" else "Select visa type",
                                    error = null,
                                    onClick = { visaMenu = true },
                                    testTag = "passenger_${safeIdx}_visa_type",
                                )
                                DropdownMenu(
                                    expanded = visaMenu,
                                    onDismissRequest = { visaMenu = false },
                                    containerColor = semantic.tripCardSurface,
                                ) {
                                    state.visaTypes.forEach { visa ->
                                        DropdownMenuItem(
                                            text = { Text(visa.localizedName(isArabic), color = semantic.tripCardTextPrimary) },
                                            onClick = {
                                                onUpdatePassenger(safeIdx) { it.copy(visaTypeId = visa.id) }
                                                visaMenu = false
                                            },
                                        )
                                    }
                                }
                            }
                            if (selectedVisa?.requiresVisaNumber == true || form.visaNumber.isNotBlank()) {
                                DarkFormTextField(
                                    label = if (isArabic) "رقم التأشيرة" else "Visa Number",
                                    value = form.visaNumber,
                                    placeholder = "",
                                    error = errors.dynamicErrors["visa_number"],
                                    forceLtr = true,
                                    onValueChange = { v -> onUpdatePassenger(safeIdx) { it.copy(visaNumber = v) } },
                                    testTag = "passenger_${safeIdx}_visa_number",
                                )
                            }
                        }

                        // Dynamic server passenger fields
                        state.passengerFields
                            .filter { it.isActive && it.showOnApp }
                            .sortedBy { it.sortOrder }
                            .forEach { def ->
                                val valStr = form.dynamicFields[def.fieldKey].orEmpty()
                                val dynErr = errors.dynamicErrors[def.fieldKey]
                                if (def.fieldType == PassengerFieldType.SELECT && def.options.isNotEmpty()) {
                                    FlowRow(
                                        modifier = Modifier.fillMaxWidth(),
                                        horizontalArrangement = Arrangement.spacedBy(6.dp),
                                        verticalArrangement = Arrangement.spacedBy(6.dp),
                                    ) {
                                        def.options.forEach { opt ->
                                            val chosen = valStr == opt.value
                                            Surface(
                                                modifier = Modifier
                                                    .minimumInteractiveComponentSize()
                                                    .clip(RoundedCornerShape(50))
                                                    .clickable {
                                                        onUpdatePassenger(safeIdx) {
                                                            it.copy(dynamicFields = it.dynamicFields + (def.fieldKey to opt.value))
                                                        }
                                                    },
                                                shape = RoundedCornerShape(50),
                                                color = if (chosen) semantic.tripCardElectricBlue else semantic.formFieldBg,
                                                border = BorderStroke(1.dp, if (chosen) semantic.tripCardCyanAccent else semantic.formFieldBorder),
                                            ) {
                                                Text(
                                                    opt.localizedLabel(isArabic),
                                                    color = if (chosen) Color.White else semantic.tripCardTextPrimary,
                                                    fontSize = 12.sp,
                                                    modifier = Modifier.padding(horizontal = 10.dp, vertical = 6.dp),
                                                )
                                            }
                                        }
                                    }
                                } else {
                                    DarkFormTextField(
                                        label = def.localizedName(isArabic),
                                        value = valStr,
                                        placeholder = def.localizedDescription(isArabic),
                                        error = dynErr,
                                        onValueChange = { v ->
                                            onUpdatePassenger(safeIdx) {
                                                it.copy(dynamicFields = it.dynamicFields + (def.fieldKey to v))
                                            }
                                        },
                                        testTag = "passenger_${safeIdx}_dynamic_${def.fieldKey}",
                                    )
                                }
                            }

                        // Passport document upload + save consent
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.spacedBy(8.dp),
                        ) {
                            Surface(
                                modifier = Modifier
                                    .weight(1f)
                                    .minimumInteractiveComponentSize()
                                    .clip(RoundedCornerShape(14.dp))
                                    .clickable(enabled = state.uploadingPassportForIndex != safeIdx) {
                                        passportPhotoLauncher.launch(
                                            PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly),
                                        )
                                    }
                                    .testTag("inline_upload_passport_photo_$safeIdx"),
                                shape = RoundedCornerShape(14.dp),
                                color = semantic.formFieldBg,
                                border = BorderStroke(1.dp, semantic.formFieldBorder),
                            ) {
                                Row(
                                    modifier = Modifier.padding(horizontal = 10.dp, vertical = 10.dp),
                                    horizontalArrangement = Arrangement.Center,
                                    verticalAlignment = Alignment.CenterVertically,
                                ) {
                                    Icon(Icons.Filled.CloudUpload, contentDescription = null, tint = semantic.tripCardCyanAccent, modifier = Modifier.size(16.dp))
                                    Spacer(Modifier.width(6.dp))
                                    Text(
                                        text = if (!form.passportImagePath.isNullOrBlank()) {
                                            if (isArabic) "✓ تم إرفاق الجواز" else "✓ Passport Uploaded"
                                        } else if (isArabic) {
                                            "صورة الجواز"
                                        } else {
                                            "Passport Photo"
                                        },
                                        color = semantic.tripCardTextPrimary,
                                        fontSize = 12.sp,
                                    )
                                }
                            }
                            Surface(
                                modifier = Modifier
                                    .weight(0.55f)
                                    .minimumInteractiveComponentSize()
                                    .clip(RoundedCornerShape(14.dp))
                                    .clickable(enabled = state.uploadingPassportForIndex != safeIdx) {
                                        passportPdfLauncher.launch(arrayOf("image/*", "application/pdf"))
                                    }
                                    .testTag("inline_upload_passport_pdf_$safeIdx"),
                                shape = RoundedCornerShape(14.dp),
                                color = semantic.formFieldBg,
                                border = BorderStroke(1.dp, semantic.formFieldBorder),
                            ) {
                                Box(
                                    modifier = Modifier.padding(horizontal = 10.dp, vertical = 10.dp),
                                    contentAlignment = Alignment.Center,
                                ) {
                                    Text(if (isArabic) "ملف PDF" else "PDF", color = semantic.tripCardTextPrimary, fontSize = 12.sp)
                                }
                            }
                        }
                        state.passportUploadError?.let { uploadErr ->
                            Text(text = uploadErr, color = semantic.formRequiredRed, fontSize = 12.sp)
                        }
                        Surface(
                            modifier = Modifier
                                .fillMaxWidth()
                                .minimumInteractiveComponentSize()
                                .clip(RoundedCornerShape(12.dp))
                                .clickable {
                                    onUpdatePassenger(safeIdx) { it.copy(consentSave = !it.consentSave) }
                                }
                                .testTag("inline_consent_save_$safeIdx"),
                            shape = RoundedCornerShape(12.dp),
                            color = semantic.formFieldBg,
                            border = BorderStroke(1.dp, if (form.consentSave) semantic.tripCardCyanAccent else semantic.formFieldBorder),
                        ) {
                            Row(
                                modifier = Modifier.padding(horizontal = 12.dp, vertical = 10.dp),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically,
                            ) {
                                Text(
                                    text = if (isArabic) "حفظ بيانات المسافر للحجوزات القادمة" else "Save passenger for future bookings",
                                    color = semantic.tripCardTextPrimary,
                                    fontSize = 12.5.sp,
                                )
                                Text(
                                    text = if (form.consentSave) "✓" else "○",
                                    color = if (form.consentSave) semantic.tripCardCyanAccent else semantic.tripCardTextMuted,
                                    fontSize = 14.sp,
                                    fontWeight = FontWeight.Bold,
                                )
                            }
                        }
                    }

                    // Compact Payment Details (when server returns payment channels)
                    if (state.paymentChannels.isNotEmpty()) {
                        HorizontalDivider(color = semantic.tripCardBorder)
                        DarkCompactPaymentSection(
                            state = state,
                            isArabic = isArabic,
                            onSelectPaymentChannel = onSelectPaymentChannel,
                            onSelectBankAccount = onSelectBankAccount,
                            onTransferReferenceChange = onTransferReferenceChange,
                            onPickReceiptImage = onPickReceiptImage,
                            onClearReceiptImage = onClearReceiptImage,
                        )
                    }

                    if (!state.bookingSubmitError.isNullOrBlank()) {
                        Surface(
                            shape = RoundedCornerShape(12.dp),
                            color = semantic.errorContainer,
                            border = BorderStroke(1.dp, semantic.formRequiredRed.copy(alpha = 0.6f)),
                        ) {
                            Text(
                                text = state.bookingSubmitError,
                                color = if (semantic.isDarkPalette) Color(0xFFFCA5A5) else semantic.error,
                                fontSize = 13.sp,
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .padding(horizontal = 12.dp, vertical = 10.dp),
                            )
                        }
                    }

                    // Primary Blue Gradient Pill CTA: إرسال طلب الحجز
                    val submitEnabled = !state.isSubmittingBooking && state.selectedSeats.isNotEmpty()
                    Button(
                        onClick = onSubmitBookingRequest,
                        enabled = submitEnabled,
                        shape = RoundedCornerShape(50),
                        colors = ButtonDefaults.buttonColors(
                            containerColor = Color.Transparent,
                            contentColor = Color.White,
                            disabledContainerColor = Color.Transparent,
                            disabledContentColor = Color.White.copy(alpha = 0.7f),
                        ),
                        contentPadding = PaddingValues(0.dp),
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(52.dp)
                            .clip(RoundedCornerShape(50))
                            .background(
                                Brush.horizontalGradient(
                                    colors = if (submitEnabled) {
                                        listOf(
                                            Color(0xFF1890FF),
                                            semantic.tripCardElectricBlueEnd,
                                        )
                                    } else {
                                        listOf(
                                            semantic.tripCardElectricBlue.copy(alpha = 0.45f),
                                            semantic.tripCardElectricBlueEnd.copy(alpha = 0.45f),
                                        )
                                    },
                                ),
                            )
                            .testTag("submit_booking_request_button"),
                    ) {
                        Row(
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(horizontal = 20.dp),
                            horizontalArrangement = Arrangement.Center,
                            verticalAlignment = Alignment.CenterVertically,
                        ) {
                            if (state.isSubmittingBooking) {
                                CircularProgressIndicator(
                                    modifier = Modifier.size(20.dp),
                                    color = Color.White,
                                    strokeWidth = 2.dp,
                                )
                            } else {
                                Text(
                                    text = if (isArabic) "إرسال طلب الحجز" else "Submit Booking Request",
                                    fontSize = 15.5.sp,
                                    fontWeight = FontWeight.Bold,
                                )
                                Spacer(Modifier.width(10.dp))
                                Icon(
                                    imageVector = Icons.AutoMirrored.Filled.Send,
                                    contentDescription = null,
                                    modifier = Modifier.size(18.dp),
                                )
                            }
                        }
                    }
                }
            }
        }
    }

    if (dateDialogTarget != null) {
        val (idx, target) = dateDialogTarget!!
        val targetPassenger = state.passengers.getOrNull(idx)
        val initialDate = when (target) {
            InlineDateTarget.BIRTH_DATE -> targetPassenger?.birthDate.orEmpty()
            InlineDateTarget.PASSPORT_ISSUE_DATE -> targetPassenger?.passportIssueDate.orEmpty()
        }
        val dialogTitle = when (target) {
            InlineDateTarget.BIRTH_DATE -> if (isArabic) "اختر تاريخ الميلاد" else "Select Birth Date"
            InlineDateTarget.PASSPORT_ISSUE_DATE -> if (isArabic) "اختر تاريخ إصدار الجواز" else "Select Passport Issue Date"
        }
        val mode = when (target) {
            InlineDateTarget.BIRTH_DATE -> RihlaDatePickerMode.BIRTH_DATE
            InlineDateTarget.PASSPORT_ISSUE_DATE -> RihlaDatePickerMode.PASSPORT_ISSUE_DATE
        }
        RihlaDatePickerDialog(
            title = dialogTitle,
            initialDate = initialDate,
            mode = mode,
            isArabic = isArabic,
            darkWebsiteStyle = semantic.isDarkPalette,
            onDismiss = { dateDialogTarget = null },
            onConfirm = { formatted ->
                onUpdatePassenger(idx) { f ->
                    when (target) {
                        InlineDateTarget.BIRTH_DATE -> f.copy(birthDate = formatted)
                        InlineDateTarget.PASSPORT_ISSUE_DATE -> f.copy(passportIssueDate = formatted)
                    }
                }
                dateDialogTarget = null
            },
        )
    }
}

@Composable
private fun RequiredFieldLabel(label: String) {
    val semantic = LocalRihlaSemanticColors.current
    Text(
        text = buildAnnotatedString {
            withStyle(SpanStyle(color = semantic.tripCardTextPrimary, fontWeight = FontWeight.SemiBold)) {
                append(label)
            }
            withStyle(SpanStyle(color = semantic.formRequiredRed, fontWeight = FontWeight.Bold)) {
                append(" *")
            }
        },
        fontSize = 13.sp,
    )
}

@Composable
private fun DarkFormTextField(
    label: String,
    value: String,
    placeholder: String,
    error: String?,
    onValueChange: (String) -> Unit,
    testTag: String,
    forceLtr: Boolean = false,
) {
    val semantic = LocalRihlaSemanticColors.current
    Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
        RequiredFieldLabel(label)
        val fieldContent: @Composable () -> Unit = {
            OutlinedTextField(
                value = value,
                onValueChange = onValueChange,
                placeholder = {
                    if (placeholder.isNotBlank()) {
                        Text(
                            text = placeholder,
                            color = semantic.tripCardTextMuted.copy(alpha = 0.65f),
                            fontSize = 13.5.sp,
                        )
                    }
                },
                singleLine = true,
                isError = error != null,
                textStyle = TextStyle(color = semantic.tripCardTextPrimary, fontSize = 14.sp),
                shape = RoundedCornerShape(14.dp),
                colors = OutlinedTextFieldDefaults.colors(
                    focusedContainerColor = semantic.formFieldBg,
                    unfocusedContainerColor = semantic.formFieldBg,
                    errorContainerColor = semantic.formFieldBg,
                    focusedBorderColor = semantic.tripCardCyanAccent,
                    unfocusedBorderColor = semantic.formFieldBorder,
                    errorBorderColor = semantic.formRequiredRed,
                    cursorColor = semantic.tripCardCyanAccent,
                ),
                modifier = Modifier
                    .fillMaxWidth()
                    .testTag(testTag),
            )
        }
        if (forceLtr) {
            CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
                fieldContent()
            }
        } else {
            fieldContent()
        }
        if (error != null) {
            Text(text = error, color = semantic.formRequiredRed, fontSize = 11.5.sp)
        }
    }
}

@Composable
private fun DarkGenderDropdown(
    label: String,
    selectedGender: PassengerGender?,
    isArabic: Boolean,
    error: String?,
    onSelect: (PassengerGender) -> Unit,
    testTag: String,
) {
    val semantic = LocalRihlaSemanticColors.current
    var expanded by remember { mutableStateOf(false) }
    val displayText = when (selectedGender) {
        PassengerGender.MALE -> if (isArabic) "ذكر" else "Male"
        PassengerGender.FEMALE -> if (isArabic) "أنثى" else "Female"
        null -> if (isArabic) "اختر الجنس" else "Select gender"
    }
    Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
        RequiredFieldLabel(label)
        Box {
            Surface(
                modifier = Modifier
                    .fillMaxWidth()
                    .height(54.dp)
                    .clip(RoundedCornerShape(14.dp))
                    .clickable { expanded = true }
                    .testTag(testTag),
                shape = RoundedCornerShape(14.dp),
                color = semantic.formFieldBg,
                border = BorderStroke(1.dp, if (error != null) semantic.formRequiredRed else semantic.formFieldBorder),
            ) {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 14.dp),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Text(
                        text = displayText,
                        color = semantic.tripCardTextPrimary,
                        fontSize = 14.sp,
                        fontWeight = if (selectedGender == null) FontWeight.Medium else FontWeight.SemiBold,
                    )
                    Icon(
                        imageVector = Icons.Filled.KeyboardArrowDown,
                        contentDescription = null,
                        tint = semantic.tripCardTextMuted,
                        modifier = Modifier.size(20.dp),
                    )
                }
            }
            DropdownMenu(
                expanded = expanded,
                onDismissRequest = { expanded = false },
                containerColor = semantic.tripCardSurface,
            ) {
                DropdownMenuItem(
                    text = { Text(if (isArabic) "ذكر" else "Male", color = semantic.tripCardTextPrimary) },
                    onClick = {
                        onSelect(PassengerGender.MALE)
                        expanded = false
                    },
                )
                DropdownMenuItem(
                    text = { Text(if (isArabic) "أنثى" else "Female", color = semantic.tripCardTextPrimary) },
                    onClick = {
                        onSelect(PassengerGender.FEMALE)
                        expanded = false
                    },
                )
            }
        }
        if (error != null) {
            Text(text = error, color = semantic.formRequiredRed, fontSize = 11.5.sp)
        }
    }
}

@Composable
private fun DarkDateSelectorField(
    label: String,
    value: String,
    placeholder: String,
    error: String?,
    onClick: () -> Unit,
    testTag: String,
) {
    val semantic = LocalRihlaSemanticColors.current
    Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
        RequiredFieldLabel(label)
        Surface(
            modifier = Modifier
                .fillMaxWidth()
                .height(54.dp)
                .clip(RoundedCornerShape(14.dp))
                .clickable(onClick = onClick)
                .testTag(testTag),
            shape = RoundedCornerShape(14.dp),
            color = semantic.formFieldBg,
            border = BorderStroke(1.dp, if (error != null) semantic.formRequiredRed else semantic.formFieldBorder),
        ) {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 14.dp),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically,
            ) {
                if (value.isBlank()) {
                    Text(
                        text = placeholder,
                        color = semantic.tripCardTextMuted.copy(alpha = 0.72f),
                        fontSize = 13.5.sp,
                    )
                } else {
                    CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
                        Text(
                            text = value,
                            color = semantic.tripCardTextPrimary,
                            fontSize = 14.sp,
                            fontWeight = FontWeight.SemiBold,
                        )
                    }
                }
                Icon(
                    imageVector = Icons.Filled.CalendarMonth,
                    contentDescription = label,
                    tint = semantic.tripCardCyanAccent,
                    modifier = Modifier.size(20.dp),
                )
            }
        }
        if (error != null) {
            Text(text = error, color = semantic.formRequiredRed, fontSize = 11.5.sp)
        }
    }
}

@Composable
private fun DarkPhoneRowField(
    label: String,
    countryCode: String,
    phone: String,
    error: String?,
    onCountryCodeChange: (String) -> Unit,
    onPhoneChange: (String) -> Unit,
    codeTestTag: String,
    phoneTestTag: String,
) {
    val semantic = LocalRihlaSemanticColors.current
    var codeMenuOpen by remember { mutableStateOf(false) }
    val activeDial = dialCountries.firstOrNull { it.dialCode == countryCode.trim() }
        ?: DialCountryChoice("\uD83C\uDDFE\uD83C\uDDEA", countryCode.ifBlank { "+967" }, "")

    Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
        RequiredFieldLabel(label)
        CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(10.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
            Box(modifier = Modifier.weight(0.38f)) {
                Surface(
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(54.dp)
                        .clip(RoundedCornerShape(14.dp))
                        .clickable { codeMenuOpen = true }
                        .testTag(codeTestTag),
                    shape = RoundedCornerShape(14.dp),
                    color = semantic.formFieldBg,
                    border = BorderStroke(1.dp, semantic.formFieldBorder),
                ) {
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(horizontal = 10.dp),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        Text(
                            text = "${activeDial.flag} \u200E${activeDial.dialCode}",
                            color = semantic.tripCardTextPrimary,
                            fontSize = 13.5.sp,
                            fontWeight = FontWeight.SemiBold,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis,
                        )
                        Icon(
                            imageVector = Icons.Filled.KeyboardArrowDown,
                            contentDescription = null,
                            tint = semantic.tripCardTextMuted,
                            modifier = Modifier.size(18.dp),
                        )
                    }
                }
                DropdownMenu(
                    expanded = codeMenuOpen,
                    onDismissRequest = { codeMenuOpen = false },
                    containerColor = semantic.tripCardSurface,
                ) {
                    dialCountries.forEach { choice ->
                        DropdownMenuItem(
                            text = { Text("${choice.flag} ${choice.dialCode} (${choice.labelAr})", color = semantic.tripCardTextPrimary) },
                            onClick = {
                                onCountryCodeChange(choice.dialCode)
                                codeMenuOpen = false
                            },
                        )
                    }
                }
            }

            Box(modifier = Modifier.weight(0.62f)) {
                CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
                    OutlinedTextField(
                        value = phone,
                        onValueChange = onPhoneChange,
                        placeholder = {
                            Text(
                                text = "7xxxxxxxx",
                                color = semantic.tripCardTextMuted.copy(alpha = 0.65f),
                                fontSize = 14.sp,
                                textAlign = TextAlign.End,
                                modifier = Modifier.fillMaxWidth(),
                            )
                        },
                        singleLine = true,
                        isError = error != null,
                        keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Phone),
                        textStyle = TextStyle(color = semantic.tripCardTextPrimary, fontSize = 14.sp, textAlign = TextAlign.End),
                        shape = RoundedCornerShape(14.dp),
                        colors = OutlinedTextFieldDefaults.colors(
                            focusedContainerColor = semantic.formFieldBg,
                            unfocusedContainerColor = semantic.formFieldBg,
                            errorContainerColor = semantic.formFieldBg,
                            focusedBorderColor = semantic.tripCardCyanAccent,
                            unfocusedBorderColor = semantic.formFieldBorder,
                            errorBorderColor = semantic.formRequiredRed,
                            cursorColor = semantic.tripCardCyanAccent,
                        ),
                        modifier = Modifier
                            .fillMaxWidth()
                            .testTag(phoneTestTag),
                    )
                }
            }
            }
        }
        if (error != null) {
            Text(text = error, color = semantic.formRequiredRed, fontSize = 11.5.sp)
        }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun DarkCompactPaymentSection(
    state: BookingFlowUiState,
    isArabic: Boolean,
    onSelectPaymentChannel: (PaymentChannelOption) -> Unit,
    onSelectBankAccount: (BankAccountOption) -> Unit,
    onTransferReferenceChange: (String) -> Unit,
    onPickReceiptImage: () -> Unit,
    onClearReceiptImage: () -> Unit,
) {
    val semantic = LocalRihlaSemanticColors.current
    val selectedChannel = state.selectedPaymentChannel

    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
        Text(
            text = if (isArabic) "طريقة الدفع" else "Payment Method",
            color = semantic.tripCardGoldStart,
            fontSize = 13.5.sp,
            fontWeight = FontWeight.Bold,
        )

        FlowRow(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            state.paymentChannels.forEach { channel ->
                val isSelected = selectedChannel?.id == channel.id
                Surface(
                    modifier = Modifier
                        .minimumInteractiveComponentSize()
                        .clip(RoundedCornerShape(12.dp))
                        .clickable { onSelectPaymentChannel(channel) },
                    shape = RoundedCornerShape(12.dp),
                    color = if (isSelected) semantic.tripCardElectricBlue.copy(alpha = 0.22f) else semantic.formFieldBg,
                    border = BorderStroke(
                        1.dp,
                        if (isSelected) semantic.tripCardCyanAccent else semantic.formFieldBorder,
                    ),
                ) {
                    Text(
                        text = channel.name,
                        color = if (isSelected) semantic.tripCardCyanAccent else semantic.tripCardTextPrimary,
                        fontSize = 12.5.sp,
                        fontWeight = FontWeight.SemiBold,
                        modifier = Modifier.padding(horizontal = 12.dp, vertical = 10.dp),
                    )
                }
            }
        }

        if (selectedChannel != null && selectedChannel.bankAccounts.isNotEmpty()) {
            var bankExpanded by remember { mutableStateOf(false) }
            val currentBank = state.selectedBankAccount ?: selectedChannel.bankAccounts.first()
            Box {
                Surface(
                    modifier = Modifier
                        .fillMaxWidth()
                        .minimumInteractiveComponentSize()
                        .clip(RoundedCornerShape(14.dp))
                        .clickable { bankExpanded = true },
                    shape = RoundedCornerShape(14.dp),
                    color = semantic.formFieldBg,
                    border = BorderStroke(1.dp, semantic.formFieldBorder),
                ) {
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(horizontal = 12.dp, vertical = 12.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.SpaceBetween,
                    ) {
                        Row(
                            modifier = Modifier.weight(1f),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(8.dp),
                        ) {
                            Icon(
                                imageVector = Icons.Filled.AccountBalance,
                                contentDescription = null,
                                tint = semantic.tripCardCyanAccent,
                                modifier = Modifier.size(18.dp),
                            )
                            Text(
                                text = "${currentBank.bankName} - ${currentBank.accountNumber}",
                                color = semantic.tripCardTextPrimary,
                                fontSize = 13.sp,
                                maxLines = 1,
                                overflow = TextOverflow.Ellipsis,
                            )
                        }
                        Icon(
                            imageVector = Icons.Filled.KeyboardArrowDown,
                            contentDescription = null,
                            tint = semantic.tripCardTextMuted,
                        )
                    }
                }
                DropdownMenu(
                    expanded = bankExpanded,
                    onDismissRequest = { bankExpanded = false },
                    containerColor = semantic.tripCardSurface,
                ) {
                    selectedChannel.bankAccounts.forEach { bank ->
                        DropdownMenuItem(
                            text = { Text("${bank.bankName} (${bank.accountNumber})", color = semantic.tripCardTextPrimary) },
                            onClick = {
                                onSelectBankAccount(bank)
                                bankExpanded = false
                            },
                        )
                    }
                }
            }
        }

        if (selectedChannel?.requiresTransferReference == true) {
            DarkFormTextField(
                label = if (isArabic) "رقم مرجع التحويل" else "Transfer Reference",
                value = state.transferReference,
                placeholder = if (isArabic) "مثال: REF-10023" else "e.g. REF-10023",
                error = null,
                forceLtr = true,
                onValueChange = onTransferReferenceChange,
                testTag = "transfer_reference_input",
            )
        }

        if (selectedChannel?.requiresReceiptUpload == true) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(8.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Surface(
                    modifier = Modifier
                        .weight(1f)
                        .minimumInteractiveComponentSize()
                        .clip(RoundedCornerShape(14.dp))
                        .clickable(onClick = onPickReceiptImage)
                        .testTag("upload_receipt_button"),
                    shape = RoundedCornerShape(14.dp),
                    color = semantic.formFieldBg,
                    border = BorderStroke(1.dp, semantic.formFieldBorder),
                ) {
                    Row(
                        modifier = Modifier.padding(horizontal = 12.dp, vertical = 12.dp),
                        horizontalArrangement = Arrangement.Center,
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        Icon(
                            imageVector = Icons.Filled.CloudUpload,
                            contentDescription = null,
                            tint = semantic.tripCardCyanAccent,
                            modifier = Modifier.size(18.dp),
                        )
                        Spacer(Modifier.width(8.dp))
                        Text(
                            text = state.receiptFileName ?: if (isArabic) "إرفاق صورة إشعار التحويل" else "Attach Receipt",
                            color = semantic.tripCardTextPrimary,
                            fontSize = 13.sp,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis,
                        )
                    }
                }
                if (state.receiptUriString != null) {
                    Surface(
                        modifier = Modifier
                            .minimumInteractiveComponentSize()
                            .clip(RoundedCornerShape(14.dp))
                            .clickable(onClick = onClearReceiptImage)
                            .testTag("delete_receipt_button"),
                        shape = RoundedCornerShape(14.dp),
                        color = semantic.errorContainer,
                    ) {
                        Icon(
                            imageVector = Icons.Filled.DeleteOutline,
                            contentDescription = if (isArabic) "حذف الصورة" else "Delete Image",
                            tint = semantic.formRequiredRed,
                            modifier = Modifier.padding(12.dp),
                        )
                    }
                }
            }
            if (!state.receiptError.isNullOrBlank()) {
                Text(text = state.receiptError, color = semantic.formRequiredRed, fontSize = 12.sp)
            }
            if (!state.receiptUriString.isNullOrBlank()) {
                AsyncImage(
                    model = state.receiptUriString,
                    contentDescription = if (isArabic) "معاينة إشعار الدفع" else "Receipt preview",
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(140.dp)
                        .clip(RoundedCornerShape(14.dp)),
                    contentScale = ContentScale.Crop,
                )
            }
        }
    }
}
