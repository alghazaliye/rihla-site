package com.aistudio.rihla.v2k9mx.ui

import android.app.Application
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.aistudio.rihla.v2k9mx.data.ApiResult
import com.aistudio.rihla.v2k9mx.data.BannerItem
import com.aistudio.rihla.v2k9mx.data.BookingItem
import com.aistudio.rihla.v2k9mx.data.CityItem
import com.aistudio.rihla.v2k9mx.data.CompanyItem
import com.aistudio.rihla.v2k9mx.data.DefaultPhoneCountries
import com.aistudio.rihla.v2k9mx.data.HayyaApiClient
import com.aistudio.rihla.v2k9mx.data.LoginMethodsConfig
import com.aistudio.rihla.v2k9mx.data.LoginOutcome
import com.aistudio.rihla.v2k9mx.data.NotificationItem
import com.aistudio.rihla.v2k9mx.data.OtpChallenge
import com.aistudio.rihla.v2k9mx.data.PhoneCountry
import com.aistudio.rihla.v2k9mx.data.RegistrationSettings
import com.aistudio.rihla.v2k9mx.data.SessionStore
import com.aistudio.rihla.v2k9mx.data.TripItem
import com.aistudio.rihla.v2k9mx.data.UserProfile
import com.aistudio.rihla.v2k9mx.data.normalizeE164Phone
import com.aistudio.rihla.v2k9mx.data.toAsciiDigits
import com.aistudio.rihla.v2k9mx.data.validatePasswordPolicy
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

enum class BottomTab { HOME, BOOKINGS, ACCOUNT }

enum class RegisterStage {
    CHOOSE_METHOD,
    ENTER_IDENTITY,
    VERIFY_OTP,
    COMPLETE_PROFILE
}

data class HayyaUiState(
    val activeTab: BottomTab = BottomTab.HOME,
    val showingTripResults: Boolean = false,
    val showingRegisterFlow: Boolean = false,
    val showingNotifications: Boolean = false,
    val isLoadingHome: Boolean = false,
    val isSearchingTrips: Boolean = false,
    val isAuthBusy: Boolean = false,
    val isLoadingBookings: Boolean = false,
    val banners: List<BannerItem> = emptyList(),
    val cities: List<CityItem> = emptyList(),
    val companies: List<CompanyItem> = emptyList(),
    val upcomingTrips: List<TripItem> = emptyList(),
    val searchResults: List<TripItem> = emptyList(),
    val bookings: List<BookingItem> = emptyList(),
    val notifications: List<NotificationItem> = emptyList(),
    val originCity: CityItem? = null,
    val destinationCity: CityItem? = null,
    val selectedBusType: String = "",
    val passengerCount: Int = 1,
    val travelDate: String = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date()),
    val currentUser: UserProfile? = null,
    val loginMethods: LoginMethodsConfig = LoginMethodsConfig(),
    val registrationSettings: RegistrationSettings = RegistrationSettings(),
    val phoneCountries: List<PhoneCountry> = DefaultPhoneCountries,
    val loginOtpChallenge: OtpChallenge? = null,
    val registerStage: RegisterStage = RegisterStage.CHOOSE_METHOD,
    val registerMethod: String = "",
    val registerVerifiedIdentity: String = "",
    val registerOtpChallenge: OtpChallenge? = null,
    val feedbackMessage: String? = null,
    val isFeedbackError: Boolean = false,
    val homeError: String? = null,
    val tripsError: String? = null,
    val bookingsError: String? = null
) {
    val availableBusTypes: List<String>
        get() = (
            companies.flatMap { it.busTypes } +
                upcomingTrips.map { it.busType } +
                searchResults.map { it.busType }
            )
            .map { it.trim() }
            .filter { it.isNotBlank() && !it.equals("null", ignoreCase = true) }
            .distinctBy { it.lowercase() }
            .sortedWith(compareBy { com.aistudio.rihla.v2k9mx.data.busTypeDisplayLabel(it) })
}

class MainViewModel(application: Application) : AndroidViewModel(application) {
    private val sessionStore = SessionStore(application.applicationContext)
    private val api = HayyaApiClient(sessionStore)

    private val _uiState = MutableStateFlow(HayyaUiState())
    val uiState: StateFlow<HayyaUiState> = _uiState.asStateFlow()

    init {
        refreshAll()
    }

    fun clearFeedback() {
        _uiState.update { it.copy(feedbackMessage = null, isFeedbackError = false) }
    }

    private fun showError(msg: String) {
        _uiState.update { it.copy(feedbackMessage = msg, isFeedbackError = true) }
    }

    private fun showInfo(msg: String) {
        _uiState.update { it.copy(feedbackMessage = msg, isFeedbackError = false) }
    }

    fun selectTab(tab: BottomTab) {
        _uiState.update {
            it.copy(
                activeTab = tab,
                showingTripResults = false,
                showingNotifications = false
            )
        }
        if (tab == BottomTab.BOOKINGS && _uiState.value.currentUser != null) {
            loadBookings()
        }
        if (tab == BottomTab.ACCOUNT) {
            refreshAuthConfig()
        }
    }

    fun openNotifications(open: Boolean) {
        _uiState.update { it.copy(showingNotifications = open) }
        if (open && _uiState.value.currentUser != null) {
            viewModelScope.launch {
                val res = api.getNotifications()
                if (res is ApiResult.Success) {
                    _uiState.update { it.copy(notifications = res.data) }
                }
            }
        }
    }

    fun closeTripResults() {
        _uiState.update { it.copy(showingTripResults = false, tripsError = null) }
    }

    fun refreshAll() {
        viewModelScope.launch {
            _uiState.update { it.copy(isLoadingHome = true, homeError = null) }
            api.checkHealth()
            val bannersJob = launch {
                val res = api.getBanners()
                if (res is ApiResult.Success) _uiState.update { it.copy(banners = res.data) }
            }
            val citiesJob = launch {
                when (val res = api.getCities()) {
                    is ApiResult.Success -> _uiState.update { it.copy(cities = res.data) }
                    is ApiResult.Failure -> _uiState.update { it.copy(homeError = res.message) }
                }
            }
            val companiesJob = launch {
                val res = api.getCompanies()
                if (res is ApiResult.Success) _uiState.update { it.copy(companies = res.data) }
            }
            val tripsJob = launch {
                val res = api.getUpcomingTrips()
                if (res is ApiResult.Success) _uiState.update { it.copy(upcomingTrips = res.data) }
            }
            val meJob = launch {
                val res = api.getCurrentUser()
                if (res is ApiResult.Success) _uiState.update { it.copy(currentUser = res.data) }
            }
            val authCfgJob = launch { loadAuthConfigInternal() }

            bannersJob.join()
            citiesJob.join()
            companiesJob.join()
            tripsJob.join()
            meJob.join()
            authCfgJob.join()
            _uiState.update { it.copy(isLoadingHome = false) }
        }
    }

    fun refreshAuthConfig() {
        viewModelScope.launch { loadAuthConfigInternal() }
    }

    private suspend fun loadAuthConfigInternal() {
        val methods = api.getLoginMethods()
        if (methods is ApiResult.Success) _uiState.update { it.copy(loginMethods = methods.data) }
        val reg = api.getRegistrationSettings()
        if (reg is ApiResult.Success) _uiState.update { it.copy(registrationSettings = reg.data) }
        val countries = api.getPhoneCountries()
        if (countries is ApiResult.Success) _uiState.update { it.copy(phoneCountries = countries.data) }
    }

    fun setOriginCity(city: CityItem) {
        _uiState.update { it.copy(originCity = city) }
    }

    fun setDestinationCity(city: CityItem) {
        _uiState.update { it.copy(destinationCity = city) }
    }

    fun swapCities() {
        _uiState.update { it.copy(originCity = it.destinationCity, destinationCity = it.originCity) }
    }

    fun setBusType(busType: String) {
        _uiState.update { it.copy(selectedBusType = busType) }
    }

    fun setPassengerCount(count: Int) {
        _uiState.update { it.copy(passengerCount = count.coerceIn(1, 12)) }
    }

    fun setTravelDate(date: String) {
        _uiState.update { it.copy(travelDate = date) }
    }

    fun searchTrips() {
        val state = _uiState.value
        val origin = state.originCity
        val dest = state.destinationCity
        viewModelScope.launch {
            _uiState.update {
                it.copy(
                    showingTripResults = true,
                    isSearchingTrips = true,
                    tripsError = null
                )
            }
            val result = if (origin != null && dest != null) {
                api.searchTrips(
                    originCityId = origin.id,
                    destinationCityId = dest.id,
                    date = state.travelDate,
                    busType = state.selectedBusType.ifBlank { null }
                )
            } else {
                when (val upcomingRes = api.getUpcomingTrips(limit = 30)) {
                    is ApiResult.Success -> {
                        val filterType = state.selectedBusType.trim()
                        val filtered = if (filterType.isBlank()) {
                            upcomingRes.data
                        } else {
                            upcomingRes.data.filter { it.busType.equals(filterType, ignoreCase = true) }
                        }
                        ApiResult.Success(filtered)
                    }
                    is ApiResult.Failure -> upcomingRes
                }
            }
            when (result) {
                is ApiResult.Success -> _uiState.update {
                    it.copy(isSearchingTrips = false, searchResults = result.data)
                }
                is ApiResult.Failure -> _uiState.update {
                    it.copy(isSearchingTrips = false, tripsError = result.message, searchResults = emptyList())
                }
            }
        }
    }

    fun loadBookings() {
        viewModelScope.launch {
            _uiState.update { it.copy(isLoadingBookings = true, bookingsError = null) }
            when (val res = api.getBookings()) {
                is ApiResult.Success -> _uiState.update {
                    it.copy(isLoadingBookings = false, bookings = res.data)
                }
                is ApiResult.Failure -> _uiState.update {
                    it.copy(isLoadingBookings = false, bookingsError = res.message)
                }
            }
        }
    }

    fun login(identifier: String, password: String) {
        if (identifier.isBlank() || password.isBlank()) {
            showError("يرجى إدخال بيانات الدخول وكلمة المرور.")
            return
        }
        viewModelScope.launch {
            _uiState.update { it.copy(isAuthBusy = true) }
            when (val res = api.login(identifier, password)) {
                is ApiResult.Success -> {
                    when (val outcome = res.data) {
                        is LoginOutcome.Authenticated -> {
                            _uiState.update {
                                it.copy(isAuthBusy = false, currentUser = outcome.user, loginOtpChallenge = null)
                            }
                            showInfo("تم تسجيل الدخول بنجاح.")
                            loadBookings()
                        }
                        is LoginOutcome.OtpRequired -> {
                            _uiState.update {
                                it.copy(isAuthBusy = false, loginOtpChallenge = outcome.challenge)
                            }
                        }
                    }
                }
                is ApiResult.Failure -> {
                    _uiState.update { it.copy(isAuthBusy = false) }
                    showError(res.message)
                }
            }
        }
    }

    fun verifyLoginOtp(code: String) {
        val challenge = _uiState.value.loginOtpChallenge ?: return
        val cleanCode = code.trim().toAsciiDigits()
        if (cleanCode.length !in 4..8 || !cleanCode.all { it in '0'..'9' }) {
            showError("أدخل رمز التحقق كاملًا.")
            return
        }
        viewModelScope.launch {
            _uiState.update { it.copy(isAuthBusy = true) }
            when (val res = api.verifyOtp(challenge.challengeId, cleanCode)) {
                is ApiResult.Success -> {
                    val user = res.data ?: (api.getCurrentUser() as? ApiResult.Success)?.data
                    if (user != null) {
                        _uiState.update {
                            it.copy(isAuthBusy = false, currentUser = user, loginOtpChallenge = null)
                        }
                        showInfo("تم التحقق وتسجيل الدخول بنجاح.")
                        loadBookings()
                    } else {
                        _uiState.update { it.copy(isAuthBusy = false) }
                        showError("تعذّر تحميل بيانات الحساب بعد التحقق. يرجى إعادة المحاولة.")
                    }
                }
                is ApiResult.Failure -> {
                    _uiState.update {
                        it.copy(
                            isAuthBusy = false,
                            loginOtpChallenge = if (res.code == "OTP_LOGIN_SESSION_EXPIRED" || res.code == "OTP_LOGIN_PASSWORD_REQUIRED") {
                                null
                            } else {
                                it.loginOtpChallenge
                            }
                        )
                    }
                    showError(res.message)
                }
            }
        }
    }

    fun cancelLoginOtp() {
        _uiState.update { it.copy(loginOtpChallenge = null) }
    }

    fun openRegisterFlow() {
        refreshAuthConfig()
        _uiState.update {
            it.copy(
                showingRegisterFlow = true,
                registerStage = RegisterStage.CHOOSE_METHOD,
                registerMethod = "",
                registerVerifiedIdentity = "",
                registerOtpChallenge = null
            )
        }
    }

    fun closeRegisterFlow() {
        _uiState.update {
            it.copy(
                showingRegisterFlow = false,
                registerStage = RegisterStage.CHOOSE_METHOD,
                registerOtpChallenge = null
            )
        }
    }

    fun selectRegisterMethod(method: String) {
        if (method == "google") {
            showInfo("تسجيل Google يتطلب تهيئة Google Client ID الأصلي في Android.")
            return
        }
        _uiState.update {
            it.copy(
                registerMethod = method,
                registerStage = RegisterStage.ENTER_IDENTITY,
                registerOtpChallenge = null
            )
        }
    }

    fun registerBackStep() {
        val state = _uiState.value
        when (state.registerStage) {
            RegisterStage.CHOOSE_METHOD -> closeRegisterFlow()
            RegisterStage.ENTER_IDENTITY -> _uiState.update { it.copy(registerStage = RegisterStage.CHOOSE_METHOD) }
            RegisterStage.VERIFY_OTP -> _uiState.update { it.copy(registerStage = RegisterStage.ENTER_IDENTITY) }
            RegisterStage.COMPLETE_PROFILE -> _uiState.update { it.copy(registerStage = RegisterStage.ENTER_IDENTITY) }
        }
    }

    fun submitRegisterIdentity(email: String, dialCode: String, localPhone: String) {
        val method = _uiState.value.registerMethod
        val normalizedIdentity = if (method == "phone") {
            val e164 = normalizeE164Phone(dialCode, localPhone)
            if (e164.length < 9) {
                showError("يرجى إدخال رقم هاتف صحيح.")
                return
            }
            e164
        } else {
            val cleaned = email.trim()
            if (!cleaned.contains("@") || !cleaned.contains(".")) {
                showError("يرجى إدخال بريد إلكتروني صحيح.")
                return
            }
            cleaned
        }

        viewModelScope.launch {
            _uiState.update { it.copy(isAuthBusy = true) }
            val res = if (method == "phone") {
                api.startRegistrationIdentity(method = "phone", phone = normalizedIdentity)
            } else {
                api.startRegistrationIdentity(method = "email", email = normalizedIdentity)
            }
            when (res) {
                is ApiResult.Success -> {
                    val ch = res.data
                    _uiState.update {
                        it.copy(
                            isAuthBusy = false,
                            registerVerifiedIdentity = normalizedIdentity,
                            registerOtpChallenge = if (ch.otpSkipped) null else ch,
                            registerStage = if (ch.otpSkipped) RegisterStage.COMPLETE_PROFILE else RegisterStage.VERIFY_OTP
                        )
                    }
                    if (ch.otpSkipped) {
                        showInfo("تم تجاوز OTP بناءً على إعدادات لوحة التحكم. أكمل بيانات حسابك.")
                    }
                }
                is ApiResult.Failure -> {
                    _uiState.update { it.copy(isAuthBusy = false) }
                    if (res.code == "METHOD_REGISTRATION_DISABLED" || res.code == "GOOGLE_REGISTRATION_DISABLED") {
                        loadAuthConfigInternal()
                        _uiState.update { it.copy(registerStage = RegisterStage.CHOOSE_METHOD) }
                    }
                    showError(res.message)
                }
            }
        }
    }

    fun verifyRegisterOtp(code: String) {
        val challenge = _uiState.value.registerOtpChallenge ?: return
        val cleanCode = code.trim().toAsciiDigits()
        if (cleanCode.length !in 4..8 || !cleanCode.all { it in '0'..'9' }) {
            showError("يرجى إدخال رمز التحقق كاملًا.")
            return
        }
        viewModelScope.launch {
            _uiState.update { it.copy(isAuthBusy = true) }
            when (val res = api.verifyOtp(challenge.challengeId, cleanCode)) {
                is ApiResult.Success -> _uiState.update {
                    it.copy(isAuthBusy = false, registerStage = RegisterStage.COMPLETE_PROFILE)
                }
                is ApiResult.Failure -> {
                    _uiState.update { it.copy(isAuthBusy = false) }
                    showError(res.message)
                }
            }
        }
    }

    fun completeRegistration(
        fullName: String,
        optionalPhone: String,
        password: String,
        passwordConfirmation: String
    ) {
        val state = _uiState.value
        if (fullName.trim().length < 2) {
            showError("يرجى إدخال الاسم الكامل.")
            return
        }
        val pwErr = validatePasswordPolicy(password, state.registrationSettings)
        if (pwErr != null) {
            showError(pwErr)
            return
        }
        if (password != passwordConfirmation) {
            showError("كلمتا المرور غير متطابقتين.")
            return
        }

        viewModelScope.launch {
            _uiState.update { it.copy(isAuthBusy = true) }
            val res = api.completeRegistration(
                method = state.registerMethod,
                fullName = fullName,
                verifiedIdentity = state.registerVerifiedIdentity,
                optionalPhone = if (state.registerMethod == "phone") "" else optionalPhone,
                password = password,
                passwordConfirmation = passwordConfirmation
            )
            when (res) {
                is ApiResult.Success -> {
                    _uiState.update {
                        it.copy(
                            isAuthBusy = false,
                            currentUser = res.data,
                            showingRegisterFlow = false,
                            registerStage = RegisterStage.CHOOSE_METHOD,
                            registerOtpChallenge = null
                        )
                    }
                    showInfo("تم إنشاء حسابك بنجاح! مرحبًا بك في هيا نسافر.")
                    loadBookings()
                }
                is ApiResult.Failure -> {
                    _uiState.update {
                        it.copy(
                            isAuthBusy = false,
                            registerStage = if (res.code == "REGISTRATION_VERIFICATION_REQUIRED" ||
                                res.code == "REGISTRATION_VERIFICATION_MISMATCH"
                            ) {
                                RegisterStage.ENTER_IDENTITY
                            } else {
                                it.registerStage
                            }
                        )
                    }
                    showError(res.message)
                }
            }
        }
    }

    fun setCurrentUser(user: UserProfile) {
        _uiState.update { it.copy(currentUser = user) }
    }

    fun logout() {
        viewModelScope.launch {
            _uiState.update { it.copy(isAuthBusy = true) }
            api.logout()
            _uiState.update {
                it.copy(isAuthBusy = false, currentUser = null, bookings = emptyList(), notifications = emptyList())
            }
            showInfo("تم تسجيل الخروج.")
        }
    }
}
