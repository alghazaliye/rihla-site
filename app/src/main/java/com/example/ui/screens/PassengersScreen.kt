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
    onRetryPassengerFields: () -> Unit = {},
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
                        isLoadingFields = state.isLoadingPassengerFields,
                        fieldsLoaded = state.passengerFieldsLoaded,
                        fieldsError = state.passengerFieldsError,
                        isUploadingPassport = state.uploadingPassportForIndex == safeIndex,
                        passportUploadError = state.passportUploadError,
                        isArabic = isArabic,
                        onUpdate = { transform -> onUpdatePassenger(safeIndex, transform) },
                        onApplySavedPassenger = { saved -> onApplySavedPassenger(safeIndex, saved) },
                        onUploadPassportDocument = { bytes, name, mime ->
                            onUploadPassportDocument(safeIndex, bytes, name, mime)
                        },
                        onRetryFields = onRetryPassengerFields,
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
    isLoadingFields: Boolean,
    fieldsLoaded: Boolean,
    fieldsError: String?,
    isUploadingPassport: Boolean,
    passportUploadError: String?,
    isArabic: Boolean,
    onUpdate: ((PassengerForm) -> PassengerForm) -> Unit,
    onApplySavedPassenger: (SavedPassenger) -> Unit,
    onUploadPassportDocument: (ByteArray, String, String) -> Unit,
    onRetryFields: () -> Unit,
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

            // Saved Passengers quick prefill
            if (savedPassengers.isNotEmpty()) {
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
                        savedPassengers.forEach { saved ->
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

            HorizontalDivider(color = MaterialTheme.colorScheme.outlineVariant)

            val activeFields = remember(dynamicFieldDefs) {
                PassengerFieldSchema.activeAppFields(dynamicFieldDefs)
            }
            val hasPhoneCodeActive = activeFields.any {
                PassengerFieldSchema.resolveCanonical(it) == CanonicalPassengerField.PHONE_COUNTRY_CODE
            }
            val hasPhoneActive = activeFields.any {
                PassengerFieldSchema.resolveCanonical(it) == CanonicalPassengerField.PHONE
            }
            val hasVisaNumberActive = activeFields.any {
                PassengerFieldSchema.resolveCanonical(it) == CanonicalPassengerField.VISA_NUMBER
            }
            val visaNumberDisabled = remember(dynamicFieldDefs) {
                PassengerFieldSchema.isExplicitlyDisabled(
                    dynamicFieldDefs,
                    CanonicalPassengerField.VISA_NUMBER,
                )
            }

            when {
                isLoadingFields && activeFields.isEmpty() -> {
                    Column(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(vertical = 12.dp),
                        verticalArrangement = Arrangement.spacedBy(8.dp),
                    ) {
                        LinearProgressIndicator(modifier = Modifier.fillMaxWidth())
                        Text(
                            text = if (isArabic) "جاري تحميل حقول المسافر من الخادم..." else "Loading passenger fields...",
                            style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                        )
                    }
                }
                !fieldsLoaded && fieldsError != null -> {
                    InlineErrorBanner(message = fieldsError)
                    OutlinedButton(
                        onClick = onRetryFields,
                        modifier = Modifier
                            .fillMaxWidth()
                            .minimumInteractiveComponentSize()
                            .testTag("passengers_retry_fields_button"),
                    ) {
                        Text(if (isArabic) "إعادة المحاولة" else "Retry")
                    }
                }
                activeFields.isEmpty() -> {
                    Surface(
                        shape = MaterialTheme.shapes.small,
                        color = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.5f),
                    ) {
                        Text(
                            text = if (isArabic) {
                                "لا توجد حقول مطلوبة مفعلة من الخادم حاليًا."
                            } else {
                                "No passenger fields are currently enabled on the server."
                            },
                            style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(12.dp),
                        )
                    }
                }
                else -> {
                    var phoneRowRendered = false
                    activeFields.forEach { def ->
                        val canonical = PassengerFieldSchema.resolveCanonical(def)
                        val labelText = def.localizedName(isArabic)
                        val suffix = if (def.isRequired) " *" else ""
                        when (canonical) {
                            CanonicalPassengerField.FULL_NAME_AR -> {
                                OutlinedTextField(
                                    value = form.fullNameAr,
                                    onValueChange = { v -> onUpdate { it.copy(fullNameAr = v) } },
                                    label = {
                                        Text(labelText.ifBlank { if (isArabic) "الاسم الكامل بالعربية" else "Full Name (Arabic)" } + suffix)
                                    },
                                    isError = errors.fullNameAr != null,
                                    supportingText = errors.fullNameAr?.let { e -> { Text(e) } },
                                    singleLine = true,
                                    shape = MaterialTheme.shapes.small,
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .testTag("passenger_${index}_fullname"),
                                )
                            }
                            CanonicalPassengerField.GENDER -> {
                                Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
                                    Text(
                                        text = labelText.ifBlank { if (isArabic) "الجنس" else "Gender" } + suffix,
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
                            CanonicalPassengerField.PHONE_COUNTRY_CODE,
                            CanonicalPassengerField.PHONE,
                            -> {
                                if (hasPhoneCodeActive && hasPhoneActive) {
                                    if (!phoneRowRendered) {
                                        phoneRowRendered = true
                                        val codeDef = activeFields.first {
                                            PassengerFieldSchema.resolveCanonical(it) == CanonicalPassengerField.PHONE_COUNTRY_CODE
                                        }
                                        val phoneDef = activeFields.first {
                                            PassengerFieldSchema.resolveCanonical(it) == CanonicalPassengerField.PHONE
                                        }
                                        Row(
                                            modifier = Modifier.fillMaxWidth(),
                                            horizontalArrangement = Arrangement.spacedBy(8.dp),
                                        ) {
                                            LtrOutlinedTextField(
                                                value = form.phoneCountryCode,
                                                onValueChange = { v -> onUpdate { it.copy(phoneCountryCode = v) } },
                                                label = codeDef.localizedName(isArabic).ifBlank {
                                                    if (isArabic) "رمز الدولة" else "Code"
                                                } + if (codeDef.isRequired) " *" else "",
                                                isError = errors.phoneCountryCode != null,
                                                supportingText = errors.phoneCountryCode,
                                                keyboardType = KeyboardType.Phone,
                                                modifier = Modifier.weight(0.34f),
                                                testTag = "passenger_${index}_phone_code",
                                            )
                                            LtrOutlinedTextField(
                                                value = form.phone,
                                                onValueChange = { v -> onUpdate { it.copy(phone = v) } },
                                                label = phoneDef.localizedName(isArabic).ifBlank {
                                                    if (isArabic) "رقم الهاتف" else "Phone"
                                                } + if (phoneDef.isRequired) " *" else "",
                                                isError = errors.phone != null,
                                                supportingText = errors.phone,
                                                keyboardType = KeyboardType.Phone,
                                                modifier = Modifier.weight(0.66f),
                                                testTag = "passenger_${index}_phone",
                                            )
                                        }
                                    }
                                } else if (canonical == CanonicalPassengerField.PHONE_COUNTRY_CODE) {
                                    LtrOutlinedTextField(
                                        value = form.phoneCountryCode,
                                        onValueChange = { v -> onUpdate { it.copy(phoneCountryCode = v) } },
                                        label = labelText.ifBlank { if (isArabic) "رمز الدولة" else "Code" } + suffix,
                                        isError = errors.phoneCountryCode != null,
                                        supportingText = errors.phoneCountryCode,
                                        keyboardType = KeyboardType.Phone,
                                        testTag = "passenger_${index}_phone_code",
                                    )
                                } else {
                                    LtrOutlinedTextField(
                                        value = form.phone,
                                        onValueChange = { v -> onUpdate { it.copy(phone = v) } },
                                        label = labelText.ifBlank { if (isArabic) "رقم الهاتف" else "Phone" } + suffix,
                                        isError = errors.phone != null,
                                        supportingText = errors.phone,
                                        keyboardType = KeyboardType.Phone,
                                        testTag = "passenger_${index}_phone",
                                    )
                                }
                            }
                            CanonicalPassengerField.BIRTH_DATE -> {
                                LtrOutlinedTextField(
                                    value = form.birthDate,
                                    onValueChange = { v -> onUpdate { it.copy(birthDate = Validators.normalizeAsciiDigits(v).replace('/', '-')) } },
                                    label = labelText.ifBlank { if (isArabic) "تاريخ الميلاد (YYYY-MM-DD)" else "Birth Date (YYYY-MM-DD)" } + suffix,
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
                            CanonicalPassengerField.BIRTH_PLACE -> {
                                OutlinedTextField(
                                    value = form.birthPlace,
                                    onValueChange = { v -> onUpdate { it.copy(birthPlace = v) } },
                                    label = { Text(labelText.ifBlank { if (isArabic) "مكان الميلاد" else "Birth Place" } + suffix) },
                                    isError = errors.birthPlace != null,
                                    supportingText = errors.birthPlace?.let { e -> { Text(e) } },
                                    singleLine = true,
                                    shape = MaterialTheme.shapes.small,
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .testTag("passenger_${index}_birth_place"),
                                )
                            }
                            CanonicalPassengerField.PASSPORT_NUMBER -> {
                                val baseLabel = labelText.ifBlank { if (isArabic) "رقم الجواز" else "Passport Number" }
                                LtrOutlinedTextField(
                                    value = form.passportNumber,
                                    onValueChange = { v -> onUpdate { it.copy(passportNumber = v) } },
                                    label = if (!form.maskedPassportHint.isNullOrBlank()) {
                                        "$baseLabel (${form.maskedPassportHint})"
                                    } else {
                                        baseLabel + suffix
                                    },
                                    isError = errors.passportNumber != null,
                                    supportingText = errors.passportNumber,
                                    testTag = "passenger_${index}_passport",
                                )
                            }
                            CanonicalPassengerField.PASSPORT_ISSUE_DATE -> {
                                LtrOutlinedTextField(
                                    value = form.passportIssueDate,
                                    onValueChange = { v -> onUpdate { it.copy(passportIssueDate = Validators.normalizeAsciiDigits(v).replace('/', '-')) } },
                                    label = labelText.ifBlank {
                                        if (isArabic) "تاريخ إصدار الجواز (YYYY-MM-DD)" else "Passport Issue Date (YYYY-MM-DD)"
                                    } + suffix,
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
                            CanonicalPassengerField.PASSPORT_ISSUE_PLACE -> {
                                OutlinedTextField(
                                    value = form.passportIssuePlace,
                                    onValueChange = { v -> onUpdate { it.copy(passportIssuePlace = v) } },
                                    label = { Text(labelText.ifBlank { if (isArabic) "مكان إصدار الجواز" else "Passport Issue Place" } + suffix) },
                                    isError = errors.passportIssuePlace != null,
                                    supportingText = errors.passportIssuePlace?.let { e -> { Text(e) } },
                                    singleLine = true,
                                    shape = MaterialTheme.shapes.small,
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .testTag("passenger_${index}_passport_issue_place"),
                                )
                            }
                            CanonicalPassengerField.NATIONALITY -> {
                                val natErr = errors.dynamicErrors["nationality"]
                                if (countries.isNotEmpty()) {
                                    Box(modifier = Modifier.fillMaxWidth()) {
                                        OutlinedTextField(
                                            value = form.nationalityName.ifBlank { form.nationalityCode },
                                            onValueChange = {},
                                            readOnly = true,
                                            isError = natErr != null,
                                            supportingText = natErr?.let { e -> { Text(e) } },
                                            label = { Text(labelText.ifBlank { if (isArabic) "الجنسية" else "Nationality" } + suffix) },
                                            trailingIcon = { Icon(Icons.Filled.KeyboardArrowDown, contentDescription = null) },
                                            modifier = Modifier
                                                .fillMaxWidth()
                                                .testTag("passenger_${index}_nationality"),
                                        )
                                        Box(
                                            modifier = Modifier
                                                .matchParentSize()
                                                .clickable { showNationalityMenu = true },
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
                                } else {
                                    OutlinedTextField(
                                        value = form.nationalityName.ifBlank { form.nationalityCode },
                                        onValueChange = { v -> onUpdate { it.copy(nationalityCode = v, nationalityName = v) } },
                                        isError = natErr != null,
                                        supportingText = natErr?.let { e -> { Text(e) } },
                                        label = { Text(labelText.ifBlank { if (isArabic) "الجنسية" else "Nationality" } + suffix) },
                                        singleLine = true,
                                        modifier = Modifier
                                            .fillMaxWidth()
                                            .testTag("passenger_${index}_nationality"),
                                    )
                                }
                            }
                            CanonicalPassengerField.VISA_TYPE -> {
                                val visaErr = errors.dynamicErrors["visa_type"]
                                val activeVisa = visaTypes.firstOrNull { it.id == form.visaTypeId }
                                if (visaTypes.isNotEmpty()) {
                                    Box(modifier = Modifier.fillMaxWidth()) {
                                        OutlinedTextField(
                                            value = activeVisa?.localizedName(isArabic) ?: "",
                                            onValueChange = {},
                                            readOnly = true,
                                            isError = visaErr != null,
                                            supportingText = visaErr?.let { e -> { Text(e) } },
                                            label = { Text(labelText.ifBlank { if (isArabic) "نوع التأشيرة" else "Visa Type" } + suffix) },
                                            trailingIcon = { Icon(Icons.Filled.KeyboardArrowDown, contentDescription = null) },
                                            modifier = Modifier
                                                .fillMaxWidth()
                                                .testTag("passenger_${index}_visa_type"),
                                        )
                                        Box(
                                            modifier = Modifier
                                                .matchParentSize()
                                                .clickable { showVisaMenu = true },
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
                                }
                                if (!hasVisaNumberActive && !visaNumberDisabled && activeVisa?.requiresVisaNumber == true) {
                                    LtrOutlinedTextField(
                                        value = form.visaNumber,
                                        onValueChange = { v -> onUpdate { it.copy(visaNumber = v) } },
                                        label = (if (isArabic) "رقم التأشيرة" else "Visa Number") + " *",
                                        isError = errors.dynamicErrors["visa_number"] != null,
                                        supportingText = errors.dynamicErrors["visa_number"],
                                        testTag = "passenger_${index}_visa_number",
                                    )
                                }
                            }
                            CanonicalPassengerField.VISA_NUMBER -> {
                                val activeVisa = visaTypes.firstOrNull { it.id == form.visaTypeId }
                                val visaReq = def.isRequired || activeVisa?.requiresVisaNumber == true
                                LtrOutlinedTextField(
                                    value = form.visaNumber,
                                    onValueChange = { v -> onUpdate { it.copy(visaNumber = v) } },
                                    label = labelText.ifBlank { if (isArabic) "رقم التأشيرة" else "Visa Number" } +
                                        if (visaReq) " *" else "",
                                    isError = errors.dynamicErrors["visa_number"] != null,
                                    supportingText = errors.dynamicErrors["visa_number"],
                                    testTag = "passenger_${index}_visa_number",
                                )
                            }
                            CanonicalPassengerField.PASSPORT_IMAGE -> {
                                Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                                    Text(
                                        text = labelText.ifBlank { if (isArabic) "وثيقة الجواز" else "Passport Document" } + suffix,
                                        style = MaterialTheme.typography.labelMedium,
                                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                                    )
                                    InlineErrorBanner(message = passportUploadError ?: errors.dynamicErrors["passport_image"])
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
                            }
                            CanonicalPassengerField.CONSENT_SAVE -> {
                                Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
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
                                            text = labelText.ifBlank {
                                                if (isArabic) "حفظ بيانات المسافر للحجوزات القادمة" else "Save passenger for future bookings"
                                            } + suffix,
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
                            CanonicalPassengerField.CUSTOM -> {
                                val currentVal = form.dynamicFields[def.fieldKey].orEmpty()
                                val dynErr = errors.dynamicErrors[def.fieldKey]
                                if (def.fieldType == PassengerFieldType.SELECT && def.options.isNotEmpty()) {
                                    Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
                                        Text(
                                            text = labelText + suffix,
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
                                        label = { Text(labelText + suffix) },
                                        isError = dynErr != null,
                                        supportingText = dynErr?.let { e -> { Text(e) } },
                                        singleLine = true,
                                        modifier = Modifier
                                            .fillMaxWidth()
                                            .testTag("passenger_${index}_dynamic_${def.fieldKey}"),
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
