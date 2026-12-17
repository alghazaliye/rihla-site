package com.example.ui.screens

import com.example.core.validation.SeatLayoutCalculator

import android.provider.OpenableColumns
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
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
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Badge
import androidx.compose.material.icons.filled.CalendarMonth
import androidx.compose.material.icons.filled.CloudUpload
import androidx.compose.material.icons.filled.KeyboardArrowDown
import androidx.compose.material.icons.filled.Person
import androidx.compose.material.icons.filled.PersonAdd
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.Checkbox
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilterChip
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.minimumInteractiveComponentSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import com.example.R
import com.example.core.validation.Validators
import com.example.domain.model.CanonicalPassengerField
import com.example.domain.model.CountryOption
import com.example.domain.model.PassengerFieldDef
import com.example.domain.model.PassengerFieldErrors
import com.example.domain.model.PassengerFieldSchema
import com.example.domain.model.PassengerFieldType
import com.example.domain.model.PassengerForm
import com.example.domain.model.PassengerGender
import com.example.domain.model.SavedPassenger
import com.example.domain.model.UserProfile
import com.example.domain.model.VisaTypeOption
import com.example.ui.components.InlineErrorBanner
import com.example.ui.components.LtrOutlinedTextField
import com.example.ui.components.RihlaDatePickerDialog
import com.example.ui.components.RihlaDatePickerMode
import com.example.ui.components.RihlaPrimaryButton
import com.example.ui.components.RihlaTopAppBar
import com.example.ui.viewmodel.BookingFlowUiState

private enum class DateTargetField { BIRTH_DATE, PASSPORT_ISSUE_DATE }

@OptIn(ExperimentalMaterial3Api::class, ExperimentalLayoutApi::class)
@Composable
fun PassengersScreen(
    state: BookingFlowUiState,
    currentUser: UserProfile?,
    isArabic: Boolean,
    onUpdatePassenger: (Int, (PassengerForm) -> PassengerForm) -> Unit,
    onPrefillFromAccount: () -> Unit,
    onReviewBooking: () -> Unit,
    onBack: () -> Unit,
    onApplySavedPassenger: (Int, SavedPassenger) -> Unit = { _, _ -> },
    onUploadPassportDocument: (Int, ByteArray, String, String) -> Unit = { _, _, _, _ -> },
) {
    var dateDialogTarget by remember { mutableStateOf<Pair<Int, DateTargetField>?>(null) }
    var activePassengerIndex by remember(state.passengers.size) { mutableIntStateOf(0) }

    // If validation fails on another passenger tab, jump automatically to the first passenger with errors
    LaunchedEffect(state.passengerErrors) {
        val firstInvalid = state.passengerErrors.entries.firstOrNull { it.value.hasErrors }?.key
        if (firstInvalid != null && firstInvalid in state.passengers.indices) {
            activePassengerIndex = firstInvalid
        }
    }

    Scaffold(
        topBar = {
            RihlaTopAppBar(
                title = stringResource(R.string.passengers_title),
                onBack = onBack,
            )
        },
        bottomBar = {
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
                        onClick = onBack,
                        modifier = Modifier
                            .weight(0.38f)
                            .minimumInteractiveComponentSize()
                            .testTag("passengers_previous_button"),
                    ) {
                        Text(if (isArabic) "السابق" else "Previous")
                    }
                    RihlaPrimaryButton(
                        text = if (isArabic) "متابعة" else "Continue",
                        onClick = onReviewBooking,
                        enabled = state.passengers.isNotEmpty(),
                        modifier = Modifier.weight(0.62f),
                        testTag = "passengers_review_button",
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
                Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    Text(
                        text = if (isArabic) "الخطوة 2 من 3 • بيانات المسافرين حسب المقاعد المختارة" else "Step 2 of 3 • Passenger Details",
                        style = MaterialTheme.typography.labelLarge,
                        color = MaterialTheme.colorScheme.primary,
                    )
                    LinearProgressIndicator(
                        progress = { 0.66f },
                        modifier = Modifier.fillMaxWidth(),
                    )
                }

                if (currentUser != null && state.passengers.isNotEmpty() && activePassengerIndex == 0) {
                    OutlinedButton(
                        onClick = onPrefillFromAccount,
                        modifier = Modifier
                            .fillMaxWidth()
                            .minimumInteractiveComponentSize()
                            .testTag("prefill_account_button"),
                    ) {
                        Icon(Icons.Filled.PersonAdd, contentDescription = null)
                        Spacer(Modifier.width(8.dp))
                        Text(text = stringResource(R.string.prefill_from_account))
                    }
                }

                // Multi-passenger selector tabs when more than 1 passenger
                if (state.passengers.size > 1) {
                    FlowRow(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.spacedBy(8.dp),
                        verticalArrangement = Arrangement.spacedBy(8.dp),
                    ) {
                        state.passengers.forEachIndexed { index, form ->
                            val isSelected = activePassengerIndex == index
                            val hasError = state.passengerErrors[index]?.hasErrors == true
                            Surface(
                                modifier = Modifier
                                    .minimumInteractiveComponentSize()
                                    .clip(RoundedCornerShape(14.dp))
                                    .clickable { activePassengerIndex = index }
                                    .testTag("passenger_tab_$index"),
                                shape = RoundedCornerShape(14.dp),
                                color = when {
                                    isSelected -> MaterialTheme.colorScheme.primary
                                    hasError -> MaterialTheme.colorScheme.errorContainer
                                    else -> MaterialTheme.colorScheme.surface
                                },
                                border = BorderStroke(
                                    1.dp,
                                    when {
                                        isSelected -> MaterialTheme.colorScheme.primary
                                        hasError -> MaterialTheme.colorScheme.error
                                        else -> MaterialTheme.colorScheme.outlineVariant
                                    },
                                ),
                            ) {
                                Row(
                                    modifier = Modifier.padding(horizontal = 12.dp, vertical = 10.dp),
                                    verticalAlignment = Alignment.CenterVertically,
                                    horizontalArrangement = Arrangement.spacedBy(6.dp),
                                ) {
                                    Text(
                                        text = if (isArabic) {
                                            "مسافر ${index + 1} (${SeatLayoutCalculator.toArabicNumerals(form.seatNumber)})"
                                        } else {
                                            "Passenger ${index + 1} (${form.seatNumber})"
                                        },
                                        style = MaterialTheme.typography.labelLarge,
                                        color = when {
                                            isSelected -> MaterialTheme.colorScheme.onPrimary
                                            hasError -> MaterialTheme.colorScheme.onErrorContainer
                                            else -> MaterialTheme.colorScheme.onSurface
                                        },
                                    )
                                    if (hasError) {
                                        Box(
                                            modifier = Modifier
                                                .size(8.dp)
                                                .clip(CircleShape)
                                                .background(
                                                    if (isSelected) MaterialTheme.colorScheme.onPrimary else MaterialTheme.colorScheme.error,
                                                ),
                                        )
                                    }
                                }
                            }
                        }
                    }
                }

                val safeIndex = activePassengerIndex.coerceIn(0, (state.passengers.size - 1).coerceAtLeast(0))
                state.passengers.getOrNull(safeIndex)?.let { form ->
                    PassengerFormCard(
                        index = safeIndex,
                        form = form,
                        errors = state.passengerErrors[safeIndex] ?: PassengerFieldErrors(),
                        savedPassengers = state.savedPassengers,
                        countries = state.countries,
                        visaTypes = state.visaTypes,
                        dynamicFieldDefs = state.passengerFields,
                        isUploadingPassport = state.uploadingPassportForIndex == safeIndex,
                        passportUploadError = state.passportUploadError,
                        isArabic = isArabic,
                        onUpdate = { transform -> onUpdatePassenger(safeIndex, transform) },
                        onApplySavedPassenger = { saved -> onApplySavedPassenger(safeIndex, saved) },
                        onUploadPassportDocument = { bytes, name, mime ->
                            onUploadPassportDocument(safeIndex, bytes, name, mime)
                        },
                        onPickBirthDate = { dateDialogTarget = safeIndex to DateTargetField.BIRTH_DATE },
                        onPickPassportIssueDate = { dateDialogTarget = safeIndex to DateTargetField.PASSPORT_ISSUE_DATE },
                    )
                }

                Spacer(Modifier.height(20.dp))
            }
        }
    }

    if (dateDialogTarget != null) {
        val (idx, target) = dateDialogTarget!!
        val targetForm = state.passengers.getOrNull(idx)
        val initialDate = when (target) {
            DateTargetField.BIRTH_DATE -> targetForm?.birthDate.orEmpty()
            DateTargetField.PASSPORT_ISSUE_DATE -> targetForm?.passportIssueDate.orEmpty()
        }
        val title = when (target) {
            DateTargetField.BIRTH_DATE -> if (isArabic) "اختر تاريخ الميلاد" else "Select Birth Date"
            DateTargetField.PASSPORT_ISSUE_DATE -> if (isArabic) "اختر تاريخ إصدار الجواز" else "Select Passport Issue Date"
        }
        val mode = when (target) {
            DateTargetField.BIRTH_DATE -> RihlaDatePickerMode.BIRTH_DATE
            DateTargetField.PASSPORT_ISSUE_DATE -> RihlaDatePickerMode.PASSPORT_ISSUE_DATE
        }
        RihlaDatePickerDialog(
            title = title,
            initialDate = initialDate,
            mode = mode,
            isArabic = isArabic,
            darkWebsiteStyle = false,
            onDismiss = { dateDialogTarget = null },
            onConfirm = { formatted ->
                onUpdatePassenger(idx) { f ->
                    when (target) {
                        DateTargetField.BIRTH_DATE -> f.copy(birthDate = formatted)
                        DateTargetField.PASSPORT_ISSUE_DATE -> f.copy(passportIssueDate = formatted)
                    }
                }
                dateDialogTarget = null
            },
        )
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun PassengerFormCard(
    index: Int,
    form: PassengerForm,
    errors: PassengerFieldErrors,
    savedPassengers: List<SavedPassenger>,
    countries: List<CountryOption>,
    visaTypes: List<VisaTypeOption>,
    dynamicFieldDefs: List<PassengerFieldDef>,
    isUploadingPassport: Boolean,
    passportUploadError: String?,
    isArabic: Boolean,
    onUpdate: ((PassengerForm) -> PassengerForm) -> Unit,
    onApplySavedPassenger: (SavedPassenger) -> Unit,
    onUploadPassportDocument: (ByteArray, String, String) -> Unit,
    onPickBirthDate: () -> Unit,
    onPickPassportIssueDate: () -> Unit,
) {
    val context = LocalContext.current
    var showNationalityMenu by remember { mutableStateOf(false) }
    var showVisaMenu by remember { mutableStateOf(false) }

    val handleDocUri: (android.net.Uri) -> Unit = { uri ->
        val mime = context.contentResolver.getType(uri) ?: "image/jpeg"
        var fileName = "passport.jpg"
        context.contentResolver.query(uri, null, null, null, null)?.use { cursor ->
            val idx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
            if (cursor.moveToFirst() && idx >= 0) {
                fileName = cursor.getString(idx) ?: fileName
            }
        }
        val bytes = context.contentResolver.openInputStream(uri)?.use { it.readBytes() }
        if (bytes != null) onUploadPassportDocument(bytes, fileName, mime)
    }

    val passportImageLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.PickVisualMedia(),
    ) { uri -> if (uri != null) handleDocUri(uri) }

    val passportDocLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.OpenDocument(),
    ) { uri -> if (uri != null) handleDocUri(uri) }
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
                Text(
                    text = if (isArabic) "المسافر ${index + 1}" else "Passenger ${index + 1}",
                    style = MaterialTheme.typography.titleMedium,
                    fontWeight = FontWeight.Bold,
                )
                Surface(
                    shape = MaterialTheme.shapes.small,
                    color = MaterialTheme.colorScheme.primaryContainer,
                ) {
                    Text(
                        text = if (isArabic) {
                            "مقعد ${SeatLayoutCalculator.toArabicNumerals(form.seatNumber)}"
                        } else {
                            "Seat ${form.seatNumber}"
                        },
                        style = MaterialTheme.typography.labelMedium,
                        color = MaterialTheme.colorScheme.onPrimaryContainer,
                        modifier = Modifier.padding(horizontal = 10.dp, vertical = 4.dp),
                    )
                }
            }

            val uniqueSavedPassengers = remember(savedPassengers) {
                savedPassengers.distinctBy { it.id.ifBlank { "${it.fullNameAr}:${it.phone}:${it.passportNumberMasked}" } }
            }
            fun isFieldVisible(canonical: CanonicalPassengerField): Boolean =
                PassengerFieldSchema.isCanonicalVisible(dynamicFieldDefs, canonical)
            fun isFieldRequired(canonical: CanonicalPassengerField, defaultRequired: Boolean = true): Boolean =
                PassengerFieldSchema.isCanonicalRequired(dynamicFieldDefs, canonical, defaultRequired)
            fun canonicalLabel(
                canonical: CanonicalPassengerField,
                defaultAr: String,
                defaultEn: String,
                defaultRequired: Boolean = true,
            ): String {
                val base = PassengerFieldSchema.canonicalDef(dynamicFieldDefs, canonical)
                    ?.localizedName(isArabic)
                    ?.takeIf { it.isNotBlank() }
                    ?: if (isArabic) defaultAr else defaultEn
                return if (isFieldRequired(canonical, defaultRequired)) "$base *" else base
            }
            val customDynamicFields = remember(dynamicFieldDefs) {
                PassengerFieldSchema.customAppFields(dynamicFieldDefs)
            }

            // Saved Passengers quick prefill
            if (uniqueSavedPassengers.isNotEmpty()) {
                Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    Text(
                        text = if (isArabic) "تعبئة من المسافرين المحفوظين" else "Prefill from Saved Passengers",
                        style = MaterialTheme.typography.labelMedium,
                        color = MaterialTheme.colorScheme.primary,
                    )
                    FlowRow(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.spacedBy(6.dp),
                        verticalArrangement = Arrangement.spacedBy(6.dp),
                    ) {
                        uniqueSavedPassengers.forEach { saved ->
                            FilterChip(
                                selected = form.savedPassengerId == saved.id,
                                onClick = { onApplySavedPassenger(saved) },
                                label = { Text(saved.fullNameAr) },
                                modifier = Modifier.testTag("passenger_${index}_saved_${saved.id}"),
                            )
                        }
                    }
                }
            }

            // Group 1: Identity & Contact
            val hasIdentitySection = isFieldVisible(CanonicalPassengerField.FULL_NAME_AR) ||
                isFieldVisible(CanonicalPassengerField.GENDER) ||
                isFieldVisible(CanonicalPassengerField.PHONE_COUNTRY_CODE) ||
                isFieldVisible(CanonicalPassengerField.PHONE)

            if (hasIdentitySection) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp),
                ) {
                    Icon(Icons.Filled.Person, contentDescription = null, modifier = Modifier.size(16.dp), tint = MaterialTheme.colorScheme.primary)
                    Text(
                        text = if (isArabic) "البيانات الشخصية والتواصل" else "Personal & Contact",
                        style = MaterialTheme.typography.labelLarge,
                        color = MaterialTheme.colorScheme.primary,
                    )
                }
            }

            if (isFieldVisible(CanonicalPassengerField.FULL_NAME_AR)) {
                OutlinedTextField(
                    value = form.fullNameAr,
                    onValueChange = { v -> onUpdate { it.copy(fullNameAr = v) } },
                    label = { Text(canonicalLabel(CanonicalPassengerField.FULL_NAME_AR, "الاسم الكامل بالعربية", "Full Name (Arabic)")) },
                    isError = errors.fullNameAr != null,
                    supportingText = errors.fullNameAr?.let { e -> { Text(e) } },
                    singleLine = true,
                    shape = MaterialTheme.shapes.small,
                    modifier = Modifier
                        .fillMaxWidth()
                        .testTag("passenger_${index}_fullname"),
                )
            }

            // Gender selection
            if (isFieldVisible(CanonicalPassengerField.GENDER)) {
                Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
                    Text(
                        text = canonicalLabel(CanonicalPassengerField.GENDER, "الجنس", "Gender"),
                        style = MaterialTheme.typography.labelMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                    )
                    Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                        FilterChip(
                            selected = form.gender == PassengerGender.MALE,
                            onClick = { onUpdate { it.copy(gender = PassengerGender.MALE) } },
                            label = { Text(if (isArabic) "ذكر" else "Male") },
                            modifier = Modifier.testTag("passenger_${index}_gender_male"),
                        )
                        FilterChip(
                            selected = form.gender == PassengerGender.FEMALE,
                            onClick = { onUpdate { it.copy(gender = PassengerGender.FEMALE) } },
                            label = { Text(if (isArabic) "أنثى" else "Female") },
                            modifier = Modifier.testTag("passenger_${index}_gender_female"),
                        )
                    }
                    if (errors.gender != null) {
                        Text(
                            text = errors.gender,
                            style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.error,
                        )
                    }
                }
            }

            val showPhoneCode = isFieldVisible(CanonicalPassengerField.PHONE_COUNTRY_CODE)
            val showPhone = isFieldVisible(CanonicalPassengerField.PHONE)
            if (showPhoneCode || showPhone) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    if (showPhoneCode) {
                        LtrOutlinedTextField(
                            value = form.phoneCountryCode,
                            onValueChange = { v -> onUpdate { it.copy(phoneCountryCode = v) } },
                            label = canonicalLabel(CanonicalPassengerField.PHONE_COUNTRY_CODE, "رمز الدولة", "Code"),
                            isError = errors.phoneCountryCode != null,
                            supportingText = errors.phoneCountryCode,
                            keyboardType = KeyboardType.Phone,
                            modifier = if (showPhone) Modifier.weight(0.32f) else Modifier.fillMaxWidth(),
                            testTag = "passenger_${index}_phone_code",
                        )
                    }
                    if (showPhone) {
                        LtrOutlinedTextField(
                            value = form.phone,
                            onValueChange = { v -> onUpdate { it.copy(phone = v) } },
                            label = canonicalLabel(CanonicalPassengerField.PHONE, "رقم الهاتف", "Phone"),
                            isError = errors.phone != null,
                            supportingText = errors.phone,
                            keyboardType = KeyboardType.Phone,
                            modifier = if (showPhoneCode) Modifier.weight(0.68f) else Modifier.fillMaxWidth(),
                            testTag = "passenger_${index}_phone",
                        )
                    }
                }
            }

            val hasDocumentSection = isFieldVisible(CanonicalPassengerField.BIRTH_DATE) ||
                isFieldVisible(CanonicalPassengerField.BIRTH_PLACE) ||
                isFieldVisible(CanonicalPassengerField.PASSPORT_NUMBER) ||
                isFieldVisible(CanonicalPassengerField.PASSPORT_ISSUE_DATE) ||
                isFieldVisible(CanonicalPassengerField.PASSPORT_ISSUE_PLACE)

            if (hasDocumentSection) {
                HorizontalDivider(color = MaterialTheme.colorScheme.outlineVariant)

                // Group 2: Travel Document & Birth Details
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp),
                ) {
                    Icon(Icons.Filled.Badge, contentDescription = null, modifier = Modifier.size(16.dp), tint = MaterialTheme.colorScheme.primary)
                    Text(
                        text = if (isArabic) "بيانات الميلاد ووثيقة السفر" else "Birth & Passport Details",
                        style = MaterialTheme.typography.labelLarge,
                        color = MaterialTheme.colorScheme.primary,
                    )
                }
            }

            if (isFieldVisible(CanonicalPassengerField.BIRTH_DATE)) {
                LtrOutlinedTextField(
                    value = form.birthDate,
                    onValueChange = { v -> onUpdate { it.copy(birthDate = Validators.normalizeAsciiDigits(v).replace('/', '-')) } },
                    label = canonicalLabel(CanonicalPassengerField.BIRTH_DATE, "تاريخ الميلاد (YYYY-MM-DD)", "Birth Date (YYYY-MM-DD)"),
                    placeholder = "1995-04-12",
                    keyboardType = KeyboardType.Number,
                    isError = errors.birthDate != null,
                    supportingText = errors.birthDate,
                    trailingIcon = {
                        IconButton(onClick = onPickBirthDate) {
                            Icon(
                                Icons.Filled.CalendarMonth,
                                contentDescription = if (isArabic) "اختر التاريخ" else "Pick date",
                            )
                        }
                    },
                    testTag = "passenger_${index}_birth_date",
                )
            }

            if (isFieldVisible(CanonicalPassengerField.BIRTH_PLACE)) {
                OutlinedTextField(
                    value = form.birthPlace,
                    onValueChange = { v -> onUpdate { it.copy(birthPlace = v) } },
                    label = { Text(canonicalLabel(CanonicalPassengerField.BIRTH_PLACE, "مكان الميلاد", "Birth Place")) },
                    isError = errors.birthPlace != null,
                    supportingText = errors.birthPlace?.let { e -> { Text(e) } },
                    singleLine = true,
                    shape = MaterialTheme.shapes.small,
                    modifier = Modifier
                        .fillMaxWidth()
                        .testTag("passenger_${index}_birth_place"),
                )
            }

            if (isFieldVisible(CanonicalPassengerField.PASSPORT_NUMBER)) {
                LtrOutlinedTextField(
                    value = form.passportNumber,
                    onValueChange = { v -> onUpdate { it.copy(passportNumber = v) } },
                    label = if (!form.maskedPassportHint.isNullOrBlank()) {
                        if (isArabic) "رقم الجواز (${form.maskedPassportHint})" else "Passport (${form.maskedPassportHint})"
                    } else {
                        canonicalLabel(CanonicalPassengerField.PASSPORT_NUMBER, "رقم الجواز", "Passport Number")
                    },
                    isError = errors.passportNumber != null,
                    supportingText = errors.passportNumber,
                    testTag = "passenger_${index}_passport",
                )
            }

            if (isFieldVisible(CanonicalPassengerField.PASSPORT_ISSUE_DATE)) {
                LtrOutlinedTextField(
                    value = form.passportIssueDate,
                    onValueChange = { v -> onUpdate { it.copy(passportIssueDate = Validators.normalizeAsciiDigits(v).replace('/', '-')) } },
                    label = canonicalLabel(CanonicalPassengerField.PASSPORT_ISSUE_DATE, "تاريخ إصدار الجواز (YYYY-MM-DD)", "Passport Issue Date (YYYY-MM-DD)"),
                    placeholder = "2023-01-10",
                    keyboardType = KeyboardType.Number,
                    isError = errors.passportIssueDate != null,
                    supportingText = errors.passportIssueDate,
                    trailingIcon = {
                        IconButton(onClick = onPickPassportIssueDate) {
                            Icon(
                                Icons.Filled.CalendarMonth,
                                contentDescription = if (isArabic) "اختر التاريخ" else "Pick date",
                            )
                        }
                    },
                    testTag = "passenger_${index}_passport_issue_date",
                )
            }

            if (isFieldVisible(CanonicalPassengerField.PASSPORT_ISSUE_PLACE)) {
                OutlinedTextField(
                    value = form.passportIssuePlace,
                    onValueChange = { v -> onUpdate { it.copy(passportIssuePlace = v) } },
                    label = { Text(canonicalLabel(CanonicalPassengerField.PASSPORT_ISSUE_PLACE, "مكان إصدار الجواز", "Passport Issue Place")) },
                    isError = errors.passportIssuePlace != null,
                    supportingText = errors.passportIssuePlace?.let { e -> { Text(e) } },
                    singleLine = true,
                    shape = MaterialTheme.shapes.small,
                    modifier = Modifier
                        .fillMaxWidth()
                        .testTag("passenger_${index}_passport_issue_place"),
                )
            }

            // Nationality & Visa selection
            if (isFieldVisible(CanonicalPassengerField.NATIONALITY) && countries.isNotEmpty()) {
                val natErr = errors.dynamicErrors["nationality"]
                Box {
                    OutlinedTextField(
                        value = form.nationalityName.ifBlank { form.nationalityCode },
                        onValueChange = {},
                        readOnly = true,
                        label = { Text(canonicalLabel(CanonicalPassengerField.NATIONALITY, "الجنسية", "Nationality", defaultRequired = false)) },
                        isError = natErr != null,
                        supportingText = natErr?.let { e -> { Text(e) } },
                        trailingIcon = { Icon(Icons.Filled.KeyboardArrowDown, contentDescription = null) },
                        modifier = Modifier
                            .fillMaxWidth()
                            .clickable { showNationalityMenu = true }
                            .testTag("passenger_${index}_nationality"),
                    )
                    DropdownMenu(
                        expanded = showNationalityMenu,
                        onDismissRequest = { showNationalityMenu = false },
                    ) {
                        countries.forEach { country ->
                            DropdownMenuItem(
                                text = { Text(country.name) },
                                onClick = {
                                    onUpdate { it.copy(nationalityCode = country.id, nationalityName = country.name) }
                                    showNationalityMenu = false
                                },
                            )
                        }
                    }
                }
            }

            if (isFieldVisible(CanonicalPassengerField.VISA_TYPE) && visaTypes.isNotEmpty()) {
                val activeVisa = visaTypes.firstOrNull { it.id == form.visaTypeId }
                val visaErr = errors.dynamicErrors["visa_type"]
                Box {
                    OutlinedTextField(
                        value = activeVisa?.localizedName(isArabic) ?: "",
                        onValueChange = {},
                        readOnly = true,
                        label = { Text(canonicalLabel(CanonicalPassengerField.VISA_TYPE, "نوع التأشيرة", "Visa Type", defaultRequired = false)) },
                        isError = visaErr != null,
                        supportingText = visaErr?.let { e -> { Text(e) } },
                        trailingIcon = { Icon(Icons.Filled.KeyboardArrowDown, contentDescription = null) },
                        modifier = Modifier
                            .fillMaxWidth()
                            .clickable { showVisaMenu = true }
                            .testTag("passenger_${index}_visa_type"),
                    )
                    DropdownMenu(
                        expanded = showVisaMenu,
                        onDismissRequest = { showVisaMenu = false },
                    ) {
                        visaTypes.forEach { visa ->
                            DropdownMenuItem(
                                text = { Text(visa.localizedName(isArabic)) },
                                onClick = {
                                    onUpdate { it.copy(visaTypeId = visa.id) }
                                    showVisaMenu = false
                                },
                            )
                        }
                    }
                }
                if (isFieldVisible(CanonicalPassengerField.VISA_NUMBER) &&
                    (activeVisa?.requiresVisaNumber == true ||
                        form.visaNumber.isNotBlank() ||
                        isFieldRequired(CanonicalPassengerField.VISA_NUMBER, defaultRequired = false))
                ) {
                    LtrOutlinedTextField(
                        value = form.visaNumber,
                        onValueChange = { v -> onUpdate { it.copy(visaNumber = v) } },
                        label = canonicalLabel(
                            CanonicalPassengerField.VISA_NUMBER,
                            "رقم التأشيرة",
                            "Visa Number",
                            defaultRequired = activeVisa?.requiresVisaNumber == true,
                        ),
                        isError = errors.dynamicErrors["visa_number"] != null,
                        supportingText = errors.dynamicErrors["visa_number"],
                        testTag = "passenger_${index}_visa_number",
                    )
                }
            }

            // Custom dynamic passenger fields only (canonical fields are already rendered once above)
            customDynamicFields.forEach { def ->
                val currentVal = form.dynamicFields[def.fieldKey].orEmpty()
                val dynErr = errors.dynamicErrors[def.fieldKey]
                if (def.fieldType == PassengerFieldType.SELECT && def.options.isNotEmpty()) {
                    Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
                        Text(
                            text = def.localizedName(isArabic) + if (def.isRequired) " *" else "",
                            style = MaterialTheme.typography.labelMedium,
                        )
                        FlowRow(
                            horizontalArrangement = Arrangement.spacedBy(6.dp),
                            verticalArrangement = Arrangement.spacedBy(6.dp),
                        ) {
                            def.options.forEach { opt ->
                                FilterChip(
                                    selected = currentVal == opt.value,
                                    onClick = {
                                        onUpdate { it.copy(dynamicFields = it.dynamicFields + (def.fieldKey to opt.value)) }
                                    },
                                    label = { Text(opt.localizedLabel(isArabic)) },
                                )
                            }
                        }
                        if (dynErr != null) {
                            Text(dynErr, style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.error)
                        }
                    }
                } else {
                    OutlinedTextField(
                        value = currentVal,
                        onValueChange = { v ->
                            onUpdate { it.copy(dynamicFields = it.dynamicFields + (def.fieldKey to v)) }
                        },
                        label = { Text(def.localizedName(isArabic) + if (def.isRequired) " *" else "") },
                        isError = dynErr != null,
                        supportingText = dynErr?.let { e -> { Text(e) } },
                        singleLine = true,
                        modifier = Modifier
                            .fillMaxWidth()
                            .testTag("passenger_${index}_dynamic_${def.fieldKey}"),
                    )
                }
            }

            // Passport document attachment (zero-permission photo/document picker)
            if (isFieldVisible(CanonicalPassengerField.PASSPORT_IMAGE)) {
                val docError = errors.dynamicErrors["passport_image"] ?: passportUploadError
                InlineErrorBanner(message = docError)
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    OutlinedButton(
                        onClick = {
                            passportImageLauncher.launch(
                                PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly),
                            )
                        },
                        enabled = !isUploadingPassport,
                        modifier = Modifier
                            .weight(1f)
                            .minimumInteractiveComponentSize()
                            .testTag("passenger_${index}_upload_passport_photo"),
                    ) {
                        Icon(Icons.Filled.CloudUpload, contentDescription = null, modifier = Modifier.size(18.dp))
                        Spacer(Modifier.width(4.dp))
                        Text(if (isArabic) "صورة الجواز" else "Passport Photo")
                    }
                    OutlinedButton(
                        onClick = { passportDocLauncher.launch(arrayOf("image/*", "application/pdf")) },
                        enabled = !isUploadingPassport,
                        modifier = Modifier
                            .weight(1f)
                            .minimumInteractiveComponentSize()
                            .testTag("passenger_${index}_upload_passport_pdf"),
                    ) {
                        Text(if (isArabic) "ملف PDF" else "PDF File")
                    }
                }
                if (!form.passportImagePath.isNullOrBlank()) {
                    Text(
                        text = if (isArabic) "✓ تم رفع وثيقة الجواز" else "✓ Passport document uploaded",
                        style = MaterialTheme.typography.labelMedium,
                        color = MaterialTheme.colorScheme.primary,
                    )
                }
            }

            // Consent save passenger
            if (isFieldVisible(CanonicalPassengerField.CONSENT_SAVE)) {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .minimumInteractiveComponentSize()
                        .clickable { onUpdate { it.copy(consentSave = !it.consentSave) } }
                        .testTag("passenger_${index}_consent_save"),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Checkbox(
                        checked = form.consentSave,
                        onCheckedChange = { checked -> onUpdate { it.copy(consentSave = checked) } },
                    )
                    Text(
                        text = canonicalLabel(
                            CanonicalPassengerField.CONSENT_SAVE,
                            "حفظ بيانات المسافر للحجوزات القادمة",
                            "Save passenger for future bookings",
                            defaultRequired = false,
                        ),
                        style = MaterialTheme.typography.bodyMedium,
                    )
                }
                errors.dynamicErrors["consent_save"]?.let { consentErr ->
                    Text(
                        text = consentErr,
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.error,
                    )
                }
            }
        }
    }
}
