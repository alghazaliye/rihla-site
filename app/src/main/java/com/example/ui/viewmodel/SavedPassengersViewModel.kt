package com.example.ui.viewmodel

import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.viewModelScope
import com.example.core.network.ApiError
import com.example.core.network.ApiResult
import com.example.core.validation.Validators
import com.example.data.repository.RihlaRepository
import com.example.domain.model.CountryOption
import com.example.domain.model.PassengerFieldDef
import com.example.domain.model.PassengerFieldSchema
import com.example.domain.model.PassengerForm
import com.example.domain.model.PassengerGender
import com.example.domain.model.PassportRulesConfig
import com.example.domain.model.SavedPassenger
import com.example.domain.model.SavedPassengerUpsert
import com.example.domain.model.VisaTypeOption
import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch

data class SavedPassengerEditorState(
    val isOpen: Boolean = false,
    val editingId: String? = null,
    val fullNameAr: String = "",
    val gender: PassengerGender = PassengerGender.MALE,
    val phoneCountryCode: String = "+967",
    val phone: String = "",
    val passportNumber: String = "",
    val maskedPassportHint: String = "",
    val birthDate: String = "",
    val birthPlace: String = "",
    val passportIssueDate: String = "",
    val passportIssuePlace: String = "",
    val nationalityCode: String = "",
    val nationalityName: String = "",
    val visaTypeId: String = "",
    val visaNumber: String = "",
    val passportImagePath: String? = null,
    val hasPassportImage: Boolean = false,
    val consentSave: Boolean = true,
    val dynamicFields: Map<String, String> = emptyMap(),
    val fieldErrors: Map<String, String> = emptyMap(),
    val isUploadingDoc: Boolean = false,
    val uploadError: String? = null,
)

data class SavedPassengersUiState(
    val passengers: List<SavedPassenger> = emptyList(),
    val isLoading: Boolean = false,
    val isLoadingFields: Boolean = false,
    val fieldsLoaded: Boolean = false,
    val error: String? = null,
    val actionMessage: String? = null,
    val isSaving: Boolean = false,
    val deletingId: String? = null,
    val countries: List<CountryOption> = emptyList(),
    val visaTypes: List<VisaTypeOption> = emptyList(),
    val passportRules: PassportRulesConfig? = null,
    val dynamicFieldDefs: List<PassengerFieldDef> = emptyList(),
    val editor: SavedPassengerEditorState = SavedPassengerEditorState(),
)

class SavedPassengersViewModel(
    private val repository: RihlaRepository,
) : ViewModel() {

    private val _uiState = MutableStateFlow(SavedPassengersUiState())
    val uiState: StateFlow<SavedPassengersUiState> = _uiState.asStateFlow()

    fun loadAll(onSessionExpired: (String) -> Unit = {}) {
        viewModelScope.launch {
            _uiState.update { it.copy(isLoading = true, isLoadingFields = true, error = null) }
            coroutineScope {
                val listDef = async { repository.getSavedPassengers() }
                val countriesDef = async { repository.getCountries() }
                val visaDef = async { repository.getVisaTypes() }
                val rulesDef = async { repository.getPassportRules() }
                val fieldsDef = async { repository.getPassengerFields(channel = "app") }

                val listRes = listDef.await()
                val countries = (countriesDef.await() as? ApiResult.Success)?.data ?: _uiState.value.countries
                val visaTypes = (visaDef.await() as? ApiResult.Success)?.data ?: _uiState.value.visaTypes
                val rules = (rulesDef.await() as? ApiResult.Success)?.data ?: _uiState.value.passportRules
                val fieldsRes = fieldsDef.await()
                val fields = ((fieldsRes as? ApiResult.Success)?.data ?: _uiState.value.dynamicFieldDefs)
                    .let { PassengerFieldSchema.deduplicateAll(it) }
                val fieldsLoaded = fieldsRes is ApiResult.Success || _uiState.value.fieldsLoaded

                when (listRes) {
                    is ApiResult.Success -> _uiState.update {
                        it.copy(
                            isLoading = false,
                            isLoadingFields = false,
                            fieldsLoaded = fieldsLoaded,
                            passengers = listRes.data.distinctBy { p -> p.id.ifBlank { "${p.fullNameAr}:${p.phone}" } },
                            countries = countries,
                            visaTypes = visaTypes,
                            passportRules = rules,
                            dynamicFieldDefs = fields,
                        )
                    }
                    is ApiResult.Error -> {
                        if (listRes.error is ApiError.SessionExpired) {
                            _uiState.update { it.copy(isLoading = false, isLoadingFields = false) }
                            onSessionExpired(listRes.error.userMessage)
                        } else {
                            _uiState.update {
                                it.copy(
                                    isLoading = false,
                                    isLoadingFields = false,
                                    fieldsLoaded = fieldsLoaded,
                                    error = listRes.error.userMessage,
                                    countries = countries,
                                    visaTypes = visaTypes,
                                    passportRules = rules,
                                    dynamicFieldDefs = fields,
                                )
                            }
                        }
                    }
                }
            }
        }
    }

    fun openAddEditor() {
        _uiState.update {
            it.copy(
                actionMessage = null,
                editor = SavedPassengerEditorState(isOpen = true),
            )
        }
        reloadDynamicFields(null, null)
    }

    fun openEditEditor(saved: SavedPassenger) {
        _uiState.update {
            it.copy(
                actionMessage = null,
                editor = SavedPassengerEditorState(
                    isOpen = true,
                    editingId = saved.id,
                    fullNameAr = saved.fullNameAr,
                    gender = saved.gender ?: PassengerGender.MALE,
                    phoneCountryCode = saved.phoneCountryCode.ifBlank { "+967" },
                    phone = saved.phone,
                    passportNumber = "",
                    maskedPassportHint = saved.passportNumberMasked,
                    birthDate = saved.birthDate,
                    birthPlace = saved.birthPlace,
                    passportIssueDate = saved.passportIssueDate,
                    passportIssuePlace = saved.passportIssuePlace,
                    nationalityCode = saved.nationalityCode.ifBlank { saved.nationalityName },
                    nationalityName = saved.nationalityName,
                    visaTypeId = saved.visaTypeId.orEmpty(),
                    visaNumber = saved.visaNumber,
                    hasPassportImage = saved.hasPassportImage,
                    consentSave = saved.consentSave,
                    dynamicFields = saved.dynamicFields.filterKeys { !PassengerFieldSchema.isCanonicalKey(it) },
                ),
            )
        }
        reloadDynamicFields(saved.nationalityCode.ifBlank { saved.nationalityName }, saved.visaTypeId)
    }

    fun closeEditor() {
        _uiState.update { it.copy(editor = SavedPassengerEditorState()) }
    }

    fun updateEditor(transform: (SavedPassengerEditorState) -> SavedPassengerEditorState) {
        val prev = _uiState.value.editor
        val updated = transform(prev).copy(uploadError = null)
        _uiState.update { it.copy(editor = updated) }
        if (updated.nationalityCode != prev.nationalityCode || updated.visaTypeId != prev.visaTypeId) {
            reloadDynamicFields(updated.nationalityCode, updated.visaTypeId)
        }
    }

    private fun reloadDynamicFields(nationalityCode: String?, visaTypeId: String?) {
        viewModelScope.launch {
            if (!_uiState.value.fieldsLoaded) {
                _uiState.update { it.copy(isLoadingFields = true) }
            }
            when (
                val res = repository.getPassengerFields(
                    nationalityCode = nationalityCode?.trim()?.takeIf { it.isNotEmpty() },
                    visaTypeId = visaTypeId?.trim()?.takeIf { it.isNotEmpty() },
                    channel = "app",
                )
            ) {
                is ApiResult.Success -> _uiState.update {
                    it.copy(
                        dynamicFieldDefs = PassengerFieldSchema.deduplicateAll(res.data),
                        isLoadingFields = false,
                        fieldsLoaded = true,
                    )
                }
                is ApiResult.Error -> _uiState.update { it.copy(isLoadingFields = false) }
            }
        }
    }

    fun uploadPassportDocument(
        bytes: ByteArray,
        fileName: String,
        mimeType: String,
        isArabic: Boolean,
        onSessionExpired: (String) -> Unit = {},
    ) {
        val validationErr = Validators.validatePassportDocumentAttachment(
            mimeType = mimeType,
            sizeBytes = bytes.size.toLong(),
            isArabic = isArabic,
        )
        if (validationErr != null) {
            _uiState.update { it.copy(editor = it.editor.copy(uploadError = validationErr)) }
            return
        }
        val passengerId = _uiState.value.editor.editingId
        viewModelScope.launch {
            _uiState.update { it.copy(editor = it.editor.copy(isUploadingDoc = true, uploadError = null)) }
            when (val res = repository.uploadPassportDocument(bytes, fileName, mimeType, passengerId = passengerId)) {
                is ApiResult.Success -> _uiState.update {
                    it.copy(
                        editor = it.editor.copy(
                            isUploadingDoc = false,
                            passportImagePath = res.data.path,
                            hasPassportImage = true,
                            uploadError = null,
                        ),
                    )
                }
                is ApiResult.Error -> {
                    if (res.error is ApiError.SessionExpired) {
                        _uiState.update { it.copy(editor = it.editor.copy(isUploadingDoc = false)) }
                        onSessionExpired(res.error.userMessage)
                    } else {
                        _uiState.update {
                            it.copy(
                                editor = it.editor.copy(
                                    isUploadingDoc = false,
                                    uploadError = res.error.userMessage,
                                ),
                            )
                        }
                    }
                }
            }
        }
    }

    fun saveEditor(isArabic: Boolean, onSessionExpired: (String) -> Unit = {}) {
        val state = _uiState.value
        if (state.isSaving) return
        val ed = state.editor
        val activeFields = PassengerFieldSchema.activeAppFields(state.dynamicFieldDefs)
        val allowEmptyPassport = ed.editingId != null && ed.maskedPassportHint.isNotBlank()
        val tempForm = PassengerForm(
            seatId = "",
            seatNumber = "",
            fullNameAr = ed.fullNameAr,
            gender = ed.gender,
            phoneCountryCode = ed.phoneCountryCode,
            phone = ed.phone,
            passportNumber = ed.passportNumber,
            birthDate = ed.birthDate,
            birthPlace = ed.birthPlace,
            passportIssueDate = ed.passportIssueDate,
            passportIssuePlace = ed.passportIssuePlace,
            savedPassengerId = ed.editingId,
            maskedPassportHint = ed.maskedPassportHint.takeIf { it.isNotBlank() },
            nationalityCode = ed.nationalityCode,
            nationalityName = ed.nationalityName,
            visaTypeId = ed.visaTypeId,
            visaNumber = ed.visaNumber,
            passportImagePath = ed.passportImagePath,
            consentSave = ed.consentSave,
            dynamicFields = ed.dynamicFields,
        )
        val validated = Validators.validatePassengerWithServerFields(
            form = tempForm,
            activeFields = activeFields,
            allConfiguredFields = state.dynamicFieldDefs,
            passportRules = state.passportRules,
            visaTypes = state.visaTypes,
            isArabic = isArabic,
            allowEmptyMaskedPassport = allowEmptyPassport,
            hasExistingPassportImage = ed.hasPassportImage,
        )
        val errors = mutableMapOf<String, String>()
        validated.fullNameAr?.let { errors["full_name_ar"] = it }
        validated.gender?.let { errors["gender"] = it }
        validated.phoneCountryCode?.let { errors["phone_country_code"] = it }
        validated.phone?.let { errors["phone"] = it }
        validated.passportNumber?.let { errors["passport_number"] = it }
        validated.birthDate?.let { errors["birth_date"] = it }
        validated.birthPlace?.let { errors["birth_place"] = it }
        validated.passportIssueDate?.let { errors["passport_issue_date"] = it }
        validated.passportIssuePlace?.let { errors["passport_issue_place"] = it }
        errors.putAll(validated.dynamicErrors)

        if (errors.isNotEmpty()) {
            _uiState.update { it.copy(editor = ed.copy(fieldErrors = errors)) }
            return
        }

        val input = SavedPassengerUpsert(
            fullNameAr = ed.fullNameAr.trim(),
            gender = ed.gender,
            phoneCountryCode = ed.phoneCountryCode.trim().ifBlank { "+967" },
            phone = Validators.normalizeAsciiDigits(ed.phone),
            passportNumber = ed.passportNumber.trim().takeIf { it.isNotEmpty() },
            birthDate = Validators.normalizeAsciiDate(ed.birthDate),
            birthPlace = ed.birthPlace.trim(),
            passportIssueDate = Validators.normalizeAsciiDate(ed.passportIssueDate),
            passportIssuePlace = ed.passportIssuePlace.trim(),
            nationalityCode = ed.nationalityCode.trim(),
            visaTypeId = ed.visaTypeId.trim(),
            visaNumber = ed.visaNumber.trim(),
            passportImagePath = ed.passportImagePath,
            consentSave = ed.consentSave,
            dynamicFields = ed.dynamicFields.filterKeys { !PassengerFieldSchema.isCanonicalKey(it) },
        )

        viewModelScope.launch {
            _uiState.update { it.copy(isSaving = true, error = null) }
            val result = if (ed.editingId == null) {
                repository.createSavedPassenger(input)
            } else {
                repository.updateSavedPassenger(ed.editingId, input)
            }
            when (result) {
                is ApiResult.Success -> {
                    val saved = result.data
                    _uiState.update { s ->
                        val updatedList = if (ed.editingId == null) {
                            listOf(saved) + s.passengers
                        } else {
                            s.passengers.map { if (it.id == saved.id) saved else it }
                        }
                        s.copy(
                            isSaving = false,
                            passengers = updatedList,
                            editor = SavedPassengerEditorState(),
                            actionMessage = if (isArabic) "تم حفظ بيانات المسافر بنجاح" else "Passenger saved successfully",
                        )
                    }
                }
                is ApiResult.Error -> {
                    if (result.error is ApiError.SessionExpired) {
                        _uiState.update { it.copy(isSaving = false) }
                        onSessionExpired(result.error.userMessage)
                    } else {
                        val serverFields: Map<String, String> = if (result.error is ApiError.ValidationError) {
                            result.error.fieldErrors
                        } else {
                            emptyMap()
                        }
                        _uiState.update {
                            it.copy(
                                isSaving = false,
                                editor = it.editor.copy(
                                    fieldErrors = it.editor.fieldErrors + serverFields,
                                    uploadError = result.error.userMessage,
                                ),
                            )
                        }
                    }
                }
            }
        }
    }

    fun deletePassenger(id: String, isArabic: Boolean, onSessionExpired: (String) -> Unit = {}) {
        if (_uiState.value.deletingId != null) return
        viewModelScope.launch {
            _uiState.update { it.copy(deletingId = id, error = null, actionMessage = null) }
            when (val res = repository.deleteSavedPassenger(id)) {
                is ApiResult.Success -> _uiState.update { s ->
                    s.copy(
                        deletingId = null,
                        passengers = s.passengers.filterNot { it.id == id },
                        actionMessage = if (isArabic) "تم حذف المسافر المحفوظ" else "Saved passenger removed",
                    )
                }
                is ApiResult.Error -> {
                    if (res.error is ApiError.SessionExpired) {
                        _uiState.update { it.copy(deletingId = null) }
                        onSessionExpired(res.error.userMessage)
                    } else {
                        _uiState.update { it.copy(deletingId = null, error = res.error.userMessage) }
                    }
                }
            }
        }
    }

    class Factory(private val repository: RihlaRepository) : ViewModelProvider.Factory {
        @Suppress("UNCHECKED_CAST")
        override fun <T : ViewModel> create(modelClass: Class<T>): T {
            return SavedPassengersViewModel(repository) as T
        }
    }
}
