package com.example.ui.viewmodel

import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.viewModelScope
import com.example.core.network.ApiError
import com.example.core.network.ApiResult
import com.example.core.validation.Validators
import com.example.data.repository.LoginOutcome
import com.example.data.repository.RihlaRepository
import com.example.domain.model.CityOption
import com.example.domain.model.CountryOption
import com.example.domain.model.OtpChallenge
import com.example.domain.model.OtpChannel
import com.example.domain.model.OtpPurpose
import com.example.domain.model.RegisterDraft
import com.example.domain.model.RegistrationSettings
import com.example.domain.model.UserProfile
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch

data class LoginUiState(
    val identifier: String = "",
    val password: String = "",
    val isPasswordVisible: Boolean = false,
    val isLoading: Boolean = false,
    val identifierError: String? = null,
    val passwordError: String? = null,
    val bannerError: String? = null,
)

data class RegisterUiState(
    val draft: RegisterDraft = RegisterDraft(),
    val registrationSettings: RegistrationSettings = RegistrationSettings(),
    val isPasswordVisible: Boolean = false,
    val isConfirmPasswordVisible: Boolean = false,
    val countries: List<CountryOption> = emptyList(),
    val cities: List<CityOption> = emptyList(),
    val isLoadingLocations: Boolean = false,
    val locationsError: String? = null,
    val isSubmitting: Boolean = false,
    val fieldErrors: Map<String, String> = emptyMap(),
    val bannerError: String? = null,
)

data class ForgotPasswordUiState(
    val identifier: String = "",
    val isSubmitting: Boolean = false,
    val identifierError: String? = null,
    val bannerError: String? = null,
)

data class OtpUiState(
    val challenge: OtpChallenge? = null,
    val code: String = "",
    val channels: List<OtpChannel> = emptyList(),
    val selectedChannel: String = "",
    val remainingSeconds: Int = 0,
    val isVerifying: Boolean = false,
    val isResending: Boolean = false,
    val pendingDeviceTrust: Boolean = false,
    val codeError: String? = null,
    val bannerError: String? = null,
)

data class ResetPasswordUiState(
    val challengeId: String = "",
    val newPassword: String = "",
    val confirmPassword: String = "",
    val showNewPassword: Boolean = false,
    val showConfirmPassword: Boolean = false,
    val isSubmitting: Boolean = false,
    val registrationSettings: RegistrationSettings = RegistrationSettings(),
    val newPasswordError: String? = null,
    val confirmPasswordError: String? = null,
    val bannerError: String? = null,
    val isSuccess: Boolean = false,
)

data class PendingProfilePhoto(
    val bytes: ByteArray,
    val fileName: String,
    val mimeType: String,
) {
    override fun equals(other: Any?): Boolean {
        if (this === other) return true
        if (other !is PendingProfilePhoto) return false
        return bytes.contentEquals(other.bytes) &&
            fileName == other.fileName &&
            mimeType == other.mimeType
    }

    override fun hashCode(): Int {
        var result = bytes.contentHashCode()
        result = 31 * result + fileName.hashCode()
        result = 31 * result + mimeType.hashCode()
        return result
    }
}

data class EditProfileUiState(
    val fullName: String = "",
    val email: String = "",
    val phoneCountryCode: String = "+966",
    val phone: String = "",
    val newPassword: String = "",
    val showNewPassword: Boolean = false,
    val currentImageUrl: String? = null,
    val pendingPhoto: PendingProfilePhoto? = null,
    val isSaving: Boolean = false,
    val isUploadingImage: Boolean = false,
    val registrationSettings: RegistrationSettings = RegistrationSettings(),
    val fieldErrors: Map<String, String> = emptyMap(),
    val bannerError: String? = null,
    val successMessage: String? = null,
) {
    val hasPendingPhoto: Boolean get() = pendingPhoto != null
}

class AuthViewModel(
    private val repository: RihlaRepository,
) : ViewModel() {

    private val _loginState = MutableStateFlow(LoginUiState())
    val loginState: StateFlow<LoginUiState> = _loginState.asStateFlow()

    private val _registerState = MutableStateFlow(RegisterUiState())
    val registerState: StateFlow<RegisterUiState> = _registerState.asStateFlow()

    private val _forgotState = MutableStateFlow(ForgotPasswordUiState())
    val forgotState: StateFlow<ForgotPasswordUiState> = _forgotState.asStateFlow()

    private val _otpState = MutableStateFlow(OtpUiState())
    val otpState: StateFlow<OtpUiState> = _otpState.asStateFlow()

    private val _resetState = MutableStateFlow(ResetPasswordUiState())
    val resetState: StateFlow<ResetPasswordUiState> = _resetState.asStateFlow()

    private val _editProfileState = MutableStateFlow(EditProfileUiState())
    val editProfileState: StateFlow<EditProfileUiState> = _editProfileState.asStateFlow()

    private var otpTimerJob: Job? = null

    fun onLoginIdentifierChange(value: String) {
        _loginState.update { it.copy(identifier = value, identifierError = null, bannerError = null) }
    }

    fun onLoginPasswordChange(value: String) {
        _loginState.update { it.copy(password = value, passwordError = null, bannerError = null) }
    }

    fun toggleLoginPasswordVisibility() {
        _loginState.update { it.copy(isPasswordVisible = !it.isPasswordVisible) }
    }

    fun submitLogin(
        isArabic: Boolean,
        onAuthenticated: (UserProfile?) -> Unit,
        onOtpRequired: (OtpChallenge) -> Unit,
    ) {
        val current = _loginState.value
        if (current.isLoading) return

        val idErr = if (current.identifier.trim().isEmpty()) {
            if (isArabic) "أدخل البريد الإلكتروني أو اسم المستخدم" else "Enter email or username"
        } else null
        val passErr = if (current.password.isEmpty()) {
            if (isArabic) "أدخل كلمة المرور" else "Enter password"
        } else null

        if (idErr != null || passErr != null) {
            _loginState.update { it.copy(identifierError = idErr, passwordError = passErr) }
            return
        }

        viewModelScope.launch {
            _loginState.update { it.copy(isLoading = true, bannerError = null) }
            when (val res = repository.login(current.identifier, current.password)) {
                is ApiResult.Success -> {
                    when (val outcome = res.data) {
                        is LoginOutcome.Authenticated -> {
                            handlePostAuthDeviceCheck(
                                identifier = current.identifier.trim(),
                                user = outcome.user,
                                isArabic = isArabic,
                                onAuthenticated = { u ->
                                    _loginState.update { it.copy(isLoading = false) }
                                    onAuthenticated(u)
                                },
                                onOtpRequired = { challenge ->
                                    _loginState.update { it.copy(isLoading = false) }
                                    onOtpRequired(challenge)
                                },
                                onBlockedError = { msg ->
                                    _loginState.update { it.copy(isLoading = false, bannerError = msg) }
                                },
                            )
                        }
                        is LoginOutcome.OtpRequired -> {
                            _loginState.update { it.copy(isLoading = false) }
                            startOtpChallenge(outcome.challenge, pendingDeviceTrust = true)
                            onOtpRequired(outcome.challenge)
                        }
                    }
                }
                is ApiResult.Error -> {
                    val err = res.error
                    val fieldMap = (err as? ApiError.ValidationError)?.fieldErrors.orEmpty()
                    _loginState.update {
                        it.copy(
                            isLoading = false,
                            identifierError = fieldMap["identifier"] ?: fieldMap["email"],
                            passwordError = fieldMap["password"],
                            bannerError = err.userMessage,
                        )
                    }
                }
            }
        }
    }

    private suspend fun handlePostAuthDeviceCheck(
        identifier: String,
        user: UserProfile?,
        isArabic: Boolean,
        onAuthenticated: (UserProfile?) -> Unit,
        onOtpRequired: (OtpChallenge) -> Unit,
        onBlockedError: (String) -> Unit,
    ) {
        val statusRes = runCatching { repository.getAppStatus() }.getOrNull()
        val policyEnabled = (statusRes as? ApiResult.Success)?.data?.trustedDevicePolicy?.trustedDevicesEnabled == true
        val devStatusRes = runCatching { repository.checkDeviceStatus() }.getOrNull()
        val devStatus = (devStatusRes as? ApiResult.Success)?.data
        if (devStatus?.blocked == true) {
            runCatching { repository.logout() }
            onBlockedError(
                if (isArabic) "هذا الجهاز محظور من الدخول. يرجى التواصل مع الدعم."
                else "This device is blocked from signing in. Please contact support.",
            )
            return
        }
        val needsDeviceOtp = devStatus?.requiresOtp == true &&
            (policyEnabled || devStatus.policy.trustedDevicesEnabled || devStatus.policy.requireOtpNewDevice)
        if (needsDeviceOtp && identifier.isNotBlank()) {
            when (val otpRes = repository.requestOtp(identifier, OtpPurpose.LOGIN, null)) {
                is ApiResult.Success -> {
                    startOtpChallenge(otpRes.data, pendingDeviceTrust = true)
                    onOtpRequired(otpRes.data)
                    return
                }
                is ApiResult.Error -> {
                    if (devStatus?.policy?.requireOtpNewDevice == true) {
                        onBlockedError(otpRes.error.userMessage)
                        return
                    }
                }
            }
        }
        if (policyEnabled && devStatus != null && !devStatus.trusted) {
            runCatching { repository.trustCurrentDevice() }
        }
        onAuthenticated(user)
    }

    fun requestLoginOtp(
        isArabic: Boolean,
        onOtpChallengeReady: (OtpChallenge) -> Unit,
    ) {
        val current = _loginState.value
        if (current.isLoading) return
        if (current.identifier.trim().isEmpty()) {
            _loginState.update {
                it.copy(
                    identifierError = if (isArabic) "أدخل البريد أو الهاتف أولًا لطلب رمز الدخول" else "Enter email or phone first",
                )
            }
            return
        }
        viewModelScope.launch {
            _loginState.update { it.copy(isLoading = true, bannerError = null) }
            when (val res = repository.requestOtp(current.identifier, OtpPurpose.LOGIN, null)) {
                is ApiResult.Success -> {
                    _loginState.update { it.copy(isLoading = false) }
                    startOtpChallenge(res.data)
                    onOtpChallengeReady(res.data)
                }
                is ApiResult.Error -> {
                    _loginState.update { it.copy(isLoading = false, bannerError = res.error.userMessage) }
                }
            }
        }
    }

    fun loadRegistrationSettings() {
        viewModelScope.launch {
            when (val res = repository.getRegistrationSettings()) {
                is ApiResult.Success -> {
                    _registerState.update { it.copy(registrationSettings = res.data) }
                    _resetState.update { it.copy(registrationSettings = res.data) }
                    _editProfileState.update { it.copy(registrationSettings = res.data) }
                }
                is ApiResult.Error -> Unit
            }
        }
    }

    fun loadRegistrationLocations() {
        viewModelScope.launch {
            _registerState.update { it.copy(isLoadingLocations = true, locationsError = null) }
            when (val res = repository.getCountries()) {
                is ApiResult.Success -> {
                    val countries = res.data
                    val currentDraft = _registerState.value.draft
                    val defaultCountry = countries.firstOrNull {
                        it.phoneCode.equals(currentDraft.phoneCountryCode, ignoreCase = true)
                    } ?: countries.firstOrNull()
                    _registerState.update { state ->
                        val nextDraft = if (state.draft.countryId.isBlank() && defaultCountry != null) {
                            state.draft.copy(countryId = defaultCountry.id, countryName = defaultCountry.name)
                        } else {
                            state.draft
                        }
                        state.copy(
                            countries = countries,
                            draft = nextDraft,
                            isLoadingLocations = false,
                        )
                    }
                    if (defaultCountry != null && _registerState.value.draft.cityId.isBlank()) {
                        when (val citiesRes = repository.getCities(defaultCountry.id)) {
                            is ApiResult.Success -> {
                                val cities = citiesRes.data
                                val defaultCity = cities.firstOrNull()
                                _registerState.update { state ->
                                    state.copy(
                                        cities = cities,
                                        draft = if (state.draft.cityId.isBlank() && defaultCity != null) {
                                            state.draft.copy(cityId = defaultCity.id, cityName = defaultCity.name)
                                        } else {
                                            state.draft
                                        },
                                    )
                                }
                            }
                            is ApiResult.Error -> Unit
                        }
                    }
                }
                is ApiResult.Error -> {
                    _registerState.update {
                        it.copy(isLoadingLocations = false, locationsError = null)
                    }
                }
            }
        }
    }

    fun selectCountry(country: CountryOption) {
        _registerState.update {
            it.copy(
                draft = it.draft.copy(
                    countryId = country.id,
                    countryName = country.name,
                    phoneCountryCode = country.phoneCode.ifBlank { it.draft.phoneCountryCode },
                    cityId = "",
                    cityName = "",
                ),
                fieldErrors = it.fieldErrors - "country" - "city",
            )
        }
        viewModelScope.launch {
            when (val res = repository.getCities(country.id)) {
                is ApiResult.Success -> _registerState.update { it.copy(cities = res.data) }
                is ApiResult.Error -> _registerState.update { it.copy(locationsError = res.error.userMessage) }
            }
        }
    }

    fun selectCity(city: CityOption) {
        _registerState.update {
            it.copy(
                draft = it.draft.copy(cityId = city.id, cityName = city.name),
                fieldErrors = it.fieldErrors - "city",
            )
        }
    }

    fun updateRegisterDraft(transform: (RegisterDraft) -> RegisterDraft) {
        _registerState.update {
            it.copy(draft = transform(it.draft), bannerError = null, fieldErrors = emptyMap())
        }
    }

    fun toggleRegisterPasswordVisibility() {
        _registerState.update { it.copy(isPasswordVisible = !it.isPasswordVisible) }
    }

    fun toggleRegisterConfirmPasswordVisibility() {
        _registerState.update { it.copy(isConfirmPasswordVisible = !it.isConfirmPasswordVisible) }
    }

    fun clearRegisterDraft() {
        _registerState.update {
            it.copy(
                draft = RegisterDraft(),
                isPasswordVisible = false,
                isConfirmPasswordVisible = false,
                fieldErrors = emptyMap(),
                bannerError = null,
            )
        }
    }

    fun submitRegisterWithOtp(
        isArabic: Boolean,
        channel: String? = null,
        onOtpRequired: (OtpChallenge) -> Unit,
    ) {
        val state = _registerState.value
        if (state.isSubmitting) return
        val draft = state.draft
        val errors = validateRegisterDraft(draft, isArabic)
        if (errors.isNotEmpty()) {
            _registerState.update { it.copy(fieldErrors = errors) }
            return
        }

        viewModelScope.launch {
            _registerState.update { it.copy(isSubmitting = true, bannerError = null) }
            when (
                val res = repository.requestRegistrationOtp(
                    fullName = draft.fullName,
                    phoneCountryCode = draft.phoneCountryCode,
                    phone = draft.phone,
                    countryId = draft.countryId,
                    cityId = draft.cityId,
                    email = draft.email,
                    password = draft.password,
                    channel = channel,
                )
            ) {
                is ApiResult.Success -> {
                    _registerState.update { it.copy(isSubmitting = false) }
                    startOtpChallenge(res.data)
                    onOtpRequired(res.data)
                }
                is ApiResult.Error -> {
                    val err = res.error
                    val serverFields = (err as? ApiError.ValidationError)?.fieldErrors.orEmpty()
                    _registerState.update {
                        it.copy(
                            isSubmitting = false,
                            fieldErrors = serverFields,
                            bannerError = err.userMessage,
                        )
                    }
                }
            }
        }
    }

    private fun validateRegisterDraft(draft: RegisterDraft, isArabic: Boolean): Map<String, String> {
        val settings = _registerState.value.registrationSettings
        val errors = mutableMapOf<String, String>()
        if (settings.fullNameRequired && draft.fullName.trim().length < 3) {
            errors["full_name"] = if (isArabic) "أدخل الاسم الكامل (3 أحرف على الأقل)" else "Enter full name (min 3 chars)"
        }
        if (settings.phoneVisible && (settings.phoneRequired || draft.phone.isNotBlank()) && !Validators.isValidPhone(draft.phone)) {
            errors["phone"] = if (isArabic) "أدخل رقم هاتف صحيح" else "Enter valid phone number"
        }
        if (settings.emailVisible && (settings.emailRequired || draft.email.isNotBlank()) && !Validators.isValidEmail(draft.email)) {
            errors["email"] = if (isArabic) "أدخل بريدًا إلكترونيًا صحيحًا" else "Enter valid email address"
        }
        Validators.validatePasswordWithPolicy(draft.password, settings, isArabic)?.let {
            errors["password"] = it
        }
        if (draft.confirmPassword.isEmpty()) {
            errors["confirm_password"] = if (isArabic) "يرجى تأكيد الرمز السري" else "Please confirm your password"
        } else if (draft.password != draft.confirmPassword) {
            errors["confirm_password"] = if (isArabic) "حقلتا الرمز السري غير متطابقتين" else "Passwords do not match"
        }
        return errors
    }

    fun submitRegister(
        isArabic: Boolean,
        onAuthenticated: (UserProfile?) -> Unit,
        onOtpRequired: (OtpChallenge) -> Unit,
    ) {
        val state = _registerState.value
        if (state.isSubmitting) return
        val draft = state.draft
        val errors = validateRegisterDraft(draft, isArabic)

        if (errors.isNotEmpty()) {
            _registerState.update { it.copy(fieldErrors = errors) }
            return
        }

        viewModelScope.launch {
            _registerState.update { it.copy(isSubmitting = true, bannerError = null) }
            val result = if (draft.username.isNotBlank()) {
                repository.registerWithUsername(
                    fullName = draft.fullName,
                    username = draft.username,
                    phoneCountryCode = draft.phoneCountryCode,
                    phone = draft.phone,
                    countryId = draft.countryId,
                    cityId = draft.cityId,
                    email = draft.email,
                    password = draft.password,
                )
            } else {
                repository.register(
                    fullName = draft.fullName,
                    phoneCountryCode = draft.phoneCountryCode,
                    phone = draft.phone,
                    countryId = draft.countryId,
                    cityId = draft.cityId,
                    email = draft.email,
                    password = draft.password,
                )
            }
            when (result) {
                is ApiResult.Success -> {
                    when (val outcome = result.data) {
                        is LoginOutcome.Authenticated -> {
                            val idForOtp = draft.email.ifBlank { draft.phone }.ifBlank { draft.username }
                            handlePostAuthDeviceCheck(
                                identifier = idForOtp,
                                user = outcome.user,
                                isArabic = isArabic,
                                onAuthenticated = { u ->
                                    _registerState.update { it.copy(isSubmitting = false) }
                                    clearRegisterDraft()
                                    onAuthenticated(u)
                                },
                                onOtpRequired = { ch ->
                                    _registerState.update { it.copy(isSubmitting = false) }
                                    clearRegisterDraft()
                                    onOtpRequired(ch)
                                },
                                onBlockedError = { msg ->
                                    _registerState.update { it.copy(isSubmitting = false, bannerError = msg) }
                                },
                            )
                        }
                        is LoginOutcome.OtpRequired -> {
                            _registerState.update { it.copy(isSubmitting = false) }
                            startOtpChallenge(outcome.challenge, pendingDeviceTrust = true)
                            onOtpRequired(outcome.challenge)
                        }
                    }
                }
                is ApiResult.Error -> {
                    val err = result.error
                    val serverFields = (err as? ApiError.ValidationError)?.fieldErrors.orEmpty()
                    _registerState.update {
                        it.copy(
                            isSubmitting = false,
                            fieldErrors = serverFields,
                            bannerError = err.userMessage,
                        )
                    }
                }
            }
        }
    }

    fun onForgotIdentifierChange(value: String) {
        _forgotState.update { it.copy(identifier = value, identifierError = null, bannerError = null) }
    }

    fun submitForgotPassword(
        isArabic: Boolean,
        onRecoveryChallenge: (OtpChallenge) -> Unit,
    ) {
        val current = _forgotState.value
        if (current.isSubmitting) return
        val trimmed = current.identifier.trim()
        if (trimmed.isEmpty() || (!Validators.isValidEmail(trimmed) && !Validators.isValidPhone(trimmed))) {
            _forgotState.update {
                it.copy(
                    identifierError = if (isArabic) "أدخل بريدًا إلكترونيًا أو رقم هاتف صحيحًا" else "Enter a valid email or phone",
                )
            }
            return
        }
        viewModelScope.launch {
            _forgotState.update { it.copy(isSubmitting = true, bannerError = null) }
            when (val res = repository.requestPasswordRecovery(trimmed)) {
                is ApiResult.Success -> {
                    _forgotState.update { it.copy(isSubmitting = false) }
                    startOtpChallenge(res.data)
                    onRecoveryChallenge(res.data)
                }
                is ApiResult.Error -> {
                    _forgotState.update { it.copy(isSubmitting = false, bannerError = res.error.userMessage) }
                }
            }
        }
    }

    fun startOtpChallenge(challenge: OtpChallenge, pendingDeviceTrust: Boolean = false) {
        _otpState.value = OtpUiState(
            challenge = challenge,
            channels = challenge.availableChannels,
            selectedChannel = challenge.channel,
            remainingSeconds = challenge.resendAfterSeconds,
            pendingDeviceTrust = pendingDeviceTrust,
        )
        startCountdown(challenge.resendAfterSeconds)
        viewModelScope.launch {
            when (val channelsRes = repository.getOtpChannels()) {
                is ApiResult.Success -> {
                    if (channelsRes.data.isNotEmpty()) {
                        _otpState.update { it.copy(channels = channelsRes.data) }
                    }
                }
                is ApiResult.Error -> Unit
            }
        }
    }

    private fun startCountdown(seconds: Int) {
        otpTimerJob?.cancel()
        if (seconds <= 0) return
        otpTimerJob = viewModelScope.launch {
            var remaining = seconds
            while (remaining > 0) {
                delay(1000L)
                remaining -= 1
                _otpState.update { it.copy(remainingSeconds = remaining) }
            }
        }
    }

    fun onOtpCodeChange(value: String) {
        val digitsOnly = value.filter { it.isDigit() }.take(8)
        _otpState.update { it.copy(code = digitsOnly, codeError = null, bannerError = null) }
    }

    fun onOtpChannelSelected(channelId: String) {
        _otpState.update { it.copy(selectedChannel = channelId) }
    }

    fun resendOtp() {
        val state = _otpState.value
        val challenge = state.challenge ?: return
        if (state.remainingSeconds > 0 || state.isResending) return
        viewModelScope.launch {
            _otpState.update { it.copy(isResending = true, bannerError = null) }
            val channel = state.selectedChannel.ifBlank { challenge.channel }
            when (val res = repository.resendOtpWithPurpose(challenge.challengeId, channel, challenge.purpose)) {
                is ApiResult.Success -> {
                    val refreshed = res.data.copy(purpose = challenge.purpose)
                    _otpState.update {
                        it.copy(
                            isResending = false,
                            challenge = refreshed,
                            channels = refreshed.availableChannels.ifEmpty { it.channels },
                            remainingSeconds = refreshed.resendAfterSeconds,
                        )
                    }
                    startCountdown(refreshed.resendAfterSeconds)
                }
                is ApiResult.Error -> {
                    _otpState.update { it.copy(isResending = false, bannerError = res.error.userMessage) }
                }
            }
        }
    }

    fun requestFieldVerification(
        field: String,
        value: String,
        channel: String? = null,
        onChallengeReady: (OtpChallenge) -> Unit,
        onError: (String) -> Unit,
    ) {
        viewModelScope.launch {
            when (val res = repository.requestFieldVerification(field, value, channel)) {
                is ApiResult.Success -> {
                    startOtpChallenge(res.data)
                    onChallengeReady(res.data)
                }
                is ApiResult.Error -> onError(res.error.userMessage)
            }
        }
    }

    fun verifyOtp(
        isArabic: Boolean,
        onAuthenticated: (UserProfile?) -> Unit,
        onRecoveryVerified: (String) -> Unit,
        onFieldVerified: ((UserProfile?) -> Unit)? = null,
    ) {
        val state = _otpState.value
        val challenge = state.challenge ?: return
        if (state.isVerifying) return

        if (!Validators.isValidOtp(state.code, challenge.codeMinLength, challenge.codeMaxLength)) {
            _otpState.update {
                it.copy(
                    codeError = if (isArabic) {
                        "أدخل رمزًا مكونًا من ${challenge.codeMinLength} إلى ${challenge.codeMaxLength} أرقام"
                    } else {
                        "Enter a ${challenge.codeMinLength}-${challenge.codeMaxLength} digit code"
                    },
                )
            }
            return
        }

        viewModelScope.launch {
            _otpState.update { it.copy(isVerifying = true, bannerError = null) }
            when (val res = repository.verifyOtp(challenge.challengeId, state.code, challenge.purpose)) {
                is ApiResult.Success -> {
                    if (state.pendingDeviceTrust ||
                        challenge.purpose == OtpPurpose.LOGIN ||
                        challenge.purpose == OtpPurpose.REGISTRATION
                    ) {
                        runCatching { repository.trustCurrentDevice() }
                    }
                    _otpState.update { it.copy(isVerifying = false) }
                    when (challenge.purpose) {
                        OtpPurpose.REGISTRATION -> {
                            clearRegisterDraft()
                            onAuthenticated(res.data)
                        }
                        OtpPurpose.LOGIN -> onAuthenticated(res.data)
                        OtpPurpose.PASSWORD_RECOVERY -> {
                            val loadedSettings = _registerState.value.registrationSettings
                            _resetState.value = ResetPasswordUiState(
                                challengeId = challenge.challengeId,
                                registrationSettings = loadedSettings,
                            )
                            if (!loadedSettings.isPolicyLoadedFromServer) {
                                loadRegistrationSettings()
                            }
                            onRecoveryVerified(challenge.challengeId)
                        }
                        OtpPurpose.VERIFICATION -> {
                            val refreshed = when (val me = repository.getCurrentUser()) {
                                is ApiResult.Success -> me.data
                                is ApiResult.Error -> res.data
                            }
                            if (onFieldVerified != null) {
                                onFieldVerified(refreshed)
                            } else {
                                onAuthenticated(refreshed)
                            }
                        }
                    }
                }
                is ApiResult.Error -> {
                    _otpState.update { it.copy(isVerifying = false, bannerError = res.error.userMessage) }
                }
            }
        }
    }

    fun updateResetPasswords(newPassword: String? = null, confirmPassword: String? = null) {
        _resetState.update {
            it.copy(
                newPassword = newPassword ?: it.newPassword,
                confirmPassword = confirmPassword ?: it.confirmPassword,
                newPasswordError = null,
                confirmPasswordError = null,
                bannerError = null,
            )
        }
    }

    fun toggleResetPasswordVisibility(isConfirm: Boolean) {
        _resetState.update {
            if (isConfirm) it.copy(showConfirmPassword = !it.showConfirmPassword)
            else it.copy(showNewPassword = !it.showNewPassword)
        }
    }

    fun submitResetPassword(isArabic: Boolean) {
        val state = _resetState.value
        if (state.isSubmitting) return

        val policySettings = if (state.registrationSettings.isPolicyLoadedFromServer) {
            state.registrationSettings
        } else {
            _registerState.value.registrationSettings
        }
        val passErr = Validators.validatePasswordWithPolicy(state.newPassword, policySettings, isArabic)
        val confirmErr = if (state.newPassword != state.confirmPassword) {
            if (isArabic) "كلمتا المرور غير متطابقتين" else "Passwords do not match"
        } else null

        if (passErr != null || confirmErr != null) {
            _resetState.update { it.copy(newPasswordError = passErr, confirmPasswordError = confirmErr) }
            return
        }

        viewModelScope.launch {
            _resetState.update { it.copy(isSubmitting = true, bannerError = null) }
            when (val res = repository.resetPassword(state.challengeId, state.newPassword)) {
                is ApiResult.Success -> _resetState.update { it.copy(isSubmitting = false, isSuccess = true) }
                is ApiResult.Error -> _resetState.update { it.copy(isSubmitting = false, bannerError = res.error.userMessage) }
            }
        }
    }

    fun initEditProfile(user: UserProfile?) {
        if (user == null) return
        _editProfileState.value = EditProfileUiState(
            fullName = user.fullName,
            email = user.email,
            phoneCountryCode = user.phoneCountryCode.ifBlank { "+966" },
            phone = user.phone,
            currentImageUrl = user.profileImageUrl,
            registrationSettings = _registerState.value.registrationSettings,
        )
        loadRegistrationSettings()
    }

    fun updateEditProfileFields(
        fullName: String? = null,
        email: String? = null,
        phoneCode: String? = null,
        phone: String? = null,
        newPassword: String? = null,
    ) {
        _editProfileState.update {
            it.copy(
                fullName = fullName ?: it.fullName,
                email = email ?: it.email,
                phoneCountryCode = phoneCode ?: it.phoneCountryCode,
                phone = phone ?: it.phone,
                newPassword = newPassword ?: it.newPassword,
                fieldErrors = emptyMap(),
                bannerError = null,
                successMessage = null,
            )
        }
    }

    fun toggleEditPasswordVisibility() {
        _editProfileState.update { it.copy(showNewPassword = !it.showNewPassword) }
    }

    fun stageProfilePhoto(
        bytes: ByteArray,
        fileName: String,
        mimeType: String,
        isArabic: Boolean,
    ) {
        val validationError = Validators.validateReceiptAttachment(
            mimeType = mimeType,
            sizeBytes = bytes.size.toLong(),
            allowedMimeTypes = listOf("image/jpeg", "image/png", "image/webp"),
            maxBytes = 2L * 1024L * 1024L,
            isArabic = isArabic,
        )
        if (validationError != null) {
            _editProfileState.update { it.copy(bannerError = validationError) }
            return
        }
        _editProfileState.update {
            it.copy(
                pendingPhoto = PendingProfilePhoto(
                    bytes = bytes,
                    fileName = fileName.ifBlank { "profile.jpg" },
                    mimeType = mimeType.ifBlank { "image/jpeg" },
                ),
                bannerError = null,
                successMessage = null,
            )
        }
    }

    fun clearPendingProfilePhoto() {
        _editProfileState.update { it.copy(pendingPhoto = null, bannerError = null) }
    }

    fun saveProfile(isArabic: Boolean, onUpdated: (UserProfile) -> Unit) {
        val state = _editProfileState.value
        if (state.isSaving || state.isUploadingImage) return
        val errors = mutableMapOf<String, String>()
        if (state.fullName.trim().length < 3) {
            errors["full_name"] = if (isArabic) "الاسم الكامل مطلوب" else "Full name is required"
        }
        if (!Validators.isValidEmail(state.email)) {
            errors["email"] = if (isArabic) "البريد الإلكتروني غير صحيح" else "Invalid email"
        }
        if (!Validators.isValidPhone(state.phone)) {
            errors["phone"] = if (isArabic) "رقم الهاتف غير صحيح" else "Invalid phone number"
        }
        if (state.newPassword.isNotEmpty()) {
            val policySettings = if (state.registrationSettings.isPolicyLoadedFromServer) {
                state.registrationSettings
            } else {
                _registerState.value.registrationSettings
            }
            Validators.validatePasswordWithPolicy(state.newPassword, policySettings, isArabic)?.let {
                errors["password"] = it
            }
        }

        if (errors.isNotEmpty()) {
            _editProfileState.update { it.copy(fieldErrors = errors) }
            return
        }

        viewModelScope.launch {
            var uploadedImageUrl: String? = null
            val staged = state.pendingPhoto
            _editProfileState.update {
                it.copy(
                    isSaving = true,
                    isUploadingImage = staged != null,
                    bannerError = null,
                    successMessage = null,
                )
            }

            if (staged != null) {
                when (val uploadRes = repository.uploadProfileImage(staged.bytes, staged.fileName, staged.mimeType)) {
                    is ApiResult.Success -> {
                        uploadedImageUrl = uploadRes.data.profileImageUrl
                        _editProfileState.update {
                            it.copy(
                                isUploadingImage = false,
                                currentImageUrl = uploadRes.data.profileImageUrl ?: it.currentImageUrl,
                                pendingPhoto = null,
                            )
                        }
                    }
                    is ApiResult.Error -> {
                        _editProfileState.update {
                            it.copy(
                                isSaving = false,
                                isUploadingImage = false,
                                bannerError = uploadRes.error.userMessage,
                            )
                        }
                        return@launch
                    }
                }
            }

            when (
                val res = repository.updateProfile(
                    fullName = state.fullName,
                    email = state.email,
                    phoneCountryCode = state.phoneCountryCode,
                    phone = state.phone,
                    newPassword = state.newPassword,
                )
            ) {
                is ApiResult.Success -> {
                    val finalProfile = if (!uploadedImageUrl.isNullOrBlank() && res.data.profileImageUrl.isNullOrBlank()) {
                        res.data.copy(profileImageUrl = uploadedImageUrl)
                    } else {
                        res.data
                    }
                    _editProfileState.update {
                        it.copy(
                            isSaving = false,
                            isUploadingImage = false,
                            newPassword = "",
                            currentImageUrl = finalProfile.profileImageUrl ?: it.currentImageUrl,
                            pendingPhoto = null,
                            successMessage = if (isArabic) "تم حفظ بيانات الحساب بنجاح" else "Profile updated successfully",
                        )
                    }
                    onUpdated(finalProfile)
                }
                is ApiResult.Error -> {
                    val fieldErrors = (res.error as? ApiError.ValidationError)?.fieldErrors.orEmpty()
                    _editProfileState.update {
                        it.copy(
                            isSaving = false,
                            isUploadingImage = false,
                            fieldErrors = fieldErrors,
                            bannerError = res.error.userMessage,
                        )
                    }
                }
            }
        }
    }

    fun uploadProfilePhoto(
        bytes: ByteArray,
        fileName: String,
        mimeType: String,
        isArabic: Boolean,
        onUpdated: (UserProfile) -> Unit,
    ) {
        val validationError = Validators.validateReceiptAttachment(
            mimeType = mimeType,
            sizeBytes = bytes.size.toLong(),
            allowedMimeTypes = listOf("image/jpeg", "image/png", "image/webp"),
            maxBytes = 2L * 1024L * 1024L,
            isArabic = isArabic,
        )
        if (validationError != null) {
            _editProfileState.update { it.copy(bannerError = validationError) }
            return
        }
        viewModelScope.launch {
            _editProfileState.update { it.copy(isUploadingImage = true, bannerError = null, successMessage = null) }
            when (val res = repository.uploadProfileImage(bytes, fileName, mimeType)) {
                is ApiResult.Success -> {
                    _editProfileState.update {
                        it.copy(
                            isUploadingImage = false,
                            currentImageUrl = res.data.profileImageUrl,
                            successMessage = if (isArabic) "تم تحديث صورة الحساب" else "Profile photo updated",
                        )
                    }
                    onUpdated(res.data)
                }
                is ApiResult.Error -> {
                    _editProfileState.update { it.copy(isUploadingImage = false, bannerError = res.error.userMessage) }
                }
            }
        }
    }

    class Factory(private val repository: RihlaRepository) : ViewModelProvider.Factory {
        @Suppress("UNCHECKED_CAST")
        override fun <T : ViewModel> create(modelClass: Class<T>): T {
            return AuthViewModel(repository) as T
        }
    }
}
