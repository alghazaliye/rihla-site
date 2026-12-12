package com.example.ui.viewmodel

import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.viewModelScope
import com.example.core.config.NetworkConfig
import com.example.core.network.ApiResult
import com.example.data.repository.RihlaRepository
import com.example.domain.model.AppLanguage
import com.example.domain.model.BackendConfigStatus
import com.example.domain.model.PendingBookingDraft
import com.example.domain.model.ThemeMode
import com.example.domain.model.UserProfile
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
) : ViewModel() {

    val language: StateFlow<AppLanguage> = repository.languageFlow
        .stateIn(viewModelScope, SharingStarted.Eagerly, AppLanguage.ARABIC)

    val themeMode: StateFlow<ThemeMode> = repository.themeModeFlow
        .stateIn(viewModelScope, SharingStarted.Eagerly, ThemeMode.SYSTEM)

    private val _sessionState = MutableStateFlow<SessionState>(SessionState.Checking)
    val sessionState: StateFlow<SessionState> = _sessionState.asStateFlow()

    private val _splashError = MutableStateFlow<String?>(null)
    val splashError: StateFlow<String?> = _splashError.asStateFlow()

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
            when (val me = repository.getCurrentUser()) {
                is ApiResult.Success -> _sessionState.value = SessionState.Authenticated(me.data)
                is ApiResult.Error -> _sessionState.value = SessionState.Guest
            }
        }
    }

    fun onAuthenticated(user: UserProfile?) {
        _sessionExpiredMessage.value = null
        if (user != null) {
            _sessionState.value = SessionState.Authenticated(user)
        } else {
            viewModelScope.launch {
                when (val me = repository.getCurrentUser()) {
                    is ApiResult.Success -> _sessionState.value = SessionState.Authenticated(me.data)
                    is ApiResult.Error -> _sessionState.value = SessionState.Guest
                }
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

    class Factory(private val repository: RihlaRepository) : ViewModelProvider.Factory {
        @Suppress("UNCHECKED_CAST")
        override fun <T : ViewModel> create(modelClass: Class<T>): T {
            return RihlaAppViewModel(repository) as T
        }
    }
}
