package com.example.ui.viewmodel

import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.viewModelScope
import com.example.BuildConfig
import com.example.core.config.NetworkConfig
import com.example.core.network.ApiResult
import com.example.core.network.ErrorReportQueueManager
import com.example.data.repository.RihlaRepository
import com.example.domain.model.AndroidAppSettings
import com.example.domain.model.AppLanguage
import com.example.domain.model.AppSectionItem
import com.example.domain.model.AppStatusInfo
import com.example.domain.model.AppVersionInfo
import com.example.domain.model.BackendConfigStatus
import com.example.domain.model.HomeBannerElement
import com.example.domain.model.LanguageContextInfo
import com.example.domain.model.PendingBookingDraft
import com.example.domain.model.ThemeMode
import com.example.domain.model.TimezoneOption
import com.example.domain.model.TripDisplaySettings
import com.example.domain.model.UserProfile
import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.launch

sealed interface SessionState {
    data object Checking : SessionState
    data object Guest : SessionState
    data class Authenticated(val user: UserProfile) : SessionState
}

class RihlaAppViewModel(
    private val repository: RihlaRepository,
    private val errorReportQueue: ErrorReportQueueManager? = null,
) : ViewModel() {

    val language: StateFlow<AppLanguage> = repository.languageFlow
        .stateIn(viewModelScope, SharingStarted.Eagerly, AppLanguage.ARABIC)

    val themeMode: StateFlow<ThemeMode> = repository.themeModeFlow
        .stateIn(viewModelScope, SharingStarted.Eagerly, ThemeMode.DARK)

    val onboardingSeen: StateFlow<Boolean> = repository.onboardingSeenFlow
        .stateIn(viewModelScope, SharingStarted.Eagerly, true)

    val currentTimezone: StateFlow<String> = repository.timezoneFlow
        .stateIn(viewModelScope, SharingStarted.Eagerly, "Asia/Riyadh")

    private val _sessionState = MutableStateFlow<SessionState>(SessionState.Checking)
    val sessionState: StateFlow<SessionState> = _sessionState.asStateFlow()

    private val _splashError = MutableStateFlow<String?>(null)
    val splashError: StateFlow<String?> = _splashError.asStateFlow()

    private val _appStatus = MutableStateFlow(AppStatusInfo())
    val appStatus: StateFlow<AppStatusInfo> = _appStatus.asStateFlow()

    private val _appSettings = MutableStateFlow(AndroidAppSettings())
    val appSettings: StateFlow<AndroidAppSettings> = _appSettings.asStateFlow()

    private val _appVersion = MutableStateFlow(AppVersionInfo())
    val appVersion: StateFlow<AppVersionInfo> = _appVersion.asStateFlow()

    private val _appSections = MutableStateFlow<List<AppSectionItem>>(emptyList())
    val appSections: StateFlow<List<AppSectionItem>> = _appSections.asStateFlow()

    private val _homeElements = MutableStateFlow<List<HomeBannerElement>>(emptyList())
    val homeElements: StateFlow<List<HomeBannerElement>> = _homeElements.asStateFlow()

    private val _tripDisplaySettings = MutableStateFlow(TripDisplaySettings())
    val tripDisplaySettings: StateFlow<TripDisplaySettings> = _tripDisplaySettings.asStateFlow()

    private val _languageContext = MutableStateFlow(LanguageContextInfo())
    val languageContext: StateFlow<LanguageContextInfo> = _languageContext.asStateFlow()

    @Volatile
    private var lastRemoteConfigRefreshMs: Long = 0L

    private val _availableTimezones = MutableStateFlow<List<TimezoneOption>>(emptyList())
    val availableTimezones: StateFlow<List<TimezoneOption>> = _availableTimezones.asStateFlow()

    private val _timezoneSaving = MutableStateFlow(false)
    val timezoneSaving: StateFlow<Boolean> = _timezoneSaving.asStateFlow()

    private val _timezoneMessage = MutableStateFlow<String?>(null)
    val timezoneMessage: StateFlow<String?> = _timezoneMessage.asStateFlow()

    private val _optionalUpdateDismissed = MutableStateFlow(false)
    val optionalUpdateDismissed: StateFlow<Boolean> = _optionalUpdateDismissed.asStateFlow()

    private val _pendingReturnRoute = MutableStateFlow<String?>(null)
    val pendingReturnRoute: StateFlow<String?> = _pendingReturnRoute.asStateFlow()

    private val _pendingDraft = MutableStateFlow<PendingBookingDraft?>(null)
    val pendingDraft: StateFlow<PendingBookingDraft?> = _pendingDraft.asStateFlow()

    private val _sessionExpiredMessage = MutableStateFlow<String?>(null)
    val sessionExpiredMessage: StateFlow<String?> = _sessionExpiredMessage.asStateFlow()

    val backendConfigStatus: BackendConfigStatus
        get() = NetworkConfig.status

    init {
        bootstrapSession()
    }

    fun bootstrapSession() {
        viewModelScope.launch {
            _sessionState.value = SessionState.Checking
            _splashError.value = null
            if (!NetworkConfig.isConfigured) {
                _sessionState.value = SessionState.Guest
                return@launch
            }
            when (val health = repository.checkHealth()) {
                is ApiResult.Error -> {
                    _splashError.value = health.error.userMessage
                    _sessionState.value = SessionState.Guest
                    return@launch
                }
                is ApiResult.Success -> Unit
            }

            fetchRemoteConfig()

            // Flush any previously queued deferred error reports once connectivity is up
            runCatching {
                errorReportQueue?.flushPending { report ->
                    repository.submitErrorReport(report) is ApiResult.Success
                }
            }

            when (val me = repository.getCurrentUser()) {
                is ApiResult.Success -> {
                    _sessionState.value = SessionState.Authenticated(me.data)
                    repository.getMyTimezone()
                }
                is ApiResult.Error -> _sessionState.value = SessionState.Guest
            }
        }
    }

    fun refreshRemoteConfigIfStale(minIntervalMs: Long = 60_000L) {
        if (!NetworkConfig.isConfigured) return
        val now = System.currentTimeMillis()
        if (lastRemoteConfigRefreshMs > 0L && (now - lastRemoteConfigRefreshMs) < minIntervalMs) {
            return
        }
        viewModelScope.launch {
            fetchRemoteConfig()
        }
    }

    private suspend fun fetchRemoteConfig() {
        lastRemoteConfigRefreshMs = System.currentTimeMillis()
        coroutineScope {
            // Wave 1: critical status & app settings (keeps startup burst gentle for hosting WAF).
            val statusDef = async { repository.getAppStatus() }
            val settingsDef = async { repository.getAndroidAppSettings() }
            val loadedSettings = (settingsDef.await() as? ApiResult.Success)?.data
            val loadedStatus = (statusDef.await() as? ApiResult.Success)?.data

            // Wave 2: version check, sections & home elements.
            val versionDef = async { repository.checkAppVersion(BuildConfig.VERSION_NAME) }
            val sectionsDef = async { repository.getAndroidAppSections() }
            val homeDef = async { repository.getAndroidAppHomeElements() }
            val versionRes = versionDef.await()
            val sectionsRes = sectionsDef.await()
            val homeRes = homeDef.await()

            // Wave 3: language context & trip display flags.
            val langCtxDef = async { repository.getLanguageContext() }
            val tripDisplayDef = async { repository.getTripDisplaySettings() }
            val langCtxRes = langCtxDef.await()
            val tripDisplayRes = tripDisplayDef.await()

            if (loadedSettings != null) {
                _appSettings.value = loadedSettings
                if (!repository.hasExplicitLanguage()) {
                    val serverLang = loadedSettings.defaultLanguage.trim().lowercase()
                    if (serverLang == "ar" || serverLang == "en") {
                        val target = AppLanguage.fromCode(serverLang)
                        if (target != language.value) {
                            repository.setLanguage(target)
                        }
                    }
                }
            }
            if (loadedStatus != null) {
                _appStatus.value = loadedStatus.copy(
                    maintenanceMode = loadedStatus.maintenanceMode || (loadedSettings?.maintenanceMode == true),
                    maintenanceMessage = loadedStatus.maintenanceMessage.ifBlank {
                        loadedSettings?.maintenanceMessage.orEmpty()
                    },
                )
            } else if (loadedSettings != null) {
                _appStatus.value = _appStatus.value.copy(
                    maintenanceMode = loadedSettings.maintenanceMode,
                    maintenanceMessage = loadedSettings.maintenanceMessage,
                )
            }

            (versionRes as? ApiResult.Success)?.data?.let {
                _appVersion.value = it
            }
            (sectionsRes as? ApiResult.Success)?.data?.let { list ->
                _appSections.value = list.sortedBy { it.sortOrder }
            }
            (homeRes as? ApiResult.Success)?.data?.let { list ->
                _homeElements.value = list.filter { it.isVisible }.sortedBy { it.sortOrder }
            }
            (langCtxRes as? ApiResult.Success)?.data?.let { ctx ->
                _languageContext.value = ctx
            }
            (tripDisplayRes as? ApiResult.Success)?.data?.let { td ->
                _tripDisplaySettings.value = td
            }
        }
    }

    fun onAuthenticated(user: UserProfile?) {
        _sessionExpiredMessage.value = null
        if (user != null) {
            _sessionState.value = SessionState.Authenticated(user)
            viewModelScope.launch { repository.getMyTimezone() }
        } else {
            viewModelScope.launch {
                when (val me = repository.getCurrentUser()) {
                    is ApiResult.Success -> {
                        _sessionState.value = SessionState.Authenticated(me.data)
                        repository.getMyTimezone()
                    }
                    is ApiResult.Error -> _sessionState.value = SessionState.Guest
                }
            }
        }
    }

    fun markOnboardingSeen() {
        viewModelScope.launch {
            repository.setOnboardingSeen(true)
        }
    }

    fun dismissOptionalUpdate() {
        _optionalUpdateDismissed.value = true
    }

    fun loadTimezones() {
        viewModelScope.launch {
            when (val res = repository.getTimezones()) {
                is ApiResult.Success -> _availableTimezones.value = res.data
                is ApiResult.Error -> Unit
            }
            if (_sessionState.value is SessionState.Authenticated) {
                repository.getMyTimezone()
            }
        }
    }

    fun updateTimezone(timezone: String, isArabic: Boolean) {
        if (_timezoneSaving.value) return
        viewModelScope.launch {
            _timezoneSaving.value = true
            _timezoneMessage.value = null
            when (val res = repository.updateMyTimezone(timezone)) {
                is ApiResult.Success -> {
                    val tzDisplay = com.example.domain.model.TimezoneFormatter.localizedName(res.data.timezone, isArabic)
                    _timezoneMessage.value = if (isArabic) {
                        "تم تحديث المنطقة الزمنية إلى $tzDisplay"
                    } else {
                        "Timezone updated to $tzDisplay"
                    }
                }
                is ApiResult.Error -> {
                    _timezoneMessage.value = res.error.userMessage
                }
            }
            _timezoneSaving.value = false
        }
    }

    fun clearTimezoneMessage() {
        _timezoneMessage.value = null
    }

    fun reportError(
        screen: String,
        operation: String,
        errorCode: String,
        message: String,
        details: Map<String, String> = emptyMap(),
    ) {
        val queue = errorReportQueue ?: return
        viewModelScope.launch {
            queue.enqueue(
                message = message,
                screen = screen,
                operation = operation,
                errorCode = errorCode,
                details = details,
            )
            queue.flushPending { report ->
                repository.submitErrorReport(report) is ApiResult.Success
            }
        }
    }

    fun onSessionExpired(message: String? = null) {
        _sessionState.value = SessionState.Guest
        _sessionExpiredMessage.value = message ?: "انتهت صلاحية الجلسة. يرجى تسجيل الدخول للمتابعة."
    }

    fun setPendingReturnRoute(route: String?) {
        _pendingReturnRoute.value = route
    }

    fun consumePendingReturnRoute(): String? {
        val route = _pendingReturnRoute.value
        _pendingReturnRoute.value = null
        return route
    }

    fun updatePendingDraft(draft: PendingBookingDraft?) {
        _pendingDraft.value = draft
    }

    fun clearPendingDraft() {
        _pendingDraft.value = null
        _pendingReturnRoute.value = null
    }

    fun setLanguage(language: AppLanguage) {
        viewModelScope.launch {
            repository.setLanguage(language)
        }
    }

    fun setThemeMode(mode: ThemeMode) {
        viewModelScope.launch {
            repository.setThemeMode(mode)
        }
    }

    fun logout() {
        viewModelScope.launch {
            repository.logout()
            _sessionState.value = SessionState.Guest
            clearPendingDraft()
        }
    }

    class Factory(
        private val repository: RihlaRepository,
        private val errorReportQueue: ErrorReportQueueManager? = null,
    ) : ViewModelProvider.Factory {
        @Suppress("UNCHECKED_CAST")
        override fun <T : ViewModel> create(modelClass: Class<T>): T {
            return RihlaAppViewModel(repository, errorReportQueue) as T
        }
    }
}
