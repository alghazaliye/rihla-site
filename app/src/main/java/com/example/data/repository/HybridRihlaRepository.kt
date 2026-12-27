package com.example.data.repository

import com.example.core.config.NetworkConfig
import com.example.core.network.ApiError
import com.example.core.network.ApiResult
import com.example.core.network.QueuedErrorReport
import com.example.data.local.LocalRihlaDataSource
import com.example.domain.model.AndroidAppSettings
import com.example.domain.model.AppLanguage
import com.example.domain.model.AppNotification
import com.example.domain.model.AppSectionItem
import com.example.domain.model.AppStatusInfo
import com.example.domain.model.AppVersionInfo
import com.example.domain.model.BookingRecord
import com.example.domain.model.BookingRequestRecord
import com.example.domain.model.CityOption
import com.example.domain.model.CmsPageDetail
import com.example.domain.model.CmsPageSummary
import com.example.domain.model.ContactChannelOption
import com.example.domain.model.CountryOption
import com.example.domain.model.CurrencyOption
import com.example.domain.model.CustomerSavedProfile
import com.example.domain.model.ErrorReportResult
import com.example.domain.model.FeePolicy
import com.example.domain.model.HomeBannerElement
import com.example.domain.model.HostedPaymentAttempt
import com.example.domain.model.OtpChallenge
import com.example.domain.model.OtpChannel
import com.example.domain.model.OtpPurpose
import com.example.domain.model.PassengerFieldDef
import com.example.domain.model.PassengerForm
import com.example.domain.model.PassportDocument
import com.example.domain.model.PassportRulesConfig
import com.example.domain.model.PaymentChannelOption
import com.example.domain.model.RegistrationSettings
import com.example.domain.model.RouteSummary
import com.example.domain.model.SavedPassenger
import com.example.domain.model.SavedPassengerUpsert
import com.example.domain.model.SeatMap
import com.example.domain.model.StationOption
import com.example.domain.model.ThemeMode
import com.example.domain.model.TicketRecord
import com.example.domain.model.TicketTemplate
import com.example.domain.model.TimezoneOption
import com.example.domain.model.TripDetail
import com.example.domain.model.TripSummary
import com.example.domain.model.TrustedDeviceItem
import com.example.domain.model.TrustedDeviceStatus
import com.example.domain.model.TrustedDeviceTrustResult
import com.example.domain.model.UserActivityItem
import com.example.domain.model.UserProfile
import com.example.domain.model.UserSessionItem
import com.example.domain.model.UserTimezoneInfo
import com.example.domain.model.VisaTypeOption
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext
import kotlinx.coroutines.withTimeoutOrNull

/**
 * Coordinates between the live Rihla PHP API ([RihlaRepositoryImpl]) and the local seeded
 * catalog/session store ([LocalRihlaDataSource]) when offline/unreachable.
 *
 * CRITICAL SAFETY: Non-idempotent mutations (`createBooking`, `createHostedPayment`) NEVER
 * silently fall back to local simulation when a live remote attempt fails with Timeout/NetworkUnavailable.
 */
class HybridRihlaRepository(
    private val remote: RihlaRepository,
    private val local: LocalRihlaDataSource = LocalRihlaDataSource(),
    private val probeTimeoutMs: Long = 2_500L,
    private val isConfiguredProvider: () -> Boolean = { NetworkConfig.isConfigured },
) : RihlaRepository {

    private val modeMutex = Mutex()
    @Volatile
    private var modeResolved: Boolean = false

    private val _isLocalDemoMode = MutableStateFlow(false)
    val isLocalDemoMode: StateFlow<Boolean> = _isLocalDemoMode.asStateFlow()

    override val languageFlow: Flow<AppLanguage> = remote.languageFlow
    override suspend fun hasExplicitLanguage(): Boolean = remote.hasExplicitLanguage()
    override suspend fun setLanguage(language: AppLanguage) = remote.setLanguage(language)

    override val themeModeFlow: Flow<ThemeMode> = remote.themeModeFlow
    override suspend fun setThemeMode(mode: ThemeMode) = remote.setThemeMode(mode)

    override val timezoneFlow: Flow<String> = remote.timezoneFlow
    override val onboardingSeenFlow: Flow<Boolean> = remote.onboardingSeenFlow
    override suspend fun setOnboardingSeen(seen: Boolean) = remote.setOnboardingSeen(seen)
    override suspend fun getLocalDeviceIdentifier(): String = remote.getLocalDeviceIdentifier()
    override suspend fun isLocalTrustValid(): Boolean = remote.isLocalTrustValid()

    override suspend fun checkHealth(): ApiResult<Boolean> {
        if (isConfiguredProvider()) {
            _isLocalDemoMode.value = false
            modeResolved = true
            return remote.checkHealth()
        }
        resolveBackendReachability()
        return ApiResult.Success(true)
    }

    private suspend fun resolveBackendReachability() {
        if (isConfiguredProvider()) {
            _isLocalDemoMode.value = false
            modeResolved = true
            return
        }
        if (modeResolved) return
        modeMutex.withLock {
            if (modeResolved) return
            if (!isConfiguredProvider()) {
                _isLocalDemoMode.value = true
                modeResolved = true
                return
            }
            val probeResult = withContext(Dispatchers.IO) {
                withTimeoutOrNull(probeTimeoutMs) {
                    remote.checkHealth()
                }
            }
            val reachable = probeResult is ApiResult.Success && probeResult.data
            _isLocalDemoMode.value = !reachable
            modeResolved = true
        }
    }

    private suspend inline fun <T> execute(
        crossinline remoteCall: suspend () -> ApiResult<T>,
        crossinline localCall: suspend () -> ApiResult<T>,
    ): ApiResult<T> {
        if (isConfiguredProvider()) {
            _isLocalDemoMode.value = false
            modeResolved = true
            return remoteCall()
        }
        resolveBackendReachability()
        return localCall()
    }

    private suspend inline fun <T> executeRemoteOnly(
        crossinline remoteCall: suspend () -> ApiResult<T>,
        crossinline unavailableWhenDemo: suspend () -> ApiResult<T>,
    ): ApiResult<T> {
        if (isConfiguredProvider()) {
            _isLocalDemoMode.value = false
            modeResolved = true
            return remoteCall()
        }
        resolveBackendReachability()
        return unavailableWhenDemo()
    }

    override suspend fun getCurrentUser(): ApiResult<UserProfile> =
        execute(remoteCall = { remote.getCurrentUser() }, localCall = { local.getCurrentUser() })

    override suspend fun login(identifier: String, password: String): ApiResult<LoginOutcome> =
        execute(
            remoteCall = { remote.login(identifier, password) },
            localCall = { local.login(identifier, password) },
        )

    override suspend fun loginWithOtpMode(
        identifier: String,
        password: String,
        otpMode: String?,
    ): ApiResult<LoginOutcome> = execute(
        remoteCall = { remote.loginWithOtpMode(identifier, password, otpMode) },
        localCall = { local.login(identifier, password) },
    )

    override suspend fun register(
        fullName: String,
        phoneCountryCode: String,
        phone: String,
        countryId: String,
        cityId: String,
        email: String,
        password: String,
    ): ApiResult<LoginOutcome> = execute(
        remoteCall = {
            remote.register(fullName, phoneCountryCode, phone, countryId, cityId, email, password)
        },
        localCall = {
            local.register(fullName, phoneCountryCode, phone, countryId, cityId, email, password)
        },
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
    ): ApiResult<LoginOutcome> = execute(
        remoteCall = {
            remote.registerWithUsername(fullName, username, phoneCountryCode, phone, countryId, cityId, email, password)
        },
        localCall = {
            local.register(fullName, phoneCountryCode, phone, countryId, cityId, email, password)
        },
    )

    override suspend fun requestRegistrationOtp(
        fullName: String,
        phoneCountryCode: String,
        phone: String,
        countryId: String,
        cityId: String,
        email: String,
        password: String,
        channel: String?,
    ): ApiResult<OtpChallenge> = execute(
        remoteCall = {
            remote.requestRegistrationOtp(fullName, phoneCountryCode, phone, countryId, cityId, email, password, channel)
        },
        localCall = { local.requestOtp(email, OtpPurpose.REGISTRATION, channel) },
    )

    override suspend fun getOtpChannels(): ApiResult<List<OtpChannel>> =
        execute(remoteCall = { remote.getOtpChannels() }, localCall = { local.getOtpChannels() })

    override suspend fun getOtpChannelsFor(email: String?, phone: String?): ApiResult<List<OtpChannel>> =
        execute(remoteCall = { remote.getOtpChannelsFor(email, phone) }, localCall = { local.getOtpChannels() })

    override suspend fun requestOtp(
        identifier: String,
        purpose: OtpPurpose,
        channel: String?,
    ): ApiResult<OtpChallenge> = execute(
        remoteCall = { remote.requestOtp(identifier, purpose, channel) },
        localCall = { local.requestOtp(identifier, purpose, channel) },
    )

    override suspend fun resendOtp(challengeId: String, channel: String): ApiResult<OtpChallenge> =
        execute(
            remoteCall = { remote.resendOtp(challengeId, channel) },
            localCall = { local.resendOtp(challengeId, channel) },
        )

    override suspend fun resendOtpWithPurpose(
        challengeId: String,
        channel: String,
        purpose: OtpPurpose,
    ): ApiResult<OtpChallenge> = execute(
        remoteCall = { remote.resendOtpWithPurpose(challengeId, channel, purpose) },
        localCall = { local.resendOtp(challengeId, channel).let { res ->
            if (res is ApiResult.Success) ApiResult.Success(res.data.copy(purpose = purpose)) else res
        } },
    )

    override suspend fun getOtpStatus(challengeId: String): ApiResult<OtpChallenge> =
        executeRemoteOnly(
            remoteCall = { remote.getOtpStatus(challengeId) },
            unavailableWhenDemo = { ApiResult.Error(ApiError.UnsupportedEndpoint("غير متاح في الوضع المحلي.")) },
        )

    override suspend fun verifyOtp(
        challengeId: String,
        code: String,
        purpose: OtpPurpose,
    ): ApiResult<UserProfile?> = execute(
        remoteCall = { remote.verifyOtp(challengeId, code, purpose) },
        localCall = { local.verifyOtp(challengeId, code, purpose) },
    )

    override suspend fun requestPasswordRecovery(identifier: String): ApiResult<OtpChallenge> =
        execute(
            remoteCall = { remote.requestPasswordRecovery(identifier) },
            localCall = { local.requestOtp(identifier, OtpPurpose.PASSWORD_RECOVERY, null) },
        )

    override suspend fun resetPassword(challengeId: String, newPassword: String): ApiResult<Unit> =
        execute(
            remoteCall = { remote.resetPassword(challengeId, newPassword) },
            localCall = { local.resetPassword(challengeId, newPassword) },
        )

    override suspend fun refreshToken(): ApiResult<Boolean> =
        executeRemoteOnly(
            remoteCall = { remote.refreshToken() },
            unavailableWhenDemo = { ApiResult.Success(true) },
        )

    override suspend fun updateProfile(
        fullName: String,
        email: String,
        phoneCountryCode: String,
        phone: String,
        newPassword: String?,
    ): ApiResult<UserProfile> = execute(
        remoteCall = { remote.updateProfile(fullName, email, phoneCountryCode, phone, newPassword) },
        localCall = { local.updateProfile(fullName, email, phoneCountryCode, phone, newPassword) },
    )

    override suspend fun uploadProfileImage(
        bytes: ByteArray,
        fileName: String,
        mimeType: String,
    ): ApiResult<UserProfile> = execute(
        remoteCall = { remote.uploadProfileImage(bytes, fileName, mimeType) },
        localCall = { local.updateProfileImageLocally() },
    )

    override suspend fun requestFieldVerification(
        field: String,
        value: String,
        channel: String?,
    ): ApiResult<OtpChallenge> = execute(
        remoteCall = { remote.requestFieldVerification(field, value, channel) },
        localCall = { local.requestOtp(value, OtpPurpose.VERIFICATION, channel) },
    )

    override suspend fun getCustomerProfile(): ApiResult<CustomerSavedProfile> =
        executeRemoteOnly(
            remoteCall = { remote.getCustomerProfile() },
            unavailableWhenDemo = { ApiResult.Success(CustomerSavedProfile()) },
        )

    override suspend fun updateCustomerProfile(profile: CustomerSavedProfile): ApiResult<CustomerSavedProfile> =
        executeRemoteOnly(
            remoteCall = { remote.updateCustomerProfile(profile) },
            unavailableWhenDemo = { ApiResult.Success(profile) },
        )

    override suspend fun getSessions(scope: String?): ApiResult<List<UserSessionItem>> =
        executeRemoteOnly(
            remoteCall = { remote.getSessions(scope) },
            unavailableWhenDemo = { ApiResult.Success(emptyList()) },
        )

    override suspend fun revokeSession(sessionId: String): ApiResult<Unit> =
        executeRemoteOnly(
            remoteCall = { remote.revokeSession(sessionId) },
            unavailableWhenDemo = { ApiResult.Success(Unit) },
        )

    override suspend fun revokeOtherSessions(): ApiResult<Unit> =
        executeRemoteOnly(
            remoteCall = { remote.revokeOtherSessions() },
            unavailableWhenDemo = { ApiResult.Success(Unit) },
        )

    override suspend fun getActivity(
        action: String?,
        from: String?,
        to: String?,
    ): ApiResult<List<UserActivityItem>> =
        executeRemoteOnly(
            remoteCall = { remote.getActivity(action, from, to) },
            unavailableWhenDemo = { ApiResult.Success(emptyList()) },
        )

    override suspend fun logout() {
        local.logout()
        if (!_isLocalDemoMode.value) {
            remote.logout()
        }
    }

    override suspend fun getCountries(): ApiResult<List<CountryOption>> =
        execute(remoteCall = { remote.getCountries() }, localCall = { local.getCountries() })

    override suspend fun getCities(countryId: String?): ApiResult<List<CityOption>> =
        execute(remoteCall = { remote.getCities(countryId) }, localCall = { local.getCities(countryId) })

    override suspend fun getCurrencies(): ApiResult<List<CurrencyOption>> =
        executeRemoteOnly(
            remoteCall = { remote.getCurrencies() },
            unavailableWhenDemo = { ApiResult.Success(emptyList()) },
        )

    override suspend fun getStations(cityId: String?): ApiResult<List<StationOption>> =
        executeRemoteOnly(
            remoteCall = { remote.getStations(cityId) },
            unavailableWhenDemo = { ApiResult.Success(emptyList()) },
        )

    override suspend fun getRoutes(): ApiResult<List<RouteSummary>> =
        executeRemoteOnly(
            remoteCall = { remote.getRoutes() },
            unavailableWhenDemo = { ApiResult.Success(emptyList()) },
        )

    override suspend fun getRouteDetail(routeId: String): ApiResult<RouteSummary> =
        executeRemoteOnly(
            remoteCall = { remote.getRouteDetail(routeId) },
            unavailableWhenDemo = { ApiResult.Error(ApiError.UnsupportedEndpoint("غير متاح في الوضع المحلي.")) },
        )

    override suspend fun getUpcomingTrips(limit: Int): ApiResult<List<TripSummary>> =
        execute(remoteCall = { remote.getUpcomingTrips(limit) }, localCall = { local.getUpcomingTrips(limit) })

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
    ): ApiResult<List<TripSummary>> = execute(
        remoteCall = { remote.searchTrips(originCityId, destinationCityId, date, passengers, busType) },
        localCall = { local.searchTrips(originCityId, destinationCityId, date, passengers) },
    )

    override suspend fun getTripDetail(tripId: String): ApiResult<TripDetail> =
        execute(remoteCall = { remote.getTripDetail(tripId) }, localCall = { local.getTripDetail(tripId) })

    override suspend fun getSeatMap(tripId: String, segmentId: String?): ApiResult<SeatMap> =
        execute(remoteCall = { remote.getSeatMap(tripId, segmentId) }, localCall = { local.getSeatMap(tripId, segmentId) })

    override suspend fun getPaymentChannels(): ApiResult<List<PaymentChannelOption>> =
        execute(remoteCall = { remote.getPaymentChannels() }, localCall = { local.getPaymentChannels() })

    override suspend fun createBooking(
        tripId: String,
        segmentId: String?,
        seatIds: List<String>,
        passengers: List<PassengerForm>,
        paymentChannelCode: String?,
        bankAccountId: String?,
        transferReference: String?,
    ): ApiResult<BookingRecord> {
        if (isConfiguredProvider()) {
            _isLocalDemoMode.value = false
            modeResolved = true
            return remote.createBooking(tripId, segmentId, seatIds, passengers, paymentChannelCode, bankAccountId, transferReference)
        }
        resolveBackendReachability()
        return local.createBooking(tripId, segmentId, seatIds, passengers, paymentChannelCode, bankAccountId, transferReference)
    }

    override suspend fun getBookings(): ApiResult<List<BookingRecord>> =
        execute(remoteCall = { remote.getBookings() }, localCall = { local.getBookings() })

    override suspend fun getBookingDetail(bookingId: String): ApiResult<BookingRecord> =
        execute(remoteCall = { remote.getBookingDetail(bookingId) }, localCall = { local.getBookingDetail(bookingId) })

    override suspend fun cancelBooking(bookingId: String, reason: String?): ApiResult<BookingRecord> =
        execute(
            remoteCall = { remote.cancelBooking(bookingId, reason) },
            localCall = { local.cancelBooking(bookingId, reason) },
        )

    override suspend fun submitBookingReview(
        bookingId: String,
        rating: Int,
        comment: String?,
    ): ApiResult<Unit> = executeRemoteOnly(
        remoteCall = { remote.submitBookingReview(bookingId, rating, comment) },
        unavailableWhenDemo = { ApiResult.Success(Unit) },
    )

    override suspend fun submitPaymentProof(
        bookingId: String,
        paymentChannelCode: String?,
        bankAccountId: String?,
        transferReference: String?,
        receiptBytes: ByteArray?,
        receiptFileName: String?,
        receiptMimeType: String?,
    ): ApiResult<BookingRecord> = execute(
        remoteCall = {
            remote.submitPaymentProof(
                bookingId,
                paymentChannelCode,
                bankAccountId,
                transferReference,
                receiptBytes,
                receiptFileName,
                receiptMimeType,
            )
        },
        localCall = {
            local.submitPaymentProof(bookingId, transferReference, receiptBytes)
        },
    )

    override suspend fun createHostedPayment(bookingId: String): ApiResult<HostedPaymentAttempt> =
        executeRemoteOnly(
            remoteCall = { remote.createHostedPayment(bookingId) },
            unavailableWhenDemo = { ApiResult.Error(ApiError.UnsupportedEndpoint("الدفع الإلكتروني يتطلب الاتصال بالخادم.")) },
        )

    override suspend fun getPaymentAttempt(attemptId: String): ApiResult<HostedPaymentAttempt> =
        executeRemoteOnly(
            remoteCall = { remote.getPaymentAttempt(attemptId) },
            unavailableWhenDemo = { ApiResult.Error(ApiError.UnsupportedEndpoint("الدفع الإلكتروني يتطلب الاتصال بالخادم.")) },
        )

    override suspend fun getPaymentReturn(key: String): ApiResult<HostedPaymentAttempt> =
        executeRemoteOnly(
            remoteCall = { remote.getPaymentReturn(key) },
            unavailableWhenDemo = { ApiResult.Error(ApiError.UnsupportedEndpoint("الدفع الإلكتروني يتطلب الاتصال بالخادم.")) },
        )

    override suspend fun getFeePolicy(): ApiResult<FeePolicy> =
        executeRemoteOnly(
            remoteCall = { remote.getFeePolicy() },
            unavailableWhenDemo = { ApiResult.Success(FeePolicy()) },
        )

    override suspend fun createBookingRequest(
        bookingId: String,
        requestType: String,
        reason: String,
        newTripId: String?,
    ): ApiResult<BookingRequestRecord> = executeRemoteOnly(
        remoteCall = { remote.createBookingRequest(bookingId, requestType, reason, newTripId) },
        unavailableWhenDemo = { ApiResult.Error(ApiError.UnsupportedEndpoint("يتطلب الاتصال بالخادم.")) },
    )

    override suspend fun getBookingRequests(): ApiResult<List<BookingRequestRecord>> =
        executeRemoteOnly(
            remoteCall = { remote.getBookingRequests() },
            unavailableWhenDemo = { ApiResult.Success(emptyList()) },
        )

    override suspend fun getTickets(): ApiResult<List<TicketRecord>> =
        execute(remoteCall = { remote.getTickets() }, localCall = { local.getTickets() })

    override suspend fun getTicketsFiltered(bookingId: String?, status: String?): ApiResult<List<TicketRecord>> =
        getTicketsFiltered(bookingId, status, null, null, null, null)

    override suspend fun getTicketsFiltered(
        bookingId: String?,
        status: String?,
        bookingDateFrom: String?,
        bookingDateTo: String?,
        travelDateFrom: String?,
        travelDateTo: String?,
    ): ApiResult<List<TicketRecord>> = execute(
        remoteCall = {
            remote.getTicketsFiltered(bookingId, status, bookingDateFrom, bookingDateTo, travelDateFrom, travelDateTo)
        },
        localCall = {
            local.getTickets(bookingId, status, bookingDateFrom, bookingDateTo, travelDateFrom, travelDateTo)
        },
    )

    override suspend fun getTicketDetail(ticketId: String): ApiResult<TicketRecord> =
        execute(remoteCall = { remote.getTicketDetail(ticketId) }, localCall = { local.getTicketDetail(ticketId) })

    override suspend fun verifyTicketQr(qrToken: String): ApiResult<TicketRecord> =
        executeRemoteOnly(
            remoteCall = { remote.verifyTicketQr(qrToken) },
            unavailableWhenDemo = { ApiResult.Error(ApiError.UnsupportedEndpoint("التحقق المباشر يتطلب الاتصال بالخادم.")) },
        )

    override suspend fun getNotifications(): ApiResult<List<AppNotification>> =
        execute(remoteCall = { remote.getNotifications() }, localCall = { local.getNotifications() })

    override suspend fun markNotificationRead(notificationId: String): ApiResult<Unit> =
        execute(
            remoteCall = { remote.markNotificationRead(notificationId) },
            localCall = { local.markNotificationRead(notificationId) },
        )

    override suspend fun getCmsPages(): ApiResult<List<CmsPageSummary>> =
        executeRemoteOnly(
            remoteCall = { remote.getCmsPages() },
            unavailableWhenDemo = { ApiResult.Success(emptyList()) },
        )

    override suspend fun getCmsPage(slug: String): ApiResult<CmsPageDetail> =
        executeRemoteOnly(
            remoteCall = { remote.getCmsPage(slug) },
            unavailableWhenDemo = { ApiResult.Error(ApiError.UnsupportedEndpoint("يتطلب الاتصال بالخادم.")) },
        )

    override suspend fun getContactChannels(): ApiResult<List<ContactChannelOption>> =
        executeRemoteOnly(
            remoteCall = { remote.getContactChannels() },
            unavailableWhenDemo = { ApiResult.Success(emptyList()) },
        )

    override suspend fun sendContactMessage(
        name: String,
        email: String,
        phone: String?,
        subject: String,
        message: String,
    ): ApiResult<Unit> = executeRemoteOnly(
        remoteCall = { remote.sendContactMessage(name, email, phone, subject, message) },
        unavailableWhenDemo = { ApiResult.Error(ApiError.UnsupportedEndpoint("يتطلب الاتصال بالخادم.")) },
    )

    override suspend fun getAppStatus(): ApiResult<AppStatusInfo> = execute(
        remoteCall = { remote.getAppStatus() },
        localCall = { local.getAppStatus() },
    )

    override suspend fun checkAppVersion(currentVersion: String): ApiResult<AppVersionInfo> = execute(
        remoteCall = { remote.checkAppVersion(currentVersion) },
        localCall = { local.getAppVersion() },
    )

    override suspend fun submitErrorReport(report: QueuedErrorReport): ApiResult<ErrorReportResult> = executeRemoteOnly(
        remoteCall = { remote.submitErrorReport(report) },
        unavailableWhenDemo = { ApiResult.Error(ApiError.UnsupportedEndpoint("يتطلب الاتصال بالخادم.")) },
    )

    override suspend fun getAndroidAppSettings(): ApiResult<AndroidAppSettings> = execute(
        remoteCall = { remote.getAndroidAppSettings() },
        localCall = { local.getAndroidAppSettings() },
    )

    override suspend fun getAndroidAppSections(): ApiResult<List<AppSectionItem>> = execute(
        remoteCall = { remote.getAndroidAppSections() },
        localCall = { local.getAndroidAppSections() },
    )

    override suspend fun getAndroidAppHomeElements(): ApiResult<List<HomeBannerElement>> = execute(
        remoteCall = { remote.getAndroidAppHomeElements() },
        localCall = { local.getAndroidAppHomeElements() },
    )

    override suspend fun getRegistrationSettings(): ApiResult<RegistrationSettings> = execute(
        remoteCall = { remote.getRegistrationSettings() },
        localCall = { local.getRegistrationSettings() },
    )

    override suspend fun getPassengerFields(
        nationalityCode: String?,
        visaTypeId: String?,
        channel: String,
    ): ApiResult<List<PassengerFieldDef>> = execute(
        remoteCall = { remote.getPassengerFields(nationalityCode, visaTypeId, channel) },
        localCall = { local.getPassengerFields() },
    )

    override suspend fun getVisaTypes(): ApiResult<List<VisaTypeOption>> = execute(
        remoteCall = { remote.getVisaTypes() },
        localCall = { local.getVisaTypes() },
    )

    override suspend fun getPassportRules(): ApiResult<PassportRulesConfig> = execute(
        remoteCall = { remote.getPassportRules() },
        localCall = { local.getPassportRules() },
    )

    override suspend fun getTicketTemplate(channel: String): ApiResult<TicketTemplate> = execute(
        remoteCall = { remote.getTicketTemplate(channel) },
        localCall = { local.getTicketTemplate() },
    )

    override suspend fun getTimezones(): ApiResult<List<TimezoneOption>> = execute(
        remoteCall = { remote.getTimezones() },
        localCall = { local.getTimezones() },
    )

    override suspend fun getMyTimezone(): ApiResult<UserTimezoneInfo> = execute(
        remoteCall = { remote.getMyTimezone() },
        localCall = { local.getMyTimezone() },
    )

    override suspend fun updateMyTimezone(timezone: String): ApiResult<UserTimezoneInfo> = execute(
        remoteCall = { remote.updateMyTimezone(timezone) },
        localCall = { local.updateMyTimezone(timezone) },
    )

    override suspend fun getSavedPassengers(): ApiResult<List<SavedPassenger>> = execute(
        remoteCall = { remote.getSavedPassengers() },
        localCall = { local.getSavedPassengers() },
    )

    override suspend fun getSavedPassenger(passengerId: String): ApiResult<SavedPassenger> = executeRemoteOnly(
        remoteCall = { remote.getSavedPassenger(passengerId) },
        unavailableWhenDemo = { ApiResult.Error(ApiError.UnsupportedEndpoint("غير متاح في الوضع المحلي.")) },
    )

    override suspend fun createSavedPassenger(input: SavedPassengerUpsert): ApiResult<SavedPassenger> = execute(
        remoteCall = { remote.createSavedPassenger(input) },
        localCall = { local.createSavedPassenger(input) },
    )

    override suspend fun updateSavedPassenger(
        passengerId: String,
        input: SavedPassengerUpsert,
    ): ApiResult<SavedPassenger> = execute(
        remoteCall = { remote.updateSavedPassenger(passengerId, input) },
        localCall = { local.updateSavedPassenger(passengerId, input) },
    )

    override suspend fun deleteSavedPassenger(passengerId: String): ApiResult<Unit> = execute(
        remoteCall = { remote.deleteSavedPassenger(passengerId) },
        localCall = { local.deleteSavedPassenger(passengerId) },
    )

    override suspend fun uploadPassportDocument(
        bytes: ByteArray,
        fileName: String,
        mimeType: String,
        passengerId: String?,
        bookingId: String?,
    ): ApiResult<PassportDocument> = execute(
        remoteCall = { remote.uploadPassportDocument(bytes, fileName, mimeType, passengerId, bookingId) },
        localCall = { local.uploadPassportDocument(bytes.size.toLong(), mimeType) },
    )

    override suspend fun getMyDevices(): ApiResult<List<TrustedDeviceItem>> = execute(
        remoteCall = { remote.getMyDevices() },
        localCall = { local.getMyDevices() },
    )

    override suspend fun checkDeviceStatus(): ApiResult<TrustedDeviceStatus> = execute(
        remoteCall = { remote.checkDeviceStatus() },
        localCall = { local.checkDeviceStatus(remote.getLocalDeviceIdentifier()) },
    )

    override suspend fun trustCurrentDevice(): ApiResult<TrustedDeviceTrustResult> = execute(
        remoteCall = { remote.trustCurrentDevice() },
        localCall = { local.trustDevice(remote.getLocalDeviceIdentifier()) },
    )

    override suspend fun untrustDevice(deviceIdentifier: String): ApiResult<Unit> = execute(
        remoteCall = { remote.untrustDevice(deviceIdentifier) },
        localCall = { local.untrustDevice(deviceIdentifier) },
    )
}
