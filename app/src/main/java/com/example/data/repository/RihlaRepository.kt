package com.example.data.repository

import com.example.core.config.NetworkConfig
import com.example.core.network.ApiError
import com.example.core.network.ApiErrorMapper
import com.example.core.network.ApiResult
import com.example.core.network.QueuedErrorReport
import com.example.core.network.RetrofitProvider
import com.example.core.network.RihlaCookieJar
import com.example.core.network.RihlaNetLog
import com.example.core.security.SessionStorage
import com.example.core.validation.Validators
import com.example.data.remote.RihlaApiService
import com.example.data.remote.dto.ApiEnvelope
import com.example.data.remote.dto.AuthResponseDto
import com.example.data.remote.dto.BankAccountDto
import com.example.data.remote.dto.BookingRequestEnvelopeDto
import com.example.data.remote.dto.BookingReviewRequestDto
import com.example.data.remote.dto.CancelBookingRequestDto
import com.example.data.remote.dto.CompanyDto
import com.example.data.remote.dto.ContactMessageRequestDto
import com.example.data.remote.dto.CreateBookingRequestDto
import com.example.data.remote.dto.CreateBookingRequestItemDto
import com.example.data.remote.dto.CustomerProfileUpdateDto
import com.example.data.remote.dto.EmptyEnvelopeDto
import com.example.data.remote.dto.LanguageSetRequestDto
import com.example.data.remote.dto.LoginRequestDto
import com.example.data.remote.dto.OtpChannelsPayloadDto
import com.example.data.remote.dto.OtpRequestDto
import com.example.data.remote.dto.OtpResendDto
import com.example.data.remote.dto.OtpVerifyDto
import com.example.data.remote.dto.PassengerRequestDto
import com.example.data.remote.dto.PaymentChannelDto
import com.example.data.remote.dto.RegisterRequestDto
import com.example.data.remote.dto.RegistrationOtpRequestDto
import com.example.data.remote.dto.ResetPasswordRequestDto
import com.example.data.remote.dto.TokenExchangeRequestDto
import com.example.data.remote.dto.UpdateProfileRequestDto
import com.example.data.remote.dto.VerificationRequestDto
import com.example.domain.model.AndroidAppSettings
import com.example.domain.model.AppLanguage
import com.example.domain.model.AppNotification
import com.example.domain.model.AppSectionItem
import com.example.domain.model.AppStatusInfo
import com.example.domain.model.AppVersionInfo
import com.example.domain.model.BankAccountOption
import com.example.domain.model.BookingRecord
import com.example.domain.model.BookingRequestRecord
import com.example.domain.model.CityOption
import com.example.domain.model.CmsContactBranch
import com.example.domain.model.CmsMenuItem
import com.example.domain.model.CmsPageDetail
import com.example.domain.model.CmsPageSummary
import com.example.domain.model.ContactChannelOption
import com.example.domain.model.CountryOption
import com.example.domain.model.CurrencyOption
import com.example.domain.model.CustomerSavedProfile
import com.example.domain.model.ErrorReportResult
import com.example.domain.model.FeePolicy
import com.example.domain.model.GatewayProviderOption
import com.example.domain.model.HomeBannerElement
import com.example.domain.model.HostedPaymentAttempt
import com.example.domain.model.LanguageContextInfo
import com.example.domain.model.OtpChallenge
import com.example.domain.model.OtpChannel
import com.example.domain.model.OtpPurpose
import com.example.domain.model.PassengerFieldDef
import com.example.domain.model.PassengerFieldSchema
import com.example.domain.model.PassengerForm
import com.example.domain.model.PassportDocument
import com.example.domain.model.PassportRulesConfig
import com.example.domain.model.PaymentChannelOption
import com.example.domain.model.RegistrationSettings
import com.example.domain.model.RemoteSyncBundle
import com.example.domain.model.RouteSummary
import com.example.domain.model.SavedPassenger
import com.example.domain.model.SavedPassengerUpsert
import com.example.domain.model.SeatMap
import com.example.domain.model.StationOption
import com.example.domain.model.TaxSettings
import com.example.domain.model.ThemeMode
import com.example.domain.model.TicketRecord
import com.example.domain.model.TicketTemplate
import com.example.domain.model.TimezoneOption
import com.example.domain.model.TripDetail
import com.example.domain.model.TripDisplaySettings
import com.example.domain.model.TripSummary
import com.example.domain.model.TrustedDeviceItem
import com.example.domain.model.TrustedDeviceStatus
import com.example.domain.model.TrustedDeviceTrustResult
import com.example.domain.model.UserActivityItem
import com.example.domain.model.UserProfile
import com.example.domain.model.UserSessionItem
import com.example.domain.model.UserTimezoneInfo
import com.example.domain.model.VisaTypeOption
import com.squareup.moshi.Moshi
import com.squareup.moshi.Types
import kotlinx.coroutines.async
import kotlinx.coroutines.awaitAll
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flowOf
import okhttp3.MediaType.Companion.toMediaTypeOrNull
import okhttp3.MultipartBody
import okhttp3.RequestBody.Companion.toRequestBody
import retrofit2.Response

sealed class LoginOutcome {
    data class Authenticated(val user: UserProfile?) : LoginOutcome()
    data class OtpRequired(val challenge: OtpChallenge) : LoginOutcome()
}

interface RihlaRepository {
    val languageFlow: Flow<AppLanguage>
    suspend fun setLanguage(language: AppLanguage)
    suspend fun hasExplicitLanguage(): Boolean = true
    val themeModeFlow: Flow<ThemeMode>
    suspend fun setThemeMode(mode: ThemeMode)
    val timezoneFlow: Flow<String> get() = flowOf("Asia/Riyadh")
    val onboardingSeenFlow: Flow<Boolean> get() = flowOf(true)
    suspend fun setOnboardingSeen(seen: Boolean) {}
    suspend fun getLocalDeviceIdentifier(): String = ""
    suspend fun isLocalTrustValid(): Boolean = true
    suspend fun checkHealth(): ApiResult<Boolean>
    suspend fun getCurrentUser(): ApiResult<UserProfile>
    suspend fun login(identifier: String, password: String): ApiResult<LoginOutcome>
    suspend fun loginWithOtpMode(identifier: String, password: String, otpMode: String?): ApiResult<LoginOutcome> =
        login(identifier, password)

    suspend fun register(
        fullName: String,
        phoneCountryCode: String,
        phone: String,
        countryId: String,
        cityId: String,
        email: String,
        password: String,
    ): ApiResult<LoginOutcome>

    suspend fun registerWithUsername(
        fullName: String,
        username: String?,
        phoneCountryCode: String,
        phone: String,
        countryId: String,
        cityId: String,
        email: String,
        password: String,
    ): ApiResult<LoginOutcome> = register(fullName, phoneCountryCode, phone, countryId, cityId, email, password)

    suspend fun requestRegistrationOtp(
        fullName: String,
        phoneCountryCode: String,
        phone: String,
        countryId: String,
        cityId: String,
        email: String,
        password: String,
        channel: String? = null,
    ): ApiResult<OtpChallenge> = ApiResult.Error(ApiError.UnsupportedEndpoint("غير مدعوم في هذا الوضع."))

    suspend fun getOtpChannels(): ApiResult<List<OtpChannel>>
    suspend fun getOtpChannelsFor(email: String? = null, phone: String? = null): ApiResult<List<OtpChannel>> =
        getOtpChannels()

    suspend fun requestOtp(identifier: String, purpose: OtpPurpose, channel: String?): ApiResult<OtpChallenge>
    suspend fun resendOtp(challengeId: String, channel: String): ApiResult<OtpChallenge>
    suspend fun resendOtpWithPurpose(challengeId: String, channel: String, purpose: OtpPurpose): ApiResult<OtpChallenge> =
        resendOtp(challengeId, channel)

    suspend fun getOtpStatus(challengeId: String): ApiResult<OtpChallenge> =
        ApiResult.Error(ApiError.UnsupportedEndpoint("غير مدعوم في هذا الوضع."))

    suspend fun verifyOtp(
        challengeId: String,
        code: String,
        purpose: OtpPurpose = OtpPurpose.LOGIN,
    ): ApiResult<UserProfile?>

    suspend fun requestPasswordRecovery(identifier: String): ApiResult<OtpChallenge>
    suspend fun resetPassword(challengeId: String, newPassword: String): ApiResult<Unit>

    suspend fun refreshToken(): ApiResult<Boolean> = ApiResult.Success(false)

    suspend fun updateProfile(
        fullName: String,
        email: String,
        phoneCountryCode: String,
        phone: String,
        newPassword: String?,
    ): ApiResult<UserProfile>

    suspend fun uploadProfileImage(bytes: ByteArray, fileName: String, mimeType: String): ApiResult<UserProfile>
    suspend fun requestFieldVerification(field: String, value: String, channel: String? = null): ApiResult<OtpChallenge> =
        ApiResult.Error(ApiError.UnsupportedEndpoint("غير مدعوم في هذا الوضع."))

    suspend fun getCustomerProfile(): ApiResult<CustomerSavedProfile> =
        ApiResult.Error(ApiError.UnsupportedEndpoint("غير مدعوم في هذا الوضع."))

    suspend fun updateCustomerProfile(profile: CustomerSavedProfile): ApiResult<CustomerSavedProfile> =
        ApiResult.Error(ApiError.UnsupportedEndpoint("غير مدعوم في هذا الوضع."))

    suspend fun getSessions(scope: String? = null): ApiResult<List<UserSessionItem>> = ApiResult.Success(emptyList())
    suspend fun revokeSession(sessionId: String): ApiResult<Unit> = ApiResult.Success(Unit)
    suspend fun revokeOtherSessions(): ApiResult<Unit> = ApiResult.Success(Unit)
    suspend fun getActivity(
        action: String? = null,
        from: String? = null,
        to: String? = null,
    ): ApiResult<List<UserActivityItem>> = ApiResult.Success(emptyList())
    suspend fun logout()

    suspend fun getCountries(): ApiResult<List<CountryOption>>
    suspend fun getCities(countryId: String? = null): ApiResult<List<CityOption>>
    suspend fun getCurrencies(): ApiResult<List<CurrencyOption>> = ApiResult.Success(emptyList())
    suspend fun getStations(cityId: String? = null): ApiResult<List<StationOption>> = ApiResult.Success(emptyList())
    suspend fun getRoutes(): ApiResult<List<RouteSummary>> = ApiResult.Success(emptyList())
    suspend fun getRouteDetail(routeId: String): ApiResult<RouteSummary> =
        ApiResult.Error(ApiError.UnsupportedEndpoint("غير مدعوم"))

    suspend fun getUpcomingTrips(limit: Int = 20): ApiResult<List<TripSummary>>
    suspend fun searchTrips(
        originCityId: String,
        destinationCityId: String,
        date: String,
        passengers: Int,
    ): ApiResult<List<TripSummary>>

    suspend fun searchTrips(
        originCityId: String,
        destinationCityId: String,
        date: String,
        passengers: Int,
        busType: String? = null,
    ): ApiResult<List<TripSummary>> = searchTrips(originCityId, destinationCityId, date, passengers)

    suspend fun getTripDetail(tripId: String): ApiResult<TripDetail>
    suspend fun getSeatMap(tripId: String, segmentId: String?): ApiResult<SeatMap>
    suspend fun getPaymentChannels(): ApiResult<List<PaymentChannelOption>>
    suspend fun createBooking(
        tripId: String,
        segmentId: String?,
        seatIds: List<String>,
        passengers: List<PassengerForm>,
        paymentChannelCode: String?,
        bankAccountId: String?,
        transferReference: String?,
    ): ApiResult<BookingRecord>

    suspend fun getBookings(): ApiResult<List<BookingRecord>>
    suspend fun getBookingDetail(bookingId: String): ApiResult<BookingRecord>
    suspend fun cancelBooking(bookingId: String, reason: String? = null): ApiResult<BookingRecord>
    suspend fun submitBookingReview(bookingId: String, rating: Int, comment: String?): ApiResult<Unit> =
        ApiResult.Error(ApiError.UnsupportedEndpoint("غير مدعوم في هذا الوضع."))

    suspend fun submitPaymentProof(
        bookingId: String,
        paymentChannelCode: String?,
        bankAccountId: String?,
        transferReference: String?,
        receiptBytes: ByteArray?,
        receiptFileName: String?,
        receiptMimeType: String?,
    ): ApiResult<BookingRecord>

    suspend fun createHostedPayment(bookingId: String): ApiResult<HostedPaymentAttempt> =
        ApiResult.Error(ApiError.UnsupportedEndpoint("الدفع الإلكتروني غير متاح في الوضع المحلي."))

    suspend fun getPaymentAttempt(attemptId: String): ApiResult<HostedPaymentAttempt> =
        ApiResult.Error(ApiError.UnsupportedEndpoint("الدفع الإلكتروني غير متاح في الوضع المحلي."))

    suspend fun getPaymentReturn(key: String): ApiResult<HostedPaymentAttempt> =
        ApiResult.Error(ApiError.UnsupportedEndpoint("الدفع الإلكتروني غير متاح في الوضع المحلي."))

    suspend fun getFeePolicy(): ApiResult<FeePolicy> =
        ApiResult.Error(ApiError.UnsupportedEndpoint("غير متاح في الوضع المحلي."))

    suspend fun createBookingRequest(
        bookingId: String,
        requestType: String,
        reason: String,
        newTripId: String? = null,
    ): ApiResult<BookingRequestRecord> =
        ApiResult.Error(ApiError.UnsupportedEndpoint("غير متاح في الوضع المحلي."))

    suspend fun getBookingRequests(): ApiResult<List<BookingRequestRecord>> = ApiResult.Success(emptyList())

    suspend fun getTickets(): ApiResult<List<TicketRecord>>
    suspend fun getTicketsFiltered(bookingId: String? = null, status: String? = null): ApiResult<List<TicketRecord>> =
        getTickets()

    suspend fun getTicketsFiltered(
        bookingId: String? = null,
        status: String? = null,
        bookingDateFrom: String? = null,
        bookingDateTo: String? = null,
        travelDateFrom: String? = null,
        travelDateTo: String? = null,
    ): ApiResult<List<TicketRecord>> = getTicketsFiltered(bookingId, status)

    suspend fun getTicketDetail(ticketId: String): ApiResult<TicketRecord>
    suspend fun verifyTicketQr(qrToken: String): ApiResult<TicketRecord> =
        ApiResult.Error(ApiError.UnsupportedEndpoint("غير متاح في الوضع المحلي."))

    suspend fun getNotifications(): ApiResult<List<AppNotification>>
    suspend fun markNotificationRead(notificationId: String): ApiResult<Unit>

    suspend fun getCmsPages(): ApiResult<List<CmsPageSummary>> = ApiResult.Success(emptyList())
    suspend fun getCmsPage(slug: String): ApiResult<CmsPageDetail> =
        ApiResult.Error(ApiError.UnsupportedEndpoint("غير متاح في الوضع المحلي."))

    suspend fun getContactChannels(): ApiResult<List<ContactChannelOption>> = ApiResult.Success(emptyList())
    suspend fun sendContactMessage(
        name: String,
        email: String,
        phone: String?,
        subject: String,
        message: String,
    ): ApiResult<Unit> = ApiResult.Error(ApiError.UnsupportedEndpoint("غير متاح في الوضع المحلي."))

    // Sections 12-16: App Lifecycle, Settings, Passenger Config, Saved Passengers, Documents & Trusted Devices
    suspend fun getAppStatus(): ApiResult<AppStatusInfo> = ApiResult.Success(AppStatusInfo())
    suspend fun checkAppVersion(currentVersion: String): ApiResult<AppVersionInfo> = ApiResult.Success(AppVersionInfo())
    suspend fun submitErrorReport(report: QueuedErrorReport): ApiResult<ErrorReportResult> =
        ApiResult.Error(ApiError.UnsupportedEndpoint("غير متاح في الوضع المحلي."))

    suspend fun getAndroidAppSettings(): ApiResult<AndroidAppSettings> = ApiResult.Success(AndroidAppSettings())
    suspend fun getAndroidAppSections(): ApiResult<List<AppSectionItem>> = ApiResult.Success(emptyList())
    suspend fun getAndroidAppHomeElements(): ApiResult<List<HomeBannerElement>> = ApiResult.Success(emptyList())
    suspend fun syncAndroidConfig(
        sinceRevision: Long,
        currentVersion: String,
        buildNumber: Int,
    ): ApiResult<RemoteSyncBundle> = ApiResult.Error(ApiError.UnsupportedEndpoint("غير متاح في الوضع المحلي."))
    suspend fun loadCachedRemoteConfig(): RemoteSyncBundle? = null
    suspend fun getLastSyncAtMs(): Long = 0L
    suspend fun getCachedConfigRevision(): Long = 0L
    suspend fun hydrateDynamicConnection() {}
    suspend fun markCurrentBaseUrlHealthy() {}
    suspend fun rollbackApiBaseUrl(): String = com.example.core.config.NetworkConfig.rawBaseUrl
    suspend fun probeAndAdoptCandidateBaseUrl(candidateUrl: String?): Boolean = false
    suspend fun getRegistrationSettings(): ApiResult<RegistrationSettings> = ApiResult.Success(RegistrationSettings())
    suspend fun getPassengerFields(
        nationalityCode: String? = null,
        visaTypeId: String? = null,
        channel: String = "app",
    ): ApiResult<List<PassengerFieldDef>> = ApiResult.Success(emptyList())

    suspend fun getVisaTypes(): ApiResult<List<VisaTypeOption>> = ApiResult.Success(emptyList())
    suspend fun getPassportRules(): ApiResult<PassportRulesConfig> = ApiResult.Success(PassportRulesConfig())
    suspend fun getTicketTemplate(channel: String = "app"): ApiResult<TicketTemplate> = ApiResult.Success(TicketTemplate())
    suspend fun getTimezones(): ApiResult<List<TimezoneOption>> = ApiResult.Success(emptyList())
    suspend fun getLanguageContext(): ApiResult<LanguageContextInfo> = ApiResult.Success(LanguageContextInfo())
    suspend fun getCmsMenus(): ApiResult<List<CmsMenuItem>> = ApiResult.Success(emptyList())
    suspend fun getCmsContactBranches(): ApiResult<List<CmsContactBranch>> = ApiResult.Success(emptyList())
    suspend fun getTripDisplaySettings(): ApiResult<TripDisplaySettings> = ApiResult.Success(TripDisplaySettings())
    suspend fun getMyTimezone(): ApiResult<UserTimezoneInfo> = ApiResult.Success(UserTimezoneInfo())
    suspend fun updateMyTimezone(timezone: String): ApiResult<UserTimezoneInfo> =
        ApiResult.Success(UserTimezoneInfo(timezone = timezone))

    suspend fun getSavedPassengers(): ApiResult<List<SavedPassenger>> = ApiResult.Success(emptyList())
    suspend fun getSavedPassenger(passengerId: String): ApiResult<SavedPassenger> =
        ApiResult.Error(ApiError.UnsupportedEndpoint("غير متاح في الوضع المحلي."))

    suspend fun createSavedPassenger(input: SavedPassengerUpsert): ApiResult<SavedPassenger> =
        ApiResult.Error(ApiError.UnsupportedEndpoint("غير متاح في الوضع المحلي."))

    suspend fun updateSavedPassenger(passengerId: String, input: SavedPassengerUpsert): ApiResult<SavedPassenger> =
        ApiResult.Error(ApiError.UnsupportedEndpoint("غير متاح في الوضع المحلي."))

    suspend fun deleteSavedPassenger(passengerId: String): ApiResult<Unit> =
        ApiResult.Error(ApiError.UnsupportedEndpoint("غير متاح في الوضع المحلي."))

    suspend fun uploadPassportDocument(
        bytes: ByteArray,
        fileName: String,
        mimeType: String,
        passengerId: String? = null,
        bookingId: String? = null,
    ): ApiResult<PassportDocument> = ApiResult.Error(ApiError.UnsupportedEndpoint("غير متاح في الوضع المحلي."))

    suspend fun getMyDevices(): ApiResult<List<TrustedDeviceItem>> = ApiResult.Success(emptyList())
    suspend fun checkDeviceStatus(): ApiResult<TrustedDeviceStatus> =
        ApiResult.Success(TrustedDeviceStatus(deviceIdentifier = "", known = true, trusted = true, requiresOtp = false))

    suspend fun trustCurrentDevice(): ApiResult<TrustedDeviceTrustResult> =
        ApiResult.Success(TrustedDeviceTrustResult(deviceIdentifier = ""))

    suspend fun untrustDevice(deviceIdentifier: String): ApiResult<Unit> = ApiResult.Success(Unit)
}

class RihlaRepositoryImpl(
    private val api: RihlaApiService,
    private val sessionStorage: SessionStorage,
    private val cookieJar: RihlaCookieJar,
    private val isConfiguredProvider: () -> Boolean = { NetworkConfig.isConfigured },
    private val onCriticalError: ((operation: String, error: ApiError) -> Unit)? = null,
) : RihlaRepository {

    private val configSupport = CustomerConfigRepositorySupport(
        api = api,
        sessionStorage = sessionStorage,
        cookieJar = cookieJar,
        isConfiguredProvider = isConfiguredProvider,
        onCriticalError = onCriticalError,
    )

    @Volatile
    private var cachedCompanies: List<CompanyDto>? = null

    override val languageFlow: Flow<AppLanguage> = sessionStorage.languageFlow

    override suspend fun hasExplicitLanguage(): Boolean = sessionStorage.hasExplicitLanguage()

    override suspend fun setLanguage(language: AppLanguage) {
        sessionStorage.setLanguage(language)
        if (isConfiguredProvider()) {
            runCatching { api.setServerLanguage(LanguageSetRequestDto(language.code)) }
        }
    }

    override val themeModeFlow: Flow<ThemeMode> = sessionStorage.themeModeFlow

    override suspend fun setThemeMode(mode: ThemeMode) {
        sessionStorage.setThemeMode(mode)
    }

    override val timezoneFlow: Flow<String> = sessionStorage.timezoneFlow

    override val onboardingSeenFlow: Flow<Boolean> = sessionStorage.onboardingSeenFlow

    override suspend fun setOnboardingSeen(seen: Boolean) {
        sessionStorage.setOnboardingSeen(seen)
    }

    override suspend fun getLocalDeviceIdentifier(): String = sessionStorage.getDeviceIdentifier()

    override suspend fun isLocalTrustValid(): Boolean {
        val token = sessionStorage.getTrustToken() ?: return false
        if (token.isBlank()) return false
        val expiresAt = sessionStorage.getTrustExpiresAt() ?: return true
        return !Validators.isExpiredTimestamp(expiresAt)
    }

    override suspend fun checkHealth(): ApiResult<Boolean> = safeApiCall {
        RihlaNetLog.d("Checking server health at ${NetworkConfig.normalizedBaseUrlForRetrofit()}")
        val response = api.getHealth()
        val data = unwrapResponse(response)
        sessionStorage.saveCsrfToken(data.csrfToken)
        RihlaNetLog.d("Health check succeeded (http=${response.code()}, csrfPresent=${!data.csrfToken.isNullOrBlank()})")
        true
    }

    override suspend fun getCurrentUser(): ApiResult<UserProfile> = safeApiCall {
        val payload = unwrapResponse(api.getMe())
        sessionStorage.saveCsrfToken(payload.csrfToken ?: payload.user?.csrfToken)
        (payload.user ?: throw ApiHttpException(ApiError.SessionExpired())).toDomain()
    }

    override suspend fun login(identifier: String, password: String): ApiResult<LoginOutcome> =
        loginWithOtpMode(identifier, password, null)

    override suspend fun loginWithOtpMode(
        identifier: String,
        password: String,
        otpMode: String?,
    ): ApiResult<LoginOutcome> = safeApiCall {
        val trimmedIdentifier = identifier.trim()
        val otpConfig = fetchOtpConfigSafely(
            email = if (trimmedIdentifier.contains("@")) trimmedIdentifier else null,
            phone = if (!trimmedIdentifier.contains("@")) trimmedIdentifier else null,
        )
        val otpEnabledOnServer = otpConfig?.settings?.enabled == true
        val preferredChannel = preferredOtpChannel(otpConfig)
        val effectiveOtpMode = otpMode?.takeIf { it.isNotBlank() }
            ?: if (otpEnabledOnServer) (preferredChannel ?: "1") else null

        val response = api.login(LoginRequestDto(trimmedIdentifier, password, effectiveOtpMode))
        val (envelope, auth) = unwrapAuthEnvelope(response)
        persistAuthTokens(auth.token ?: auth.accessToken, auth.csrfToken)
        val challengeDto = auth.extractChallenge()
        val otpFlagged = response.code() == 202 ||
            auth.otpRequired == true ||
            auth.requiresOtp == true ||
            envelope?.otpRequired == true ||
            envelope?.requiresOtp == true ||
            challengeDto != null

        if (otpFlagged) {
            val challenge = if (challengeDto != null && !challengeDto.challengeId.isNullOrBlank()) {
                challengeDto.toDomain(OtpPurpose.LOGIN)
            } else {
                unwrapResponse(
                    api.requestLoginOtp(
                        OtpRequestDto(identifier = trimmedIdentifier, channel = preferredChannel),
                    ),
                ).toDomain(OtpPurpose.LOGIN)
            }
            LoginOutcome.OtpRequired(mergeOtpChannels(challenge, otpConfig))
        } else if (otpEnabledOnServer && auth.token.isNullOrBlank() && auth.accessToken.isNullOrBlank() && auth.user == null) {
            val challenge = unwrapResponse(
                api.requestLoginOtp(
                    OtpRequestDto(identifier = trimmedIdentifier, channel = preferredChannel),
                ),
            ).toDomain(OtpPurpose.LOGIN)
            LoginOutcome.OtpRequired(mergeOtpChannels(challenge, otpConfig))
        } else {
            ensureBearerTokenAfterAuth(auth)
            LoginOutcome.Authenticated(auth.user?.toDomain())
        }
    }

    override suspend fun register(
        fullName: String,
        phoneCountryCode: String,
        phone: String,
        countryId: String,
        cityId: String,
        email: String,
        password: String,
    ): ApiResult<LoginOutcome> = registerWithUsername(
        fullName = fullName,
        username = null,
        phoneCountryCode = phoneCountryCode,
        phone = phone,
        countryId = countryId,
        cityId = cityId,
        email = email,
        password = password,
    )

    override suspend fun registerWithUsername(
        fullName: String,
        username: String?,
        phoneCountryCode: String,
        phone: String,
        countryId: String,
        cityId: String,
        email: String,
        password: String,
    ): ApiResult<LoginOutcome> = safeApiCall {
        val response = api.register(
            RegisterRequestDto(
                fullName = fullName.trim(),
                phoneCountryCode = phoneCountryCode.trim(),
                phone = phone.trim(),
                countryId = countryId.trim().takeIf { it.isNotEmpty() },
                cityId = cityId.trim().takeIf { it.isNotEmpty() },
                email = email.trim(),
                password = password,
                username = username?.trim()?.takeIf { it.isNotEmpty() },
            ),
        )
        val (envelope, auth) = unwrapAuthEnvelope(response)
        persistAuthTokens(auth.token ?: auth.accessToken, auth.csrfToken)
        val challengeDto = auth.extractChallenge()
        val otpFlagged = response.code() == 202 ||
            auth.otpRequired == true ||
            auth.requiresOtp == true ||
            envelope?.otpRequired == true ||
            envelope?.requiresOtp == true ||
            challengeDto != null

        if (otpFlagged) {
            val otpConfig = fetchOtpConfigSafely(email = email, phone = phone)
            val challenge = if (challengeDto != null && !challengeDto.challengeId.isNullOrBlank()) {
                challengeDto.toDomain(OtpPurpose.REGISTRATION)
            } else {
                unwrapResponse(
                    api.requestRegistrationOtp(
                        RegistrationOtpRequestDto(
                            fullName = fullName.trim(),
                            email = email.trim(),
                            phoneCountryCode = phoneCountryCode.trim(),
                            phone = phone.trim(),
                            password = password,
                            countryId = countryId.trim().takeIf { it.isNotEmpty() },
                            cityId = cityId.trim().takeIf { it.isNotEmpty() },
                            channel = preferredOtpChannel(otpConfig),
                        ),
                    ),
                ).toDomain(OtpPurpose.REGISTRATION)
            }
            LoginOutcome.OtpRequired(mergeOtpChannels(challenge, otpConfig))
        } else {
            ensureBearerTokenAfterAuth(auth)
            LoginOutcome.Authenticated(auth.user?.toDomain())
        }
    }

    override suspend fun requestRegistrationOtp(
        fullName: String,
        phoneCountryCode: String,
        phone: String,
        countryId: String,
        cityId: String,
        email: String,
        password: String,
        channel: String?,
    ): ApiResult<OtpChallenge> = safeApiCall {
        val dto = unwrapResponse(
            api.requestRegistrationOtp(
                RegistrationOtpRequestDto(
                    fullName = fullName.trim(),
                    email = email.trim(),
                    phoneCountryCode = phoneCountryCode.trim(),
                    phone = phone.trim(),
                    password = password,
                    countryId = countryId.trim().takeIf { it.isNotEmpty() },
                    cityId = cityId.trim().takeIf { it.isNotEmpty() },
                    channel = channel,
                ),
            ),
        )
        dto.toDomain(OtpPurpose.REGISTRATION)
    }

    override suspend fun getOtpChannels(): ApiResult<List<OtpChannel>> = getOtpChannelsFor(null, null)

    override suspend fun getOtpChannelsFor(email: String?, phone: String?): ApiResult<List<OtpChannel>> = safeApiCall {
        val payload = unwrapResponse(
            api.getOtpChannels(
                email = email?.trim()?.takeIf { it.isNotEmpty() },
                phone = phone?.trim()?.takeIf { it.isNotEmpty() },
            ),
        )
        val settings = payload.settings
        payload.channels.orEmpty().map { dto ->
            val domain = dto.toDomain()
            if (settings != null && domain.id.isNotBlank()) domain else domain
        }
    }

    override suspend fun requestOtp(
        identifier: String,
        purpose: OtpPurpose,
        channel: String?,
    ): ApiResult<OtpChallenge> = safeApiCall {
        val req = OtpRequestDto(identifier = identifier.trim(), channel = channel)
        val dto = when (purpose) {
            OtpPurpose.LOGIN -> unwrapResponse(api.requestLoginOtp(req))
            OtpPurpose.REGISTRATION -> throw ApiHttpException(
                ApiError.ValidationError("يتطلب التسجيل بالتحقق إرسال كامل بيانات الحساب."),
            )
            OtpPurpose.PASSWORD_RECOVERY -> unwrapResponse(api.requestPasswordResetOtp(req))
            OtpPurpose.VERIFICATION -> unwrapResponse(
                api.requestVerification(VerificationRequestDto(field = "phone", value = identifier.trim(), channel = channel)),
            )
        }
        dto.toDomain(purpose)
    }

    override suspend fun resendOtp(challengeId: String, channel: String): ApiResult<OtpChallenge> =
        resendOtpWithPurpose(challengeId, channel, OtpPurpose.LOGIN)

    override suspend fun resendOtpWithPurpose(
        challengeId: String,
        channel: String,
        purpose: OtpPurpose,
    ): ApiResult<OtpChallenge> = safeApiCall {
        unwrapResponse(
            api.resendOtp(
                OtpResendDto(
                    challengeId = challengeId,
                    channel = channel.takeIf { it.isNotBlank() },
                ),
            ),
        ).toDomain(purpose)
    }

    override suspend fun getOtpStatus(challengeId: String): ApiResult<OtpChallenge> = safeApiCall {
        unwrapResponse(api.getOtpStatus(challengeId)).toDomain(OtpPurpose.LOGIN)
    }

    override suspend fun verifyOtp(
        challengeId: String,
        code: String,
        purpose: OtpPurpose,
    ): ApiResult<UserProfile?> = safeApiCall {
        val auth = unwrapResponse(api.verifyOtp(OtpVerifyDto(challengeId = challengeId, code = code.trim())))
        persistAuthTokens(auth.token ?: auth.accessToken, auth.csrfToken)
        if (purpose != OtpPurpose.PASSWORD_RECOVERY && purpose != OtpPurpose.VERIFICATION) {
            ensureBearerTokenAfterAuth(auth)
        }
        auth.user?.toDomain()
    }

    override suspend fun requestPasswordRecovery(identifier: String): ApiResult<OtpChallenge> = safeApiCall {
        unwrapResponse(api.requestPasswordResetOtp(OtpRequestDto(identifier = identifier.trim())))
            .toDomain(OtpPurpose.PASSWORD_RECOVERY)
    }

    override suspend fun resetPassword(challengeId: String, newPassword: String): ApiResult<Unit> = safeApiCall {
        unwrapUnitResponse(
            api.resetPassword(
                ResetPasswordRequestDto(
                    challengeId = challengeId,
                    password = newPassword,
                ),
            ),
        )
    }

    override suspend fun refreshToken(): ApiResult<Boolean> = safeApiCall {
        val auth = unwrapResponse(api.refreshToken())
        persistAuthTokens(auth.token ?: auth.accessToken, auth.csrfToken)
        true
    }

    override suspend fun updateProfile(
        fullName: String,
        email: String,
        phoneCountryCode: String,
        phone: String,
        newPassword: String?,
    ): ApiResult<UserProfile> = safeApiCall {
        val payload = unwrapResponse(
            api.updateMe(
                UpdateProfileRequestDto(
                    fullName = fullName.trim(),
                    email = email.trim(),
                    phoneCountryCode = phoneCountryCode.trim(),
                    phone = phone.trim(),
                    password = newPassword?.takeIf { it.isNotBlank() },
                ),
            ),
        )
        sessionStorage.saveCsrfToken(payload.csrfToken ?: payload.user?.csrfToken)
        (payload.user ?: throw ApiHttpException(ApiError.ServerError(500, "بيانات المستخدم غير مكتملة."))).toDomain()
    }

    override suspend fun uploadProfileImage(
        bytes: ByteArray,
        fileName: String,
        mimeType: String,
    ): ApiResult<UserProfile> = safeApiCall {
        val mediaType = mimeType.toMediaTypeOrNull() ?: "image/jpeg".toMediaTypeOrNull()
        val requestBody = bytes.toRequestBody(mediaType)
        val part = MultipartBody.Part.createFormData("file", fileName, requestBody)
        val payload = unwrapResponse(api.uploadProfileImage(part))
        sessionStorage.saveCsrfToken(payload.csrfToken ?: payload.user?.csrfToken)
        (payload.user ?: throw ApiHttpException(ApiError.ServerError(500, "تم رفع الصورة لكن بيانات المستخدم ناقصة."))).toDomain()
    }

    override suspend fun requestFieldVerification(
        field: String,
        value: String,
        channel: String?,
    ): ApiResult<OtpChallenge> = safeApiCall {
        unwrapResponse(
            api.requestVerification(VerificationRequestDto(field = field, value = value.trim(), channel = channel)),
        ).toDomain(OtpPurpose.VERIFICATION)
    }

    override suspend fun getCustomerProfile(): ApiResult<CustomerSavedProfile> = safeApiCall {
        val env = unwrapResponse(api.getCustomerProfile())
        val dto = env.customerProfile ?: env.profile
        dto?.toDomain() ?: CustomerSavedProfile()
    }

    override suspend fun updateCustomerProfile(profile: CustomerSavedProfile): ApiResult<CustomerSavedProfile> = safeApiCall {
        val env = unwrapResponse(
            api.updateCustomerProfile(
                CustomerProfileUpdateDto(
                    fullNameAr = profile.fullNameAr.trim(),
                    fullNameEn = profile.fullNameEn.trim().takeIf { it.isNotEmpty() },
                    gender = profile.gender?.apiValue,
                    phoneCountryCode = profile.phoneCountryCode.trim(),
                    phone = profile.phone.trim(),
                    passportNumber = profile.passportNumber.trim().takeIf { it.isNotEmpty() },
                    birthDate = Validators.normalizeAsciiDate(profile.birthDate).takeIf { it.isNotEmpty() },
                    birthPlace = profile.birthPlace.trim().takeIf { it.isNotEmpty() },
                    passportIssueDate = Validators.normalizeAsciiDate(profile.passportIssueDate).takeIf { it.isNotEmpty() },
                    passportIssuePlace = profile.passportIssuePlace.trim().takeIf { it.isNotEmpty() },
                    nationality = profile.nationality.trim().takeIf { it.isNotEmpty() },
                ),
            ),
        )
        (env.customerProfile ?: env.profile)?.toDomain() ?: profile
    }

    override suspend fun getSessions(scope: String?): ApiResult<List<UserSessionItem>> = safeApiCall {
        val payload = unwrapResponse(api.getSessions(scope = scope?.trim()?.takeIf { it.isNotEmpty() }))
        (payload.items ?: payload.sessions).orEmpty().map { it.toDomain() }
    }

    override suspend fun revokeSession(sessionId: String): ApiResult<Unit> = safeApiCall {
        unwrapUnitResponse(api.revokeSession(sessionId))
    }

    override suspend fun revokeOtherSessions(): ApiResult<Unit> = safeApiCall {
        unwrapUnitResponse(api.revokeOtherSessions())
    }

    override suspend fun getActivity(
        action: String?,
        from: String?,
        to: String?,
    ): ApiResult<List<UserActivityItem>> = safeApiCall {
        unwrapResponse(
            api.getActivity(
                action = action?.trim()?.takeIf { it.isNotEmpty() },
                from = from?.trim()?.takeIf { it.isNotEmpty() },
                to = to?.trim()?.takeIf { it.isNotEmpty() },
            ),
        ).items.orEmpty().map { it.toDomain() }
    }

    override suspend fun logout() {
        if (isConfiguredProvider()) {
            runCatching { api.logout() }
        }
        cookieJar.clear()
        sessionStorage.clearSession()
    }

    override suspend fun getCountries(): ApiResult<List<CountryOption>> = safeApiCall {
        val payload = unwrapResponse(api.getCountries())
        (payload.items ?: payload.countries).orEmpty().map { it.toDomain() }
    }

    override suspend fun getCities(countryId: String?): ApiResult<List<CityOption>> = safeApiCall {
        val trimmedCountryId = countryId?.trim()?.takeIf { it.isNotEmpty() }
        if (trimmedCountryId != null) {
            val payload = unwrapResponse(api.getCities(trimmedCountryId))
            return@safeApiCall (payload.items ?: payload.cities).orEmpty().map { it.toDomain() }
        }

        // PHP backend `GET cities` requires `country_id` (returns 422 if omitted).
        // Fetch countries first, then aggregate cities across every country.
        val countriesResult = runCatching {
            val payload = unwrapResponse(api.getCountries())
            (payload.items ?: payload.countries).orEmpty()
        }
        val countries = countriesResult.getOrNull().orEmpty()
        if (countries.isNotEmpty()) {
            val countryIds = countries.mapNotNull { it.id?.trim()?.takeIf { id -> id.isNotEmpty() } }.distinct()
            val perCountryResults = coroutineScope {
                countryIds.map { cid ->
                    async {
                        runCatching {
                            val payload = unwrapResponse(api.getCities(cid))
                            (payload.items ?: payload.cities).orEmpty().map { it.toDomain() }
                        }
                    }
                }.awaitAll()
            }
            val collected = perCountryResults.flatMap { it.getOrNull().orEmpty() }.distinctBy { it.id }
            if (collected.isNotEmpty()) {
                return@safeApiCall collected
            }
            val firstFailure = perCountryResults.firstNotNullOfOrNull { it.exceptionOrNull() }
            if (firstFailure != null) throw firstFailure
            return@safeApiCall emptyList()
        }

        // If `countries` failed (e.g. NetworkUnavailable), propagate unless unfiltered `cities` works on a mock server.
        val fallbackAttempt = runCatching {
            val payload = unwrapResponse(api.getCities(null))
            (payload.items ?: payload.cities).orEmpty().map { it.toDomain() }
        }
        if (fallbackAttempt.isSuccess) {
            return@safeApiCall fallbackAttempt.getOrThrow()
        }
        throw (countriesResult.exceptionOrNull() ?: fallbackAttempt.exceptionOrNull()!!)
    }

    override suspend fun getCurrencies(): ApiResult<List<CurrencyOption>> = safeApiCall {
        unwrapResponse(api.getCurrencies()).items.orEmpty().map { it.toDomain() }
    }

    override suspend fun getStations(cityId: String?): ApiResult<List<StationOption>> = safeApiCall {
        unwrapResponse(api.getStations(cityId?.takeIf { it.isNotBlank() })).items.orEmpty().map { it.toDomain() }
    }

    override suspend fun getRoutes(): ApiResult<List<RouteSummary>> = safeApiCall {
        unwrapResponse(api.getRoutes()).items.orEmpty().map { it.toDomain() }
    }

    override suspend fun getRouteDetail(routeId: String): ApiResult<RouteSummary> = safeApiCall {
        val env = unwrapResponse(api.getRouteDetail(routeId))
        (env.route ?: env.item ?: throw ApiHttpException(ApiError.NotFound("المسار غير موجود."))).toDomain()
    }

    override suspend fun getUpcomingTrips(limit: Int): ApiResult<List<TripSummary>> = safeApiCall {
        val payload = unwrapResponse(api.getUpcomingTrips(limit))
        val trips = (payload.items ?: payload.trips).orEmpty().map { it.toDomain() }
        enrichTripsWithCompanyMedia(trips)
    }

    override suspend fun searchTrips(
        originCityId: String,
        destinationCityId: String,
        date: String,
        passengers: Int,
    ): ApiResult<List<TripSummary>> = searchTrips(originCityId, destinationCityId, date, passengers, null)

    override suspend fun searchTrips(
        originCityId: String,
        destinationCityId: String,
        date: String,
        passengers: Int,
        busType: String?,
    ): ApiResult<List<TripSummary>> = safeApiCall {
        val payload = unwrapResponse(
            api.searchTrips(
                originCityId = originCityId,
                destinationCityId = destinationCityId,
                date = date,
                busType = busType?.takeIf { it.isNotBlank() },
            ),
        )
        val trips = (payload.items ?: payload.trips).orEmpty()
            .map { it.toDomain() }
            .let { list ->
                if (passengers > 1) list.filter { it.availableSeats >= passengers } else list
            }
        enrichTripsWithCompanyMedia(trips)
    }

    override suspend fun getTripDetail(tripId: String): ApiResult<TripDetail> = safeApiCall {
        val detail = unwrapResponse(api.getTripDetail(tripId)).toDomain()
        val enrichedSummary = enrichTripsWithCompanyMedia(listOf(detail.summary)).firstOrNull() ?: detail.summary
        detail.copy(summary = enrichedSummary)
    }

    override suspend fun getSeatMap(tripId: String, segmentId: String?): ApiResult<SeatMap> = safeApiCall {
        val resolvedSegmentId = segmentId?.trim()?.takeIf { it.isNotEmpty() }
            ?: runCatching { unwrapResponse(api.getTripDetail(tripId)).toDomain().summary.defaultSegmentId }
                .getOrNull()
                ?.takeIf { it.isNotBlank() }
        if (resolvedSegmentId.isNullOrBlank()) {
            throw ApiHttpException(ApiError.ValidationError("معرّف المسار الفرعي للرحلة غير متوفر."))
        }
        unwrapResponse(api.getTripSeats(tripId = tripId, segmentId = resolvedSegmentId)).toDomain()
    }

    override suspend fun getPaymentChannels(): ApiResult<List<PaymentChannelOption>> = safeApiCall {
        val response = api.getPaymentOptions()
        if (!response.isSuccessful) {
            throw ApiHttpException(ApiErrorMapper.fromHttp(response.code(), response.errorBody()?.string()))
        }
        val rawJson = response.body()?.string().orEmpty()
        PaymentOptionsParser.parse(rawJson)
    }

    override suspend fun createBooking(
        tripId: String,
        segmentId: String?,
        seatIds: List<String>,
        passengers: List<PassengerForm>,
        paymentChannelCode: String?,
        bankAccountId: String?,
        transferReference: String?,
    ): ApiResult<BookingRecord> = safeApiCall {
        val request = CreateBookingRequestDto(
            tripId = tripId,
            segmentId = segmentId,
            seats = seatIds,
            passengers = passengers.map { p ->
                PassengerRequestDto(
                    seatId = p.seatId,
                    fullNameAr = p.fullNameAr.trim().takeIf { it.isNotEmpty() },
                    gender = p.gender?.apiValue,
                    phoneCountryCode = p.phoneCountryCode.trim().takeIf { it.isNotEmpty() },
                    phone = p.phone.trim().takeIf { it.isNotEmpty() },
                    passportNumber = p.passportNumber.trim().takeIf { it.isNotEmpty() },
                    birthDate = Validators.normalizeAsciiDate(p.birthDate).takeIf { it.isNotEmpty() },
                    birthPlace = p.birthPlace.trim().takeIf { it.isNotEmpty() },
                    passportIssueDate = Validators.normalizeAsciiDate(p.passportIssueDate).takeIf { it.isNotEmpty() },
                    passportIssuePlace = p.passportIssuePlace.trim().takeIf { it.isNotEmpty() },
                    savedPassengerId = p.savedPassengerId?.takeIf { it.isNotBlank() },
                    nationality = p.nationalityCode.trim().takeIf { it.isNotEmpty() },
                    visaType = p.visaTypeId.trim().takeIf { it.isNotEmpty() },
                    visaNumber = p.visaNumber.trim().takeIf { it.isNotEmpty() },
                    passportImage = p.passportImagePath?.trim()?.takeIf { it.isNotEmpty() },
                    consentSave = if (p.consentSave) true else null,
                    dynamicFields = p.dynamicFields
                        .filterKeys { !PassengerFieldSchema.isCanonicalKey(it) }
                        .filterValues { it.isNotBlank() }
                        .takeIf { it.isNotEmpty() },
                )
            },
            paymentChannel = paymentChannelCode,
            bankId = bankAccountId,
            referenceNumber = transferReference?.takeIf { it.isNotBlank() },
        )
        val envelope = unwrapResponse(api.createBooking(request))
        (envelope.booking ?: throw ApiHttpException(ApiError.ServerError(500, "بيانات الحجز غير مكتملة."))).toDomain()
    }

    override suspend fun getBookings(): ApiResult<List<BookingRecord>> = safeApiCall {
        unwrapResponse(api.getBookings()).items.orEmpty().map { it.toDomain() }
    }

    override suspend fun getBookingDetail(bookingId: String): ApiResult<BookingRecord> = safeApiCall {
        val envelope = unwrapResponse(api.getBookingDetail(bookingId))
        (envelope.booking ?: throw ApiHttpException(ApiError.NotFound("الحجز غير موجود."))).toDomain()
    }

    override suspend fun cancelBooking(bookingId: String, reason: String?): ApiResult<BookingRecord> = safeApiCall {
        val envelope = unwrapResponse(
            api.cancelBooking(
                bookingId = bookingId,
                body = CancelBookingRequestDto(reason = reason?.trim()?.takeIf { it.isNotBlank() }),
            ),
        )
        (envelope.booking ?: throw ApiHttpException(ApiError.ServerError(500, "تعذر قراءة حالة الإلغاء."))).toDomain()
    }

    override suspend fun submitBookingReview(
        bookingId: String,
        rating: Int,
        comment: String?,
    ): ApiResult<Unit> = safeApiCall {
        unwrapUnitResponse(
            api.submitBookingReview(
                bookingId = bookingId,
                body = BookingReviewRequestDto(
                    rating = rating.coerceIn(1, 5),
                    comment = comment?.trim()?.takeIf { it.isNotEmpty() },
                ),
            ),
        )
    }

    override suspend fun submitPaymentProof(
        bookingId: String,
        paymentChannelCode: String?,
        bankAccountId: String?,
        transferReference: String?,
        receiptBytes: ByteArray?,
        receiptFileName: String?,
        receiptMimeType: String?,
    ): ApiResult<BookingRecord> = safeApiCall {
        if (receiptBytes == null || receiptBytes.isEmpty()) {
            throw ApiHttpException(
                ApiError.ValidationError("يرجى إرفاق صورة إيصال التحويل لإرسالها عبر المسار المخصص."),
            )
        }
        val mediaType = (receiptMimeType ?: "image/jpeg").toMediaTypeOrNull() ?: "image/jpeg".toMediaTypeOrNull()
        val filePart = MultipartBody.Part.createFormData(
            "file",
            receiptFileName?.takeIf { it.isNotBlank() } ?: "receipt.jpg",
            receiptBytes.toRequestBody(mediaType),
        )
        val textMedia = "text/plain".toMediaTypeOrNull()
        val channelPart = paymentChannelCode?.takeIf { it.isNotBlank() }?.toRequestBody(textMedia)
        val bankPart = bankAccountId?.takeIf { it.isNotBlank() }?.toRequestBody(textMedia)
        val refPart = transferReference?.trim()?.takeIf { it.isNotBlank() }?.toRequestBody(textMedia)

        val receiptResult = unwrapResponse(
            api.uploadBookingReceipt(
                bookingId = bookingId,
                file = filePart,
                paymentChannel = channelPart,
                bankId = bankPart,
                referenceNumber = refPart,
            ),
        )
        if (receiptResult.booking != null) {
            receiptResult.booking.toDomain()
        } else {
            val detail = unwrapResponse(api.getBookingDetail(bookingId))
            (detail.booking ?: throw ApiHttpException(ApiError.ServerError(500, "تم رفع الإيصال بنجاح."))).toDomain()
        }
    }

    override suspend fun createHostedPayment(bookingId: String): ApiResult<HostedPaymentAttempt> = safeApiCall {
        val env = unwrapResponse(api.createHostedPayment(bookingId))
        val dto = env.attempt ?: env.payment
            ?: throw ApiHttpException(ApiError.ServerError(500, "لم يتم إرجاع بيانات محاولة الدفع من الخادم."))
        dto.toDomain()
    }

    override suspend fun getPaymentAttempt(attemptId: String): ApiResult<HostedPaymentAttempt> = safeApiCall {
        val env = unwrapResponse(api.getPaymentAttempt(attemptId))
        val dto = env.attempt ?: env.payment
            ?: throw ApiHttpException(ApiError.NotFound("محاولة الدفع غير موجودة."))
        dto.toDomain()
    }

    override suspend fun getPaymentReturn(key: String): ApiResult<HostedPaymentAttempt> = safeApiCall {
        val env = unwrapResponse(api.getPaymentReturn(key))
        val dto = env.attempt ?: env.payment
            ?: throw ApiHttpException(ApiError.NotFound("تعذر العثور على نتيجة الدفع."))
        dto.toDomain()
    }

    override suspend fun getFeePolicy(): ApiResult<FeePolicy> = safeApiCall {
        unwrapResponse(api.getFeePolicy()).toDomain()
    }

    override suspend fun createBookingRequest(
        bookingId: String,
        requestType: String,
        reason: String,
        newTripId: String?,
    ): ApiResult<BookingRequestRecord> = safeApiCall {
        val env: BookingRequestEnvelopeDto = unwrapResponse(
            api.createBookingRequest(
                CreateBookingRequestItemDto(
                    bookingId = bookingId,
                    requestType = requestType,
                    reason = reason.trim(),
                    newTripId = newTripId?.takeIf { it.isNotBlank() },
                ),
            ),
        )
        (env.request ?: env.item ?: throw ApiHttpException(ApiError.ServerError(500, "بيانات الطلب غير مكتملة."))).toDomain()
    }

    override suspend fun getBookingRequests(): ApiResult<List<BookingRequestRecord>> = safeApiCall {
        unwrapResponse(api.getBookingRequests()).items.orEmpty().map { it.toDomain() }
    }

    override suspend fun getTickets(): ApiResult<List<TicketRecord>> = getTicketsFiltered(null, null)

    override suspend fun getTicketsFiltered(bookingId: String?, status: String?): ApiResult<List<TicketRecord>> =
        getTicketsFiltered(bookingId, status, null, null, null, null)

    override suspend fun getTicketsFiltered(
        bookingId: String?,
        status: String?,
        bookingDateFrom: String?,
        bookingDateTo: String?,
        travelDateFrom: String?,
        travelDateTo: String?,
    ): ApiResult<List<TicketRecord>> = safeApiCall {
        val cleanBookingId = bookingId?.trim()?.takeIf { it.isNotEmpty() }
        val payload = unwrapResponse(
            api.getTickets(
                bookingId = cleanBookingId,
                ticketStatus = status?.trim()?.takeIf { it.isNotEmpty() && !it.equals("all", ignoreCase = true) },
                bookingDateFrom = bookingDateFrom?.trim()?.takeIf { it.isNotEmpty() },
                bookingDateTo = bookingDateTo?.trim()?.takeIf { it.isNotEmpty() },
                travelDateFrom = travelDateFrom?.trim()?.takeIf { it.isNotEmpty() },
                travelDateTo = travelDateTo?.trim()?.takeIf { it.isNotEmpty() },
            ),
        )
        val items = (payload.items ?: payload.tickets).orEmpty().map { it.toDomain() }
        if (cleanBookingId != null) {
            items.filter { it.bookingId == cleanBookingId || it.bookingId.isBlank() }
        } else {
            items
        }
    }

    override suspend fun getTicketDetail(ticketId: String): ApiResult<TicketRecord> = safeApiCall {
        val envelope = unwrapResponse(api.getTicketDetail(ticketId))
        (envelope.ticket ?: throw ApiHttpException(ApiError.NotFound("التذكرة غير موجودة."))).toDomain()
    }

    override suspend fun verifyTicketQr(qrToken: String): ApiResult<TicketRecord> = safeApiCall {
        val envelope = unwrapResponse(api.verifyTicketQr(qrToken))
        (envelope.ticket ?: throw ApiHttpException(ApiError.NotFound("التذكرة غير صالحة أو غير موجودة."))).toDomain()
    }

    override suspend fun getNotifications(): ApiResult<List<AppNotification>> = safeApiCall {
        val payload = unwrapResponse(api.getNotifications())
        (payload.items ?: payload.notifications).orEmpty().map { it.toDomain() }
    }

    override suspend fun markNotificationRead(notificationId: String): ApiResult<Unit> = safeApiCall {
        unwrapUnitResponse(api.markNotificationRead(notificationId))
    }

    override suspend fun getCmsPages(): ApiResult<List<CmsPageSummary>> = safeApiCall {
        val payload = unwrapResponse(api.getCmsPages())
        (payload.items ?: payload.pages).orEmpty().map { it.toDomain() }
    }

    override suspend fun getCmsPage(slug: String): ApiResult<CmsPageDetail> = safeApiCall {
        val env = unwrapResponse(api.getCmsPage(slug))
        (env.page ?: env.item ?: throw ApiHttpException(ApiError.NotFound("الصفحة غير موجودة."))).toDomain()
    }

    override suspend fun getContactChannels(): ApiResult<List<ContactChannelOption>> = safeApiCall {
        val payload = unwrapResponse(api.getContactChannels())
        (payload.items ?: payload.channels).orEmpty().map { it.toDomain() }
    }

    override suspend fun sendContactMessage(
        name: String,
        email: String,
        phone: String?,
        subject: String,
        message: String,
    ): ApiResult<Unit> = safeApiCall {
        unwrapUnitResponse(
            api.sendContactMessage(
                ContactMessageRequestDto(
                    name = name.trim(),
                    email = email.trim(),
                    phone = phone?.trim()?.takeIf { it.isNotEmpty() },
                    subject = subject.trim(),
                    message = message.trim(),
                    website = "",
                ),
            ),
        )
    }

    override suspend fun getAppStatus(): ApiResult<AppStatusInfo> = configSupport.getAppStatus()

    override suspend fun checkAppVersion(currentVersion: String): ApiResult<AppVersionInfo> =
        configSupport.checkAppVersion(currentVersion)

    override suspend fun submitErrorReport(report: QueuedErrorReport): ApiResult<ErrorReportResult> =
        configSupport.submitErrorReport(report)

    override suspend fun getAndroidAppSettings(): ApiResult<AndroidAppSettings> =
        configSupport.getAndroidAppSettings()

    override suspend fun getAndroidAppSections(): ApiResult<List<AppSectionItem>> =
        configSupport.getAndroidAppSections()

    override suspend fun getAndroidAppHomeElements(): ApiResult<List<HomeBannerElement>> =
        configSupport.getAndroidAppHomeElements()

    override suspend fun syncAndroidConfig(
        sinceRevision: Long,
        currentVersion: String,
        buildNumber: Int,
    ): ApiResult<RemoteSyncBundle> = configSupport.syncAndroidConfig(sinceRevision, currentVersion, buildNumber)

    override suspend fun loadCachedRemoteConfig(): RemoteSyncBundle? =
        configSupport.loadCachedRemoteConfig()

    override suspend fun getLastSyncAtMs(): Long = configSupport.getLastSyncAtMs()

    override suspend fun getCachedConfigRevision(): Long = configSupport.getCachedConfigRevision()

    override suspend fun hydrateDynamicConnection() = configSupport.hydrateDynamicConnection()

    override suspend fun markCurrentBaseUrlHealthy() = configSupport.markCurrentBaseUrlHealthy()

    override suspend fun rollbackApiBaseUrl(): String = configSupport.rollbackApiBaseUrl()

    override suspend fun probeAndAdoptCandidateBaseUrl(candidateUrl: String?): Boolean =
        configSupport.probeAndAdoptCandidateBaseUrl(candidateUrl)

    override suspend fun getRegistrationSettings(): ApiResult<RegistrationSettings> =
        configSupport.getRegistrationSettings()

    override suspend fun getPassengerFields(
        nationalityCode: String?,
        visaTypeId: String?,
        channel: String,
    ): ApiResult<List<PassengerFieldDef>> = configSupport.getPassengerFields(nationalityCode, visaTypeId, channel)

    override suspend fun getVisaTypes(): ApiResult<List<VisaTypeOption>> = configSupport.getVisaTypes()

    override suspend fun getPassportRules(): ApiResult<PassportRulesConfig> = configSupport.getPassportRules()

    override suspend fun getTicketTemplate(channel: String): ApiResult<TicketTemplate> =
        configSupport.getTicketTemplate(channel)

    override suspend fun getTimezones(): ApiResult<List<TimezoneOption>> = configSupport.getTimezones()

    override suspend fun getLanguageContext(): ApiResult<LanguageContextInfo> = configSupport.getLanguageContext()

    override suspend fun getCmsMenus(): ApiResult<List<CmsMenuItem>> = configSupport.getCmsMenus()

    override suspend fun getCmsContactBranches(): ApiResult<List<CmsContactBranch>> =
        configSupport.getCmsContactBranches()

    override suspend fun getTripDisplaySettings(): ApiResult<TripDisplaySettings> =
        configSupport.getTripDisplaySettings()

    override suspend fun getMyTimezone(): ApiResult<UserTimezoneInfo> = configSupport.getMyTimezone()

    override suspend fun updateMyTimezone(timezone: String): ApiResult<UserTimezoneInfo> =
        configSupport.updateMyTimezone(timezone)

    override suspend fun getSavedPassengers(): ApiResult<List<SavedPassenger>> =
        configSupport.getSavedPassengers()

    override suspend fun getSavedPassenger(passengerId: String): ApiResult<SavedPassenger> =
        configSupport.getSavedPassenger(passengerId)

    override suspend fun createSavedPassenger(input: SavedPassengerUpsert): ApiResult<SavedPassenger> =
        configSupport.createSavedPassenger(input)

    override suspend fun updateSavedPassenger(
        passengerId: String,
        input: SavedPassengerUpsert,
    ): ApiResult<SavedPassenger> = configSupport.updateSavedPassenger(passengerId, input)

    override suspend fun deleteSavedPassenger(passengerId: String): ApiResult<Unit> =
        configSupport.deleteSavedPassenger(passengerId)

    override suspend fun uploadPassportDocument(
        bytes: ByteArray,
        fileName: String,
        mimeType: String,
        passengerId: String?,
        bookingId: String?,
    ): ApiResult<PassportDocument> = configSupport.uploadPassportDocument(bytes, fileName, mimeType, passengerId, bookingId)

    override suspend fun getMyDevices(): ApiResult<List<TrustedDeviceItem>> = configSupport.getMyDevices()

    override suspend fun checkDeviceStatus(): ApiResult<TrustedDeviceStatus> = configSupport.checkDeviceStatus()

    override suspend fun trustCurrentDevice(): ApiResult<TrustedDeviceTrustResult> =
        configSupport.trustCurrentDevice()

    override suspend fun untrustDevice(deviceIdentifier: String): ApiResult<Unit> =
        configSupport.untrustDevice(deviceIdentifier)

    private suspend fun enrichTripsWithCompanyMedia(trips: List<TripSummary>): List<TripSummary> {
        if (trips.isEmpty()) return trips
        if (trips.none { it.galleryImages.isEmpty() || it.carrierLogoUrl.isNullOrBlank() }) {
            return trips
        }
        val companies = cachedCompanies ?: runCatching {
            unwrapResponse(api.getCompanies()).items.orEmpty()
        }.getOrNull()?.also { fetched ->
            if (fetched.isNotEmpty()) cachedCompanies = fetched
        }.orEmpty()
        if (companies.isEmpty()) return trips

        return trips.map { trip ->
            if (trip.galleryImages.isNotEmpty() && !trip.carrierLogoUrl.isNullOrBlank()) {
                return@map trip
            }
            val matched = findCompanyForTrip(trip, companies) ?: return@map trip
            val resolvedLogo = trip.carrierLogoUrl?.takeIf { it.isNotBlank() } ?: matched.resolvedLogoUrl()
            val resolvedGallery = if (trip.galleryImages.isNotEmpty()) {
                trip.galleryImages
            } else {
                matched.resolvedGalleryUrls()
            }
            trip.copy(
                carrierLogoUrl = resolvedLogo,
                galleryImages = resolvedGallery,
            )
        }
    }

    private fun findCompanyForTrip(trip: TripSummary, companies: List<CompanyDto>): CompanyDto? {
        val cid = trip.companyId?.trim()?.takeIf { it.isNotEmpty() }
        if (cid != null) {
            companies.firstOrNull { it.id?.trim() == cid }?.let { return it }
        }
        val name = trip.carrierName.trim()
        if (name.isEmpty()) return null
        return companies.firstOrNull { company ->
            company.tradeName?.trim().equals(name, ignoreCase = true) ||
                company.legalName?.trim().equals(name, ignoreCase = true) ||
                company.name?.trim().equals(name, ignoreCase = true)
        }
    }

    private suspend fun ensureBearerTokenAfterAuth(auth: AuthResponseDto) {
        val directToken = auth.token ?: auth.accessToken
        if (!directToken.isNullOrBlank()) return
        val tokenResponse = runCatching {
            api.exchangeToken(TokenExchangeRequestDto(name = "تطبيق رحلة Android"))
        }.getOrNull() ?: return
        if (tokenResponse.isSuccessful) {
            val data = tokenResponse.body()?.data ?: return
            persistAuthTokens(data.token ?: data.accessToken, data.csrfToken)
        }
    }

    private suspend fun persistAuthTokens(token: String?, csrfToken: String?) {
        if (!token.isNullOrBlank()) {
            sessionStorage.saveBearerToken(token)
        }
        if (!csrfToken.isNullOrBlank()) {
            sessionStorage.saveCsrfToken(csrfToken)
        }
    }

    private suspend inline fun <T> safeApiCall(crossinline block: suspend () -> T): ApiResult<T> {
        if (!isConfiguredProvider()) {
            return ApiResult.Error(ApiError.UnconfiguredBackend())
        }
        return try {
            ApiResult.Success(block())
        } catch (ex: ApiHttpException) {
            if (ex.error is ApiError.SessionExpired) {
                cookieJar.clear()
                sessionStorage.clearSession()
            }
            if (ex.error is ApiError.ServerError) {
                onCriticalError?.invoke("api_request", ex.error)
            }
            ApiResult.Error(ex.error)
        } catch (t: Throwable) {
            val mapped = ApiErrorMapper.fromException(t)
            if (mapped is ApiError.Unknown) {
                onCriticalError?.invoke("api_request", mapped)
            }
            ApiResult.Error(mapped)
        }
    }

    private suspend fun fetchOtpConfigSafely(
        email: String? = null,
        phone: String? = null,
    ): OtpChannelsPayloadDto? = runCatching {
        unwrapResponse(
            api.getOtpChannels(
                email = email?.trim()?.takeIf { it.isNotEmpty() },
                phone = phone?.trim()?.takeIf { it.isNotEmpty() },
            ),
        )
    }.getOrNull()

    private fun preferredOtpChannel(config: OtpChannelsPayloadDto?): String? {
        val enabledChannel = config?.channels.orEmpty()
            .firstOrNull { (it.enabled ?: true) && !(it.channel ?: it.id).isNullOrBlank() }
            ?.let { it.channel ?: it.id }
        return enabledChannel ?: config?.settings?.defaultChannel?.takeIf { it.isNotBlank() }
    }

    private fun mergeOtpChannels(challenge: OtpChallenge, config: OtpChannelsPayloadDto?): OtpChallenge {
        val available = if (challenge.availableChannels.isNotEmpty()) {
            challenge.availableChannels
        } else {
            config?.channels.orEmpty().map { it.toDomain() }.filter { it.id.isNotBlank() }
        }
        val channel = challenge.channel.ifBlank { preferredOtpChannel(config).orEmpty() }
        return challenge.copy(
            channel = channel,
            availableChannels = available,
        )
    }

    private fun unwrapAuthEnvelope(
        response: Response<ApiEnvelope<AuthResponseDto>>,
    ): Pair<ApiEnvelope<AuthResponseDto>?, AuthResponseDto> {
        if (!response.isSuccessful) {
            val rawError = response.errorBody()?.string()
            throw ApiHttpException(ApiErrorMapper.fromHttp(response.code(), rawError))
        }
        val body = response.body()
        if (body?.success == false) {
            val errCode = body.errorCode.orEmpty().uppercase()
            val errMsg = body.message ?: "تعذر إتمام الطلب على الخادم."
            RihlaNetLog.w("Envelope success=false (http=${response.code()}, code=$errCode): $errMsg")
            throw ApiHttpException(
                if (errCode == "AUTH_REQUIRED") ApiError.SessionExpired(errMsg)
                else ApiError.ServerError(httpCode = response.code(), userMessage = errMsg),
            )
        }
        val data = body?.data
        if (data != null) return body to data
        if (response.code() == 202 || body?.otpRequired == true || body?.requiresOtp == true) {
            return body to AuthResponseDto(
                otpRequired = body?.otpRequired,
                requiresOtp = body?.requiresOtp,
                message = body?.message,
            )
        }
        throw ApiHttpException(
            ApiError.ServerError(
                httpCode = response.code(),
                userMessage = body?.message ?: "استجابة الخادم فارغة أو غير مكتملة.",
            ),
        )
    }

    private fun <T> unwrapResponse(response: Response<ApiEnvelope<T>>): T {
        if (!response.isSuccessful) {
            val rawError = response.errorBody()?.string()
            throw ApiHttpException(ApiErrorMapper.fromHttp(response.code(), rawError))
        }
        val body = response.body()
        if (body?.success == false) {
            val errCode = body.errorCode.orEmpty().uppercase()
            val errMsg = body.message ?: "تعذر إتمام الطلب على الخادم."
            RihlaNetLog.w("Envelope success=false (http=${response.code()}, code=$errCode): $errMsg")
            throw ApiHttpException(
                if (errCode == "AUTH_REQUIRED") ApiError.SessionExpired(errMsg)
                else ApiError.ServerError(httpCode = response.code(), userMessage = errMsg),
            )
        }
        if (body?.data != null) return body.data
        throw ApiHttpException(
            ApiError.ServerError(
                httpCode = response.code(),
                userMessage = body?.message ?: "استجابة الخادم فارغة أو غير مكتملة.",
            ),
        )
    }

    private fun unwrapUnitResponse(response: Response<EmptyEnvelopeDto>) {
        if (!response.isSuccessful) {
            val rawError = response.errorBody()?.string()
            throw ApiHttpException(ApiErrorMapper.fromHttp(response.code(), rawError))
        }
        val body = response.body()
        if (body != null && body.success == false) {
            throw ApiHttpException(
                ApiError.ServerError(
                    httpCode = response.code(),
                    userMessage = body.message ?: "تعذر إتمام الطلب على الخادم.",
                ),
            )
        }
    }

    private class ApiHttpException(val error: ApiError) : Exception(error.userMessage)
}

object PaymentOptionsParser {
    private val moshi: Moshi = RetrofitProvider.createMoshi()
    private val anyMapAdapter = moshi.adapter<Map<String, Any>>(
        Types.newParameterizedType(Map::class.java, String::class.java, Any::class.java),
    )
    private val channelAdapter = moshi.adapter(PaymentChannelDto::class.java)
    private val bankAdapter = moshi.adapter(BankAccountDto::class.java)

    fun parse(rawJson: String): List<PaymentChannelOption> {
        if (rawJson.isBlank()) return emptyList()
        val envelope = runCatching { anyMapAdapter.fromJson(rawJson) }.getOrNull() ?: return emptyList()
        val data = envelope["data"] ?: return emptyList()

        return when (data) {
            is List<*> -> data.mapNotNull { parseChannelItem(it) }
            is Map<*, *> -> parseObjectPayload(data)
            else -> emptyList()
        }
    }

    private fun parseObjectPayload(data: Map<*, *>): List<PaymentChannelOption> {
        val rawBanks = (data["banks"] as? List<*>)
            ?: (data["bank_accounts"] as? List<*>)
            ?: emptyList<Any>()
        val topLevelBanks = rawBanks.mapNotNull { parseBankItem(it) }
        val taxSettings = parseTaxSettings(data["tax"] as? Map<*, *>)

        val gateway = data["gateway"] as? Map<*, *>
        val providers = (gateway?.get("providers") as? List<*>)?.filterIsInstance<Map<*, *>>().orEmpty()
        val parsedProviders = providers.map { p ->
            GatewayProviderOption(
                code = (p["code"] as? String).orEmpty(),
                displayName = (p["display_name_ar"] as? String)
                    ?.takeIf { it.isNotBlank() }
                    ?: (p["display_name"] as? String)?.takeIf { it.isNotBlank() }
                    ?: (p["display_name_en"] as? String)?.takeIf { it.isNotBlank() }
                    ?: (p["name"] as? String)?.takeIf { it.isNotBlank() }
                    ?: (p["code"] as? String).orEmpty(),
                description = (p["description"] as? String).orEmpty(),
                methods = (p["methods"] as? List<*>)?.mapNotNull { it?.toString() }.orEmpty(),
            )
        }

        val rawChannels = (data["channels"] as? List<*>)
            ?: (data["methods"] as? List<*>)
            ?: (data["payment_methods"] as? List<*>)
            ?: (data["options"] as? List<*>)
            ?: (data["payment_options"] as? List<*>)

        if (!rawChannels.isNullOrEmpty()) {
            return rawChannels.mapNotNull { item ->
                val parsed = parseChannelItem(item) ?: return@mapNotNull null
                parsed.copy(
                    bankAccounts = if (parsed.bankAccounts.isEmpty() && topLevelBanks.isNotEmpty() &&
                        (parsed.requiresReceiptUpload || parsed.code.contains("bank", ignoreCase = true))
                    ) {
                        topLevelBanks
                    } else {
                        parsed.bankAccounts
                    },
                    taxSettings = taxSettings,
                    gatewayProviders = if (parsed.code.contains("gateway", ignoreCase = true)) parsedProviders else emptyList(),
                )
            }
        }

        val settings = data["settings"] as? Map<*, *>
        val result = mutableListOf<PaymentChannelOption>()

        val allowBank = settings == null || isEnabledFlag(settings["allow_bank_transfer"])
        if (allowBank && topLevelBanks.isNotEmpty()) {
            result.add(
                PaymentChannelOption(
                    id = "bank_transfer",
                    code = "bank_transfer",
                    name = "التحويل البنكي",
                    requiresTransferReference = true,
                    requiresReceiptUpload = true,
                    bankAccounts = topLevelBanks,
                    taxSettings = taxSettings,
                ),
            )
        }

        if (isEnabledFlag(settings?.get("allow_company_payment"))) {
            result.add(
                PaymentChannelOption(
                    id = "company",
                    code = "company",
                    name = "الدفع في مكتب الشركة",
                    requiresTransferReference = false,
                    requiresReceiptUpload = false,
                    taxSettings = taxSettings,
                ),
            )
        }

        if (parsedProviders.isNotEmpty()) {
            val firstProvider = parsedProviders.first()
            val label = firstProvider.displayName.ifBlank { "الدفع الإلكتروني" }
            result.add(
                PaymentChannelOption(
                    id = "gateway",
                    code = "gateway",
                    name = label,
                    requiresTransferReference = false,
                    requiresReceiptUpload = false,
                    taxSettings = taxSettings,
                    gatewayProviders = parsedProviders,
                ),
            )
        }

        if (isEnabledFlag(settings?.get("allow_agent_payment"))) {
            result.add(
                PaymentChannelOption(
                    id = "agent",
                    code = "agent",
                    name = "عبر الوكيل",
                    requiresTransferReference = false,
                    requiresReceiptUpload = false,
                    taxSettings = taxSettings,
                ),
            )
        }

        if (result.isEmpty() && topLevelBanks.isNotEmpty()) {
            result.add(
                PaymentChannelOption(
                    id = "bank_transfer",
                    code = "bank_transfer",
                    name = "التحويل البنكي",
                    requiresTransferReference = true,
                    requiresReceiptUpload = true,
                    bankAccounts = topLevelBanks,
                    taxSettings = taxSettings,
                ),
            )
        }
        return result
    }

    private fun parseTaxSettings(raw: Map<*, *>?): TaxSettings? {
        if (raw == null) return null
        val enabled = isEnabledFlag(raw["enabled"])
        val rate = (raw["rate"] as? Number)?.toDouble()
            ?: (raw["rate"] as? String)?.toDoubleOrNull()
            ?: 0.0
        val labelAr = (raw["label_ar"] as? String).orEmpty()
        val invoiceMode = (raw["invoice_mode"] as? String)?.ifBlank { "exclusive" } ?: "exclusive"
        return TaxSettings(
            enabled = enabled,
            rate = rate,
            labelAr = labelAr,
            invoiceMode = invoiceMode,
        )
    }

    private fun isEnabledFlag(raw: Any?): Boolean = when (raw) {
        is Boolean -> raw
        is Number -> raw.toInt() == 1
        is String -> raw == "1" || raw.equals("true", ignoreCase = true)
        else -> false
    }

    private fun parseChannelItem(raw: Any?): PaymentChannelOption? {
        val map = raw as? Map<*, *> ?: return null
        val json = runCatching {
            @Suppress("UNCHECKED_CAST")
            anyMapAdapter.toJson(map as Map<String, Any>)
        }.getOrNull() ?: return null
        return runCatching { channelAdapter.fromJson(json)?.toDomain() }.getOrNull()
    }

    private fun parseBankItem(raw: Any?): BankAccountOption? {
        val map = raw as? Map<*, *> ?: return null
        val json = runCatching {
            @Suppress("UNCHECKED_CAST")
            anyMapAdapter.toJson(map as Map<String, Any>)
        }.getOrNull() ?: return null
        return runCatching { bankAdapter.fromJson(json)?.toDomain() }.getOrNull()
    }
}
