package com.example.data.repository

import com.example.core.config.NetworkConfig
import com.example.core.network.ApiError
import com.example.core.network.ApiResult
import com.example.data.local.LocalRihlaDataSource
import com.example.domain.model.AppLanguage
import com.example.domain.model.AppNotification
import com.example.domain.model.BookingRecord
import com.example.domain.model.CityOption
import com.example.domain.model.CompanyRatingSummary
import com.example.domain.model.CountryOption
import com.example.domain.model.OtpChallenge
import com.example.domain.model.OtpChannel
import com.example.domain.model.OtpPurpose
import com.example.domain.model.PassengerForm
import com.example.domain.model.PaymentChannelOption
import com.example.domain.model.SeatMap
import com.example.domain.model.ThemeMode
import com.example.domain.model.TicketRecord
import com.example.domain.model.TripDetail
import com.example.domain.model.TripReviewResult
import com.example.domain.model.TripSummary
import com.example.domain.model.UserProfile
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
 * catalog/session store ([LocalRihlaDataSource]).
 *
 * When the configured backend URL is unreachable (for example, a private LAN/Tailscale IP or an
 * offline emulator), a fast initial health probe switches the repository into local preview mode
 * so every user flow stays fast and functional without blocking on 20-second socket timeouts.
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
    override suspend fun setLanguage(language: AppLanguage) = remote.setLanguage(language)

    override val themeModeFlow: Flow<ThemeMode> = remote.themeModeFlow
    override suspend fun setThemeMode(mode: ThemeMode) = remote.setThemeMode(mode)

    override suspend fun checkHealth(): ApiResult<Boolean> {
        resolveBackendReachability()
        return ApiResult.Success(true)
    }

    private suspend fun resolveBackendReachability() {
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
        resolveBackendReachability()
        if (_isLocalDemoMode.value) {
            return localCall()
        }
        return when (val result = remoteCall()) {
            is ApiResult.Success -> result
            is ApiResult.Error -> {
                if (result.error.isConnectivityFailure()) {
                    _isLocalDemoMode.value = true
                    localCall()
                } else {
                    result
                }
            }
        }
    }

    private fun ApiError.isConnectivityFailure(): Boolean =
        this is ApiError.NetworkUnavailable ||
            this is ApiError.Timeout ||
            this is ApiError.UnconfiguredBackend

    override suspend fun getCurrentUser(): ApiResult<UserProfile> =
        execute(remoteCall = { remote.getCurrentUser() }, localCall = { local.getCurrentUser() })

    override suspend fun login(identifier: String, password: String): ApiResult<LoginOutcome> =
        execute(
            remoteCall = { remote.login(identifier, password) },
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

    override suspend fun getOtpChannels(): ApiResult<List<OtpChannel>> =
        execute(remoteCall = { remote.getOtpChannels() }, localCall = { local.getOtpChannels() })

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

    override suspend fun getUpcomingTrips(limit: Int): ApiResult<List<TripSummary>> =
        execute(remoteCall = { remote.getUpcomingTrips(limit) }, localCall = { local.getUpcomingTrips(limit) })

    override suspend fun searchTrips(
        originCityId: String,
        destinationCityId: String,
        date: String,
        passengers: Int,
    ): ApiResult<List<TripSummary>> = execute(
        remoteCall = { remote.searchTrips(originCityId, destinationCityId, date, passengers) },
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
    ): ApiResult<BookingRecord> = execute(
        remoteCall = {
            remote.createBooking(tripId, segmentId, seatIds, passengers, paymentChannelCode, bankAccountId, transferReference)
        },
        localCall = {
            local.createBooking(tripId, segmentId, seatIds, passengers, paymentChannelCode, bankAccountId, transferReference)
        },
    )

    override suspend fun getBookings(): ApiResult<List<BookingRecord>> =
        execute(remoteCall = { remote.getBookings() }, localCall = { local.getBookings() })

    override suspend fun getBookingDetail(bookingId: String): ApiResult<BookingRecord> =
        execute(remoteCall = { remote.getBookingDetail(bookingId) }, localCall = { local.getBookingDetail(bookingId) })

    override suspend fun cancelBooking(bookingId: String, reason: String?): ApiResult<BookingRecord> =
        execute(
            remoteCall = { remote.cancelBooking(bookingId, reason) },
            localCall = { local.cancelBooking(bookingId, reason) },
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

    override suspend fun getTickets(): ApiResult<List<TicketRecord>> =
        execute(remoteCall = { remote.getTickets() }, localCall = { local.getTickets() })

    override suspend fun getTicketDetail(ticketId: String): ApiResult<TicketRecord> =
        execute(remoteCall = { remote.getTicketDetail(ticketId) }, localCall = { local.getTicketDetail(ticketId) })

    override suspend fun getNotifications(): ApiResult<List<AppNotification>> =
        execute(remoteCall = { remote.getNotifications() }, localCall = { local.getNotifications() })

    override suspend fun markNotificationRead(notificationId: String): ApiResult<Unit> =
        execute(
            remoteCall = { remote.markNotificationRead(notificationId) },
            localCall = { local.markNotificationRead(notificationId) },
        )

    override suspend fun getCompanyRatings(): ApiResult<List<CompanyRatingSummary>> =
        execute(
            remoteCall = { remote.getCompanyRatings() },
            localCall = { local.getCompanyRatings() },
        )

    override suspend fun submitBookingReview(
        bookingId: String,
        rating: Int,
        companyRating: Int?,
        agentRating: Int?,
        recommendation: Boolean,
        comment: String?,
    ): ApiResult<TripReviewResult> = execute(
        remoteCall = {
            remote.submitBookingReview(bookingId, rating, companyRating, agentRating, recommendation, comment)
        },
        localCall = {
            local.submitBookingReview(bookingId, rating, companyRating, agentRating, recommendation, comment)
        },
    )
}
