package com.example.ui.viewmodel

import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.viewModelScope
import com.example.core.network.ApiError
import com.example.core.network.ApiResult
import com.example.core.validation.Validators
import com.example.data.repository.RihlaRepository
import com.example.domain.model.CmsContactBranch
import com.example.domain.model.CmsMenuItem
import com.example.domain.model.CmsPageDetail
import com.example.domain.model.CmsPageSummary
import com.example.domain.model.ContactChannelOption
import com.example.domain.model.CustomerSavedProfile
import com.example.domain.model.TrustedDeviceItem
import com.example.domain.model.UserActivityItem
import com.example.domain.model.UserSessionItem
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch

data class AccountSecurityUiState(
    val customerProfile: CustomerSavedProfile = CustomerSavedProfile(),
    val isLoadingCustomerProfile: Boolean = false,
    val isSavingCustomerProfile: Boolean = false,
    val customerProfileMessage: String? = null,
    val customerProfileError: String? = null,

    val sessions: List<UserSessionItem> = emptyList(),
    val isLoadingSessions: Boolean = false,
    val revokingSessionId: String? = null,
    val isRevokingOthers: Boolean = false,
    val sessionsMessage: String? = null,
    val sessionsError: String? = null,

    val activity: List<UserActivityItem> = emptyList(),
    val isLoadingActivity: Boolean = false,
    val activityError: String? = null,

    val devices: List<TrustedDeviceItem> = emptyList(),
    val isLoadingDevices: Boolean = false,
    val deviceActionId: String? = null,
    val devicesMessage: String? = null,
    val devicesError: String? = null,
)

data class SupportCmsUiState(
    val cmsPages: List<CmsPageSummary> = emptyList(),
    val selectedPage: CmsPageDetail? = null,
    val isLoadingPages: Boolean = false,
    val isLoadingPageDetail: Boolean = false,
    val cmsError: String? = null,

    val contactChannels: List<ContactChannelOption> = emptyList(),
    val contactBranches: List<CmsContactBranch> = emptyList(),
    val cmsMenus: List<CmsMenuItem> = emptyList(),
    val isLoadingContactChannels: Boolean = false,
    val isSendingContactMessage: Boolean = false,
    val contactError: String? = null,
    val contactSuccessMessage: String? = null,
)

class AccountSupportViewModel(
    private val repository: RihlaRepository,
) : ViewModel() {

    private val _securityState = MutableStateFlow(AccountSecurityUiState())
    val securityState: StateFlow<AccountSecurityUiState> = _securityState.asStateFlow()

    private val _supportState = MutableStateFlow(SupportCmsUiState())
    val supportState: StateFlow<SupportCmsUiState> = _supportState.asStateFlow()

    fun loadSecurityOverview(onSessionExpired: (String) -> Unit) {
        loadCustomerProfile(onSessionExpired)
        loadSessions(onSessionExpired)
        loadDevices(onSessionExpired)
        loadActivity(onSessionExpired)
    }

    fun loadCustomerProfile(onSessionExpired: (String) -> Unit = {}) {
        viewModelScope.launch {
            _securityState.update { it.copy(isLoadingCustomerProfile = true, customerProfileError = null) }
            when (val res = repository.getCustomerProfile()) {
                is ApiResult.Success -> _securityState.update {
                    it.copy(isLoadingCustomerProfile = false, customerProfile = res.data)
                }
                is ApiResult.Error -> {
                    if (res.error is ApiError.SessionExpired) {
                        _securityState.update { it.copy(isLoadingCustomerProfile = false) }
                        onSessionExpired(res.error.userMessage)
                    } else {
                        _securityState.update {
                            it.copy(isLoadingCustomerProfile = false, customerProfileError = res.error.userMessage)
                        }
                    }
                }
            }
        }
    }

    fun updateCustomerProfileDraft(transform: (CustomerSavedProfile) -> CustomerSavedProfile) {
        _securityState.update {
            it.copy(
                customerProfile = transform(it.customerProfile),
                customerProfileError = null,
                customerProfileMessage = null,
            )
        }
    }

    fun saveCustomerProfile(isArabic: Boolean, onSessionExpired: (String) -> Unit = {}) {
        val current = _securityState.value
        if (current.isSavingCustomerProfile) return
        viewModelScope.launch {
            _securityState.update {
                it.copy(isSavingCustomerProfile = true, customerProfileError = null, customerProfileMessage = null)
            }
            when (val res = repository.updateCustomerProfile(current.customerProfile)) {
                is ApiResult.Success -> _securityState.update {
                    it.copy(
                        isSavingCustomerProfile = false,
                        customerProfile = res.data,
                        customerProfileMessage = if (isArabic) "تم حفظ بيانات المسافر الافتراضية" else "Traveler profile saved",
                    )
                }
                is ApiResult.Error -> {
                    if (res.error is ApiError.SessionExpired) {
                        _securityState.update { it.copy(isSavingCustomerProfile = false) }
                        onSessionExpired(res.error.userMessage)
                    } else {
                        _securityState.update {
                            it.copy(isSavingCustomerProfile = false, customerProfileError = res.error.userMessage)
                        }
                    }
                }
            }
        }
    }

    fun loadSessions(onSessionExpired: (String) -> Unit = {}) {
        viewModelScope.launch {
            _securityState.update { it.copy(isLoadingSessions = true, sessionsError = null) }
            when (val res = repository.getSessions()) {
                is ApiResult.Success -> _securityState.update { it.copy(isLoadingSessions = false, sessions = res.data) }
                is ApiResult.Error -> {
                    if (res.error is ApiError.SessionExpired) {
                        _securityState.update { it.copy(isLoadingSessions = false) }
                        onSessionExpired(res.error.userMessage)
                    } else {
                        _securityState.update { it.copy(isLoadingSessions = false, sessionsError = res.error.userMessage) }
                    }
                }
            }
        }
    }

    fun revokeSession(sessionId: String, isArabic: Boolean, onSessionExpired: (String) -> Unit = {}) {
        if (_securityState.value.revokingSessionId != null) return
        viewModelScope.launch {
            _securityState.update { it.copy(revokingSessionId = sessionId, sessionsError = null, sessionsMessage = null) }
            when (val res = repository.revokeSession(sessionId)) {
                is ApiResult.Success -> _securityState.update { state ->
                    state.copy(
                        revokingSessionId = null,
                        sessions = state.sessions.filterNot { it.id == sessionId },
                        sessionsMessage = if (isArabic) "تم إنهاء الجلسة المحددة" else "Session revoked",
                    )
                }
                is ApiResult.Error -> {
                    if (res.error is ApiError.SessionExpired) {
                        _securityState.update { it.copy(revokingSessionId = null) }
                        onSessionExpired(res.error.userMessage)
                    } else {
                        _securityState.update {
                            it.copy(revokingSessionId = null, sessionsError = res.error.userMessage)
                        }
                    }
                }
            }
        }
    }

    fun revokeOtherSessions(isArabic: Boolean, onSessionExpired: (String) -> Unit = {}) {
        if (_securityState.value.isRevokingOthers) return
        viewModelScope.launch {
            _securityState.update { it.copy(isRevokingOthers = true, sessionsError = null, sessionsMessage = null) }
            when (val res = repository.revokeOtherSessions()) {
                is ApiResult.Success -> _securityState.update { state ->
                    state.copy(
                        isRevokingOthers = false,
                        sessions = state.sessions.filter { it.isCurrent },
                        sessionsMessage = if (isArabic) "تم تسجيل الخروج من جميع الأجهزة الأخرى" else "Signed out of other devices",
                    )
                }
                is ApiResult.Error -> {
                    if (res.error is ApiError.SessionExpired) {
                        _securityState.update { it.copy(isRevokingOthers = false) }
                        onSessionExpired(res.error.userMessage)
                    } else {
                        _securityState.update {
                            it.copy(isRevokingOthers = false, sessionsError = res.error.userMessage)
                        }
                    }
                }
            }
        }
    }

    fun loadActivity(onSessionExpired: (String) -> Unit = {}) {
        viewModelScope.launch {
            _securityState.update { it.copy(isLoadingActivity = true, activityError = null) }
            when (val res = repository.getActivity()) {
                is ApiResult.Success -> _securityState.update { it.copy(isLoadingActivity = false, activity = res.data) }
                is ApiResult.Error -> {
                    if (res.error is ApiError.SessionExpired) {
                        _securityState.update { it.copy(isLoadingActivity = false) }
                        onSessionExpired(res.error.userMessage)
                    } else {
                        _securityState.update { it.copy(isLoadingActivity = false, activityError = res.error.userMessage) }
                    }
                }
            }
        }
    }

    fun loadDevices(onSessionExpired: (String) -> Unit = {}) {
        viewModelScope.launch {
            _securityState.update { it.copy(isLoadingDevices = true, devicesError = null) }
            when (val res = repository.getMyDevices()) {
                is ApiResult.Success -> _securityState.update {
                    it.copy(isLoadingDevices = false, devices = res.data)
                }
                is ApiResult.Error -> {
                    if (res.error is ApiError.SessionExpired) {
                        _securityState.update { it.copy(isLoadingDevices = false) }
                        onSessionExpired(res.error.userMessage)
                    } else {
                        _securityState.update {
                            it.copy(isLoadingDevices = false, devicesError = res.error.userMessage)
                        }
                    }
                }
            }
        }
    }

    fun trustCurrentDevice(isArabic: Boolean, onSessionExpired: (String) -> Unit = {}) {
        if (_securityState.value.deviceActionId != null) return
        viewModelScope.launch {
            _securityState.update {
                it.copy(deviceActionId = "_trust_current_", devicesError = null, devicesMessage = null)
            }
            when (val res = repository.trustCurrentDevice()) {
                is ApiResult.Success -> {
                    _securityState.update {
                        it.copy(
                            deviceActionId = null,
                            devicesMessage = if (isArabic) "تم توثيق هذا الجهاز بنجاح" else "Current device trusted",
                        )
                    }
                    loadDevices(onSessionExpired)
                }
                is ApiResult.Error -> {
                    if (res.error is ApiError.SessionExpired) {
                        _securityState.update { it.copy(deviceActionId = null) }
                        onSessionExpired(res.error.userMessage)
                    } else {
                        _securityState.update {
                            it.copy(deviceActionId = null, devicesError = res.error.userMessage)
                        }
                    }
                }
            }
        }
    }

    fun untrustDevice(deviceIdentifier: String, isArabic: Boolean, onSessionExpired: (String) -> Unit = {}) {
        if (_securityState.value.deviceActionId != null) return
        viewModelScope.launch {
            _securityState.update {
                it.copy(deviceActionId = deviceIdentifier, devicesError = null, devicesMessage = null)
            }
            when (val res = repository.untrustDevice(deviceIdentifier)) {
                is ApiResult.Success -> _securityState.update { state ->
                    state.copy(
                        deviceActionId = null,
                        devices = state.devices.map {
                            if (it.deviceIdentifier == deviceIdentifier) it.copy(isTrusted = false) else it
                        },
                        devicesMessage = if (isArabic) "تم إلغاء توثيق الجهاز" else "Device untrusted",
                    )
                }
                is ApiResult.Error -> {
                    if (res.error is ApiError.SessionExpired) {
                        _securityState.update { it.copy(deviceActionId = null) }
                        onSessionExpired(res.error.userMessage)
                    } else {
                        _securityState.update {
                            it.copy(deviceActionId = null, devicesError = res.error.userMessage)
                        }
                    }
                }
            }
        }
    }

    fun loadSupportOverview() {
        loadCmsPages()
        loadContactChannels()
        loadContactBranches()
        loadCmsMenus()
    }

    fun loadContactBranches() {
        viewModelScope.launch {
            when (val res = repository.getCmsContactBranches()) {
                is ApiResult.Success -> _supportState.update { it.copy(contactBranches = res.data) }
                is ApiResult.Error -> Unit
            }
        }
    }

    fun loadCmsMenus() {
        viewModelScope.launch {
            when (val res = repository.getCmsMenus()) {
                is ApiResult.Success -> _supportState.update { it.copy(cmsMenus = res.data) }
                is ApiResult.Error -> Unit
            }
        }
    }

    fun loadCmsPages() {
        viewModelScope.launch {
            _supportState.update { it.copy(isLoadingPages = true, cmsError = null) }
            when (val res = repository.getCmsPages()) {
                is ApiResult.Success -> _supportState.update { it.copy(isLoadingPages = false, cmsPages = res.data) }
                is ApiResult.Error -> _supportState.update { it.copy(isLoadingPages = false, cmsError = res.error.userMessage) }
            }
        }
    }

    fun openCmsPage(slug: String) {
        viewModelScope.launch {
            _supportState.update { it.copy(isLoadingPageDetail = true, cmsError = null) }
            when (val res = repository.getCmsPage(slug)) {
                is ApiResult.Success -> _supportState.update { it.copy(isLoadingPageDetail = false, selectedPage = res.data) }
                is ApiResult.Error -> _supportState.update { it.copy(isLoadingPageDetail = false, cmsError = res.error.userMessage) }
            }
        }
    }

    fun closeCmsPage() {
        _supportState.update { it.copy(selectedPage = null) }
    }

    fun loadContactChannels() {
        viewModelScope.launch {
            _supportState.update { it.copy(isLoadingContactChannels = true) }
            when (val res = repository.getContactChannels()) {
                is ApiResult.Success -> _supportState.update {
                    it.copy(isLoadingContactChannels = false, contactChannels = res.data)
                }
                is ApiResult.Error -> _supportState.update {
                    it.copy(isLoadingContactChannels = false, contactError = res.error.userMessage)
                }
            }
        }
    }

    fun sendContactMessage(
        name: String,
        email: String,
        phone: String?,
        subject: String,
        message: String,
        isArabic: Boolean,
        onSent: () -> Unit = {},
    ) {
        if (_supportState.value.isSendingContactMessage) return
        if (name.trim().length < 2 || !Validators.isValidEmail(email) || subject.trim().length < 3 || message.trim().length < 5) {
            _supportState.update {
                it.copy(
                    contactError = if (isArabic) {
                        "يرجى إدخال الاسم والبريد الإلكتروني وموضوع الرسالة ونصًا لا يقل عن 5 أحرف."
                    } else {
                        "Please enter valid name, email, subject, and message (min 5 chars)."
                    },
                )
            }
            return
        }
        viewModelScope.launch {
            _supportState.update { it.copy(isSendingContactMessage = true, contactError = null, contactSuccessMessage = null) }
            when (val res = repository.sendContactMessage(name, email, phone, subject, message)) {
                is ApiResult.Success -> {
                    _supportState.update {
                        it.copy(
                            isSendingContactMessage = false,
                            contactSuccessMessage = if (isArabic) "تم إرسال رسالتك إلى فريق دعم رِحلة بنجاح." else "Your message has been sent to Rihla support.",
                        )
                    }
                    onSent()
                }
                is ApiResult.Error -> {
                    _supportState.update { it.copy(isSendingContactMessage = false, contactError = res.error.userMessage) }
                }
            }
        }
    }

    class Factory(private val repository: RihlaRepository) : ViewModelProvider.Factory {
        @Suppress("UNCHECKED_CAST")
        override fun <T : ViewModel> create(modelClass: Class<T>): T {
            return AccountSupportViewModel(repository) as T
        }
    }
}
