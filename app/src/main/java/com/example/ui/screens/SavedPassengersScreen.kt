package com.example.ui.screens

import android.provider.OpenableColumns
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.BorderStroke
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
import androidx.compose.foundation.layout.imePadding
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
import androidx.compose.material.icons.filled.Add
import androidx.compose.material.icons.filled.Badge
import androidx.compose.material.icons.filled.CalendarMonth
import androidx.compose.material.icons.filled.CloudUpload
import androidx.compose.material.icons.filled.DeleteOutline
import androidx.compose.material.icons.filled.Edit
import androidx.compose.material.icons.filled.KeyboardArrowDown
import androidx.compose.material.icons.filled.VerifiedUser
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.FilterChip
import androidx.compose.material3.FloatingActionButton
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.LinearProgressIndicator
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
import com.example.domain.model.PassengerFieldSchema
import com.example.domain.model.PassengerFieldType
import com.example.domain.model.PassengerGender
import com.example.domain.model.SavedPassenger
import com.example.domain.model.VisaTypeOption
import com.example.ui.components.EmptyStateCard
import com.example.ui.components.InlineErrorBanner
import com.example.ui.components.LoadingSkeletonList
import com.example.ui.components.LtrOutlinedTextField
import com.example.ui.components.NetworkErrorState
import com.example.ui.components.RihlaDatePickerDialog
import com.example.ui.components.RihlaDatePickerMode
import com.example.ui.components.RihlaPrimaryButton
import com.example.ui.components.RihlaTopAppBar
import com.example.ui.theme.LocalRihlaSemanticColors
import com.example.ui.viewmodel.SavedPassengerEditorState
import com.example.ui.viewmodel.SavedPassengersUiState

@Composable
fun SavedPassengersScreen(
    state: SavedPassengersUiState,
    isArabic: Boolean,
    onLoadAll: () -> Unit,
    onOpenAdd: () -> Unit,
    onOpenEdit: (SavedPassenger) -> Unit,
    onCloseEditor: () -> Unit,
    onUpdateEditor: ((SavedPassengerEditorState) -> SavedPassengerEditorState) -> Unit,
    onSaveEditor: () -> Unit,
    onDeletePassenger: (String) -> Unit,
    onUploadPassportDocument: (ByteArray, String, String) -> Unit,
    onBack: () -> Unit,
) {
    val semantic = LocalRihlaSemanticColors.current
    var pendingDelete by remember { mutableStateOf<SavedPassenger?>(null) }

    LaunchedEffect(Unit) {
        onLoadAll()
    }

    Scaffold(
        topBar = {
            RihlaTopAppBar(
                title = stringResource(R.string.saved_passengers_title),
                onBack = onBack,
            )
        },
        floatingActionButton = {
            FloatingActionButton(
                onClick = onOpenAdd,
                modifier = Modifier
                    .minimumInteractiveComponentSize()
                    .testTag("add_saved_passenger_fab"),
            ) {
                Icon(
                    imageVector = Icons.Filled.Add,
                    contentDescription = if (isArabic) "إضافة مسافر" else "Add Passenger",
                )
            }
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
                state.actionMessage?.let { msg ->
                    Surface(
                        shape = MaterialTheme.shapes.small,
                        color = semantic.successContainer,
                    ) {
                        Text(
                            text = msg,
                            color = semantic.success,
                            style = MaterialTheme.typography.bodySmall,
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(10.dp),
                        )
                    }
                }

                when {
                    state.isLoading -> LoadingSkeletonList(count = 3)
                    state.error != null -> NetworkErrorState(message = state.error, onRetry = onLoadAll)
                    state.passengers.isEmpty() -> EmptyStateCard(
                        title = if (isArabic) "لا يوجد مسافرون محفوظون" else "No saved passengers yet",
                        subtitle = if (isArabic) {
                            "أضف المسافرين الدائمين لتعبئة بياناتهم فورًا عند حجز الرحلات."
                        } else {
                            "Add frequent travelers to autofill passenger forms on your next booking."
                        },
                        actionLabel = if (isArabic) "إضافة مسافر" else "Add Passenger",
                        onAction = onOpenAdd,
                    )
                    else -> {
                        LazyColumn(
                            verticalArrangement = Arrangement.spacedBy(12.dp),
                            contentPadding = PaddingValues(bottom = 84.dp),
                        ) {
                            items(state.passengers, key = { it.id }) { passenger ->
                                SavedPassengerCard(
                                    passenger = passenger,
                                    isArabic = isArabic,
                                    isDeleting = state.deletingId == passenger.id,
                                    onEdit = { onOpenEdit(passenger) },
                                    onDelete = { pendingDelete = passenger },
                                )
                            }
                        }
                    }
                }
            }
        }
    }

    if (state.editor.isOpen) {
        SavedPassengerEditorDialog(
            editor = state.editor,
            isSaving = state.isSaving,
            isLoadingFields = state.isLoadingFields,
            countries = state.countries,
            visaTypes = state.visaTypes,
            dynamicFieldDefs = state.dynamicFieldDefs,
            isArabic = isArabic,
            onDismiss = onCloseEditor,
            onUpdateEditor = onUpdateEditor,
            onSave = onSaveEditor,
            onUploadPassportDocument = onUploadPassportDocument,
        )
    }

    pendingDelete?.let { target ->
        AlertDialog(
            onDismissRequest = { pendingDelete = null },
            title = { Text(if (isArabic) "حذف المسافر المحفوظ" else "Remove Saved Passenger") },
            text = {
                Text(
                    if (isArabic) {
                        "هل تريد حذف بيانات المسافر (${target.fullNameAr}) من قائمتك؟"
                    } else {
                        "Remove (${target.fullNameAr}) from your saved passengers?"
                    },
                )
            },
            confirmButton = {
                TextButton(
                    onClick = {
                        pendingDelete = null
                        onDeletePassenger(target.id)
                    },
                    modifier = Modifier.testTag("confirm_delete_saved_passenger"),
                ) {
                    Text(if (isArabic) "حذف" else "Delete", color = MaterialTheme.colorScheme.error)
                }
            },
            dismissButton = {
                TextButton(onClick = { pendingDelete = null }) {
                    Text(stringResource(R.string.cancel))
                }
            },
        )
    }
}

@Composable
private fun SavedPassengerCard(
    passenger: SavedPassenger,
    isArabic: Boolean,
    isDeleting: Boolean,
    onEdit: () -> Unit,
    onDelete: () -> Unit,
) {
    val semantic = LocalRihlaSemanticColors.current
    Card(
        modifier = Modifier
            .fillMaxWidth()
            .testTag("saved_passenger_card_${passenger.id}"),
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
                Column(modifier = Modifier.weight(1f)) {
                    Text(
                        text = passenger.fullNameAr,
                        style = MaterialTheme.typography.titleMedium,
                        fontWeight = FontWeight.Bold,
                    )
                    val nationalityLabel = passenger.nationalityName.ifBlank { passenger.nationalityCode }
                    if (nationalityLabel.isNotBlank()) {
                        Text(
                            text = nationalityLabel,
                            style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                        )
                    }
                }
                Row {
                    IconButton(
                        onClick = onEdit,
                        modifier = Modifier
                            .minimumInteractiveComponentSize()
                            .testTag("edit_saved_passenger_${passenger.id}"),
                    ) {
                        Icon(
                            imageVector = Icons.Filled.Edit,
                            contentDescription = if (isArabic) "تعديل" else "Edit",
                        )
                    }
                    IconButton(
                        onClick = onDelete,
                        enabled = !isDeleting,
                        modifier = Modifier
                            .minimumInteractiveComponentSize()
                            .testTag("delete_saved_passenger_${passenger.id}"),
                    ) {
                        Icon(
                            imageVector = Icons.Filled.DeleteOutline,
                            contentDescription = if (isArabic) "حذف" else "Delete",
                            tint = MaterialTheme.colorScheme.error,
                        )
                    }
                }
            }

            if (passenger.passportNumberMasked.isNotBlank()) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp),
                ) {
                    Icon(Icons.Filled.Badge, contentDescription = null, modifier = Modifier.size(16.dp), tint = MaterialTheme.colorScheme.primary)
                    Text(
                        text = if (isArabic) "الجواز: ${passenger.passportNumberMasked}" else "Passport: ${passenger.passportNumberMasked}",
                        style = MaterialTheme.typography.bodyMedium,
                        fontWeight = FontWeight.SemiBold,
                    )
                }
            }

            Row(
                horizontalArrangement = Arrangement.spacedBy(8.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                if (passenger.visaTypeName.isNotBlank()) {
                    Surface(
                        shape = RoundedCornerShape(50),
                        color = MaterialTheme.colorScheme.secondaryContainer,
                    ) {
                        Text(
                            text = passenger.visaTypeName,
                            style = MaterialTheme.typography.labelSmall,
                            color = MaterialTheme.colorScheme.onSecondaryContainer,
                            modifier = Modifier.padding(horizontal = 10.dp, vertical = 4.dp),
                        )
                    }
                }
                if (passenger.hasPassportImage) {
                    Surface(
                        shape = RoundedCornerShape(50),
                        color = semantic.successContainer,
                    ) {
                        Row(
                            modifier = Modifier.padding(horizontal = 10.dp, vertical = 4.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(4.dp),
                        ) {
                            Icon(Icons.Filled.VerifiedUser, contentDescription = null, tint = semantic.success, modifier = Modifier.size(14.dp))
                            Text(
                                text = if (isArabic) "تم إرفاق الجواز" else "Passport Attached",
                                style = MaterialTheme.typography.labelSmall,
                                color = semantic.success,
                                fontWeight = FontWeight.Bold,
                            )
                        }
                    }
                }
            }
        }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun SavedPassengerEditorDialog(
    editor: SavedPassengerEditorState,
    isSaving: Boolean,
    isLoadingFields: Boolean,
    countries: List<CountryOption>,
    visaTypes: List<VisaTypeOption>,
    dynamicFieldDefs: List<PassengerFieldDef>,
    isArabic: Boolean,
    onDismiss: () -> Unit,
    onUpdateEditor: ((SavedPassengerEditorState) -> SavedPassengerEditorState) -> Unit,
    onSave: () -> Unit,
    onUploadPassportDocument: (ByteArray, String, String) -> Unit,
) {
    val context = LocalContext.current
    var datePickerMode by remember { mutableStateOf<RihlaDatePickerMode?>(null) }
    var showCountryMenu by remember { mutableStateOf(false) }
    var showVisaMenu by remember { mutableStateOf(false) }

    val handlePickedUri: (android.net.Uri) -> Unit = { uri ->
        val mime = context.contentResolver.getType(uri) ?: "image/jpeg"
        var name = "passport.jpg"
        context.contentResolver.query(uri, null, null, null, null)?.use { cursor ->
            val idx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
            if (cursor.moveToFirst() && idx >= 0) {
                name = cursor.getString(idx) ?: name
            }
        }
        val bytes = context.contentResolver.openInputStream(uri)?.use { it.readBytes() }
        if (bytes != null) {
            onUploadPassportDocument(bytes, name, mime)
        }
    }

    val imageLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.PickVisualMedia(),
    ) { uri -> if (uri != null) handlePickedUri(uri) }

    val pdfLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.OpenDocument(),
    ) { uri -> if (uri != null) handlePickedUri(uri) }

    AlertDialog(
        onDismissRequest = onDismiss,
        title = {
            Text(
                if (editor.editingId == null) {
                    if (isArabic) "إضافة مسافر جديد" else "Add Passenger"
                } else {
                    if (isArabic) "تعديل بيانات المسافر" else "Edit Passenger"
                },
            )
        },
        text = {
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .imePadding()
                    .verticalScroll(rememberScrollState()),
                verticalArrangement = Arrangement.spacedBy(10.dp),
            ) {
                InlineErrorBanner(message = editor.uploadError)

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
                                text = if (isArabic) "جاري تحميل حقول المسافر..." else "Loading fields...",
                                style = MaterialTheme.typography.bodySmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant,
                            )
                        }
                    }
                    activeFields.isEmpty() -> {
                        Text(
                            text = if (isArabic) {
                                "لا توجد حقول مفعلة من الخادم حاليًا."
                            } else {
                                "No fields are currently enabled on the server."
                            },
                            style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                        )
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
                                        value = editor.fullNameAr,
                                        onValueChange = { v -> onUpdateEditor { it.copy(fullNameAr = v) } },
                                        label = { Text(labelText.ifBlank { if (isArabic) "الاسم الكامل" else "Full Name" } + suffix) },
                                        isError = editor.fieldErrors["full_name_ar"] != null,
                                        supportingText = editor.fieldErrors["full_name_ar"]?.let { e -> { Text(e) } },
                                        singleLine = true,
                                        modifier = Modifier.fillMaxWidth().testTag("saved_editor_fullname"),
                                    )
                                }
                                CanonicalPassengerField.GENDER -> {
                                    Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
                                        Text(
                                            text = labelText.ifBlank { if (isArabic) "الجنس" else "Gender" } + suffix,
                                            style = MaterialTheme.typography.labelMedium,
                                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                                        )
                                        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                            FilterChip(
                                                selected = editor.gender == PassengerGender.MALE,
                                                onClick = { onUpdateEditor { it.copy(gender = PassengerGender.MALE) } },
                                                label = { Text(if (isArabic) "ذكر" else "Male") },
                                            )
                                            FilterChip(
                                                selected = editor.gender == PassengerGender.FEMALE,
                                                onClick = { onUpdateEditor { it.copy(gender = PassengerGender.FEMALE) } },
                                                label = { Text(if (isArabic) "أنثى" else "Female") },
                                            )
                                        }
                                        editor.fieldErrors["gender"]?.let { err ->
                                            Text(err, style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.error)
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
                                                    value = editor.phoneCountryCode,
                                                    onValueChange = { v -> onUpdateEditor { it.copy(phoneCountryCode = v) } },
                                                    label = codeDef.localizedName(isArabic).ifBlank {
                                                        if (isArabic) "الرمز" else "Code"
                                                    } + if (codeDef.isRequired) " *" else "",
                                                    isError = editor.fieldErrors["phone_country_code"] != null,
                                                    supportingText = editor.fieldErrors["phone_country_code"],
                                                    keyboardType = KeyboardType.Phone,
                                                    modifier = Modifier.weight(0.34f),
                                                    testTag = "saved_editor_phone_code",
                                                )
                                                LtrOutlinedTextField(
                                                    value = editor.phone,
                                                    onValueChange = { v -> onUpdateEditor { it.copy(phone = v) } },
                                                    label = phoneDef.localizedName(isArabic).ifBlank {
                                                        if (isArabic) "رقم الهاتف" else "Phone"
                                                    } + if (phoneDef.isRequired) " *" else "",
                                                    isError = editor.fieldErrors["phone"] != null,
                                                    supportingText = editor.fieldErrors["phone"],
                                                    keyboardType = KeyboardType.Phone,
                                                    modifier = Modifier.weight(0.66f),
                                                    testTag = "saved_editor_phone",
                                                )
                                            }
                                        }
                                    } else if (canonical == CanonicalPassengerField.PHONE_COUNTRY_CODE) {
                                        LtrOutlinedTextField(
                                            value = editor.phoneCountryCode,
                                            onValueChange = { v -> onUpdateEditor { it.copy(phoneCountryCode = v) } },
                                            label = labelText.ifBlank { if (isArabic) "الرمز" else "Code" } + suffix,
                                            isError = editor.fieldErrors["phone_country_code"] != null,
                                            supportingText = editor.fieldErrors["phone_country_code"],
                                            keyboardType = KeyboardType.Phone,
                                            testTag = "saved_editor_phone_code",
                                        )
                                    } else {
                                        LtrOutlinedTextField(
                                            value = editor.phone,
                                            onValueChange = { v -> onUpdateEditor { it.copy(phone = v) } },
                                            label = labelText.ifBlank { if (isArabic) "رقم الهاتف" else "Phone" } + suffix,
                                            isError = editor.fieldErrors["phone"] != null,
                                            supportingText = editor.fieldErrors["phone"],
                                            keyboardType = KeyboardType.Phone,
                                            testTag = "saved_editor_phone",
                                        )
                                    }
                                }
                                CanonicalPassengerField.PASSPORT_NUMBER -> {
                                    val baseLabel = labelText.ifBlank { if (isArabic) "رقم الجواز" else "Passport Number" }
                                    LtrOutlinedTextField(
                                        value = editor.passportNumber,
                                        onValueChange = { v -> onUpdateEditor { it.copy(passportNumber = v) } },
                                        label = if (editor.maskedPassportHint.isNotBlank()) {
                                            "$baseLabel (${editor.maskedPassportHint})"
                                        } else {
                                            baseLabel + suffix
                                        },
                                        isError = editor.fieldErrors["passport_number"] != null,
                                        supportingText = editor.fieldErrors["passport_number"],
                                        testTag = "saved_editor_passport",
                                    )
                                }
                                CanonicalPassengerField.BIRTH_DATE -> {
                                    LtrOutlinedTextField(
                                        value = editor.birthDate,
                                        onValueChange = { v ->
                                            onUpdateEditor { it.copy(birthDate = Validators.normalizeAsciiDigits(v).replace('/', '-')) }
                                        },
                                        label = labelText.ifBlank { if (isArabic) "تاريخ الميلاد" else "Birth Date" } + suffix,
                                        isError = editor.fieldErrors["birth_date"] != null,
                                        supportingText = editor.fieldErrors["birth_date"],
                                        trailingIcon = {
                                            IconButton(onClick = { datePickerMode = RihlaDatePickerMode.BIRTH_DATE }) {
                                                Icon(Icons.Filled.CalendarMonth, contentDescription = if (isArabic) "اختر التاريخ" else "Pick date")
                                            }
                                        },
                                        testTag = "saved_editor_birth_date",
                                    )
                                }
                                CanonicalPassengerField.BIRTH_PLACE -> {
                                    OutlinedTextField(
                                        value = editor.birthPlace,
                                        onValueChange = { v -> onUpdateEditor { it.copy(birthPlace = v) } },
                                        label = { Text(labelText.ifBlank { if (isArabic) "مكان الميلاد" else "Birth Place" } + suffix) },
                                        isError = editor.fieldErrors["birth_place"] != null,
                                        supportingText = editor.fieldErrors["birth_place"]?.let { e -> { Text(e) } },
                                        singleLine = true,
                                        modifier = Modifier.fillMaxWidth().testTag("saved_editor_birth_place"),
                                    )
                                }
                                CanonicalPassengerField.PASSPORT_ISSUE_DATE -> {
                                    LtrOutlinedTextField(
                                        value = editor.passportIssueDate,
                                        onValueChange = { v ->
                                            onUpdateEditor { it.copy(passportIssueDate = Validators.normalizeAsciiDigits(v).replace('/', '-')) }
                                        },
                                        label = labelText.ifBlank { if (isArabic) "تاريخ إصدار الجواز" else "Passport Issue Date" } + suffix,
                                        isError = editor.fieldErrors["passport_issue_date"] != null,
                                        supportingText = editor.fieldErrors["passport_issue_date"],
                                        trailingIcon = {
                                            IconButton(onClick = { datePickerMode = RihlaDatePickerMode.PASSPORT_ISSUE_DATE }) {
                                                Icon(Icons.Filled.CalendarMonth, contentDescription = if (isArabic) "اختر التاريخ" else "Pick date")
                                            }
                                        },
                                        testTag = "saved_editor_issue_date",
                                    )
                                }
                                CanonicalPassengerField.PASSPORT_ISSUE_PLACE -> {
                                    OutlinedTextField(
                                        value = editor.passportIssuePlace,
                                        onValueChange = { v -> onUpdateEditor { it.copy(passportIssuePlace = v) } },
                                        label = { Text(labelText.ifBlank { if (isArabic) "مكان إصدار الجواز" else "Issue Place" } + suffix) },
                                        isError = editor.fieldErrors["passport_issue_place"] != null,
                                        supportingText = editor.fieldErrors["passport_issue_place"]?.let { e -> { Text(e) } },
                                        singleLine = true,
                                        modifier = Modifier.fillMaxWidth().testTag("saved_editor_issue_place"),
                                    )
                                }
                                CanonicalPassengerField.NATIONALITY -> {
                                    val natErr = editor.fieldErrors["nationality"]
                                    if (countries.isNotEmpty()) {
                                        Box(modifier = Modifier.fillMaxWidth()) {
                                            OutlinedTextField(
                                                value = editor.nationalityName.ifBlank { editor.nationalityCode },
                                                onValueChange = {},
                                                readOnly = true,
                                                isError = natErr != null,
                                                supportingText = natErr?.let { e -> { Text(e) } },
                                                label = { Text(labelText.ifBlank { if (isArabic) "الجنسية" else "Nationality" } + suffix) },
                                                trailingIcon = { Icon(Icons.Filled.KeyboardArrowDown, contentDescription = null) },
                                                modifier = Modifier
                                                    .fillMaxWidth()
                                                    .testTag("saved_editor_nationality"),
                                            )
                                            Box(
                                                modifier = Modifier
                                                    .matchParentSize()
                                                    .clickable { showCountryMenu = true },
                                            )
                                            DropdownMenu(
                                                expanded = showCountryMenu,
                                                onDismissRequest = { showCountryMenu = false },
                                            ) {
                                                countries.forEach { country ->
                                                    DropdownMenuItem(
                                                        text = { Text(country.name) },
                                                        onClick = {
                                                            onUpdateEditor {
                                                                it.copy(
                                                                    nationalityCode = country.id,
                                                                    nationalityName = country.name,
                                                                )
                                                            }
                                                            showCountryMenu = false
                                                        },
                                                    )
                                                }
                                            }
                                        }
                                    } else {
                                        OutlinedTextField(
                                            value = editor.nationalityName.ifBlank { editor.nationalityCode },
                                            onValueChange = { v -> onUpdateEditor { it.copy(nationalityCode = v, nationalityName = v) } },
                                            isError = natErr != null,
                                            supportingText = natErr?.let { e -> { Text(e) } },
                                            label = { Text(labelText.ifBlank { if (isArabic) "الجنسية" else "Nationality" } + suffix) },
                                            singleLine = true,
                                            modifier = Modifier.fillMaxWidth().testTag("saved_editor_nationality"),
                                        )
                                    }
                                }
                                CanonicalPassengerField.VISA_TYPE -> {
                                    val visaErr = editor.fieldErrors["visa_type"]
                                    val selectedVisa = visaTypes.firstOrNull { it.id == editor.visaTypeId }
                                    if (visaTypes.isNotEmpty()) {
                                        Box(modifier = Modifier.fillMaxWidth()) {
                                            OutlinedTextField(
                                                value = selectedVisa?.localizedName(isArabic) ?: "",
                                                onValueChange = {},
                                                readOnly = true,
                                                isError = visaErr != null,
                                                supportingText = visaErr?.let { e -> { Text(e) } },
                                                label = { Text(labelText.ifBlank { if (isArabic) "نوع التأشيرة" else "Visa Type" } + suffix) },
                                                trailingIcon = { Icon(Icons.Filled.KeyboardArrowDown, contentDescription = null) },
                                                modifier = Modifier
                                                    .fillMaxWidth()
                                                    .testTag("saved_editor_visa_type"),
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
                                                            onUpdateEditor { it.copy(visaTypeId = visa.id) }
                                                            showVisaMenu = false
                                                        },
                                                    )
                                                }
                                            }
                                        }
                                    }
                                    if (!hasVisaNumberActive && !visaNumberDisabled && selectedVisa?.requiresVisaNumber == true) {
                                        LtrOutlinedTextField(
                                            value = editor.visaNumber,
                                            onValueChange = { v -> onUpdateEditor { it.copy(visaNumber = v) } },
                                            label = (if (isArabic) "رقم التأشيرة" else "Visa Number") + " *",
                                            isError = editor.fieldErrors["visa_number"] != null,
                                            supportingText = editor.fieldErrors["visa_number"],
                                            testTag = "saved_editor_visa_number",
                                        )
                                    }
                                }
                                CanonicalPassengerField.VISA_NUMBER -> {
                                    val selectedVisa = visaTypes.firstOrNull { it.id == editor.visaTypeId }
                                    val visaReq = def.isRequired || selectedVisa?.requiresVisaNumber == true
                                    LtrOutlinedTextField(
                                        value = editor.visaNumber,
                                        onValueChange = { v -> onUpdateEditor { it.copy(visaNumber = v) } },
                                        label = labelText.ifBlank { if (isArabic) "رقم التأشيرة" else "Visa Number" } +
                                            if (visaReq) " *" else "",
                                        isError = editor.fieldErrors["visa_number"] != null,
                                        supportingText = editor.fieldErrors["visa_number"],
                                        testTag = "saved_editor_visa_number",
                                    )
                                }
                                CanonicalPassengerField.PASSPORT_IMAGE -> {
                                    Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                                        Text(
                                            text = labelText.ifBlank { if (isArabic) "وثيقة الجواز" else "Passport Document" } + suffix,
                                            style = MaterialTheme.typography.labelMedium,
                                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                                        )
                                        Row(
                                            modifier = Modifier.fillMaxWidth(),
                                            horizontalArrangement = Arrangement.spacedBy(8.dp),
                                        ) {
                                            OutlinedButton(
                                                onClick = {
                                                    imageLauncher.launch(
                                                        PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly),
                                                    )
                                                },
                                                enabled = !editor.isUploadingDoc,
                                                modifier = Modifier
                                                    .weight(1f)
                                                    .minimumInteractiveComponentSize()
                                                    .testTag("saved_editor_upload_image_btn"),
                                            ) {
                                                Icon(Icons.Filled.CloudUpload, contentDescription = null, modifier = Modifier.size(18.dp))
                                                Spacer(Modifier.width(4.dp))
                                                Text(if (isArabic) "صورة الجواز" else "Passport Photo")
                                            }
                                            OutlinedButton(
                                                onClick = { pdfLauncher.launch(arrayOf("image/*", "application/pdf")) },
                                                enabled = !editor.isUploadingDoc,
                                                modifier = Modifier
                                                    .weight(1f)
                                                    .minimumInteractiveComponentSize()
                                                    .testTag("saved_editor_upload_pdf_btn"),
                                            ) {
                                                Text(if (isArabic) "ملف PDF" else "PDF File")
                                            }
                                        }
                                        editor.fieldErrors["passport_image"]?.let { err ->
                                            Text(err, style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.error)
                                        }
                                        if (editor.hasPassportImage) {
                                            Text(
                                                text = if (isArabic) "✓ تم إرفاق وثيقة الجواز" else "✓ Passport document attached",
                                                style = MaterialTheme.typography.labelMedium,
                                                color = MaterialTheme.colorScheme.primary,
                                            )
                                        }
                                    }
                                }
                                CanonicalPassengerField.CONSENT_SAVE -> {
                                    // Saved passengers are explicitly being saved; only show error if server rejects
                                    editor.fieldErrors["consent_save"]?.let { err ->
                                        Text(err, style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.error)
                                    }
                                }
                                CanonicalPassengerField.CUSTOM -> {
                                    val value = editor.dynamicFields[def.fieldKey].orEmpty()
                                    val err = editor.fieldErrors[def.fieldKey]
                                    if (def.fieldType == PassengerFieldType.SELECT && def.options.isNotEmpty()) {
                                        Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
                                            Text(text = labelText + suffix, style = MaterialTheme.typography.labelMedium)
                                            FlowRow(
                                                modifier = Modifier.fillMaxWidth(),
                                                horizontalArrangement = Arrangement.spacedBy(6.dp),
                                                verticalArrangement = Arrangement.spacedBy(6.dp),
                                            ) {
                                                def.options.forEach { opt ->
                                                    FilterChip(
                                                        selected = value == opt.value,
                                                        onClick = {
                                                            onUpdateEditor {
                                                                it.copy(dynamicFields = it.dynamicFields + (def.fieldKey to opt.value))
                                                            }
                                                        },
                                                        label = { Text(opt.localizedLabel(isArabic)) },
                                                    )
                                                }
                                            }
                                            if (err != null) {
                                                Text(err, style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.error)
                                            }
                                        }
                                    } else {
                                        OutlinedTextField(
                                            value = value,
                                            onValueChange = { v ->
                                                onUpdateEditor {
                                                    it.copy(dynamicFields = it.dynamicFields + (def.fieldKey to v))
                                                }
                                            },
                                            label = { Text(labelText + suffix) },
                                            isError = err != null,
                                            supportingText = err?.let { e -> { Text(e) } },
                                            singleLine = true,
                                            modifier = Modifier
                                                .fillMaxWidth()
                                                .testTag("saved_editor_dynamic_${def.fieldKey}"),
                                        )
                                    }
                                }
                            }
                        }
                    }
                }
            }
        },
        confirmButton = {
            RihlaPrimaryButton(
                text = stringResource(R.string.save),
                onClick = onSave,
                isLoading = isSaving,
                modifier = Modifier.widthIn(min = 110.dp),
                testTag = "saved_editor_save_button",
            )
        },
        dismissButton = {
            TextButton(onClick = onDismiss) {
                Text(stringResource(R.string.cancel))
            }
        },
    )

    datePickerMode?.let { mode ->
        RihlaDatePickerDialog(
            title = if (mode == RihlaDatePickerMode.BIRTH_DATE) {
                if (isArabic) "اختر تاريخ الميلاد" else "Select Birth Date"
            } else {
                if (isArabic) "اختر تاريخ إصدار الجواز" else "Select Issue Date"
            },
            initialDate = if (mode == RihlaDatePickerMode.BIRTH_DATE) editor.birthDate else editor.passportIssueDate,
            mode = mode,
            isArabic = isArabic,
            darkWebsiteStyle = false,
            onDismiss = { datePickerMode = null },
            onConfirm = { formatted ->
                onUpdateEditor {
                    if (mode == RihlaDatePickerMode.BIRTH_DATE) it.copy(birthDate = formatted)
                    else it.copy(passportIssueDate = formatted)
                }
                datePickerMode = null
            },
        )
    }
}
