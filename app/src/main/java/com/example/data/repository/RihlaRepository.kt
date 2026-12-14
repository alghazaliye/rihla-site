package com.example.data.repository

import com.example.core.config.NetworkConfig
import com.example.core.network.ApiError
import com.example.core.network.ApiErrorMapper
import com.example.core.network.ApiResult
import com.example.core.network.RetrofitProvider
import com.example.core.network.RihlaCookieJar
import com.example.core.security.SessionStorage
import com.example.data.remote.RihlaApiService
import com.example.data.remote.dto.ApiEnvelope
import com.example.data.remote.dto.AuthResponseDto
import com.example.data.remote.dto.BankAccountDto
import com.example.data.remote.dto.CancelBookingRequestDto
import com.example.data.remote.dto.CompanyDto
import com.example.data.remote.dto.CreateBookingRequestDto
import com.example.data.remote.dto.EmptyEnvelopeDto
import com.example.data.remote.dto.LoginRequestDto
import com.example.data.remote.dto.OtpRequestDto
import com.example.data.remote.dto.OtpResendDto
import com.example.data.remote.dto.OtpVerifyDto
import com.example.data.remote.dto.PassengerRequestDto
import com.example.data.remote.dto.PaymentChannelDto
import com.example.data.remote.dto.RegisterRequestDto
import com.example.data.remote.dto.ResetPasswordRequestDto
import com.example.data.remote.dto.SubmitReviewRequestDto
import com.example.data.remote.dto.TokenExchangeRequestDto
import com.example.data.remote.dto.UpdateProfileRequestDto
import com.example.data.remote.dto.parseFlexibleBool
import com.example.domain.model.AppLanguage
import com.example.domain.model.AppNotification
import com.example.domain.model.BankAccountOption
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
import com.squareup.moshi.Moshi
import com.squareup.moshi.Types
import com.squareup.moshi.kotlin.reflect.KotlinJsonAdapterFactory
import kotlinx.coroutines.flow.Flow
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
    val themeModeFlow: Flow<ThemeMode>
    suspend fun setThemeMode(mode: ThemeMode)
    suspend fun checkHealth(): ApiResult<Boolean>
    suspend fun getCurrentUser(): ApiResult<UserProfile>
    suspend fun login(identifier: String, password: String): ApiResult<LoginOutcome>
    suspend fun register(
        fullName: String,
        phoneCountryCode: String,
        phone: String,
        countryId: String,
        cityId: String,
        email: String,
        password: String,
    ): ApiResult<LoginOutcome>

    suspend fun getOtpChannels(): ApiResult<List<OtpChannel>>
    suspend fun requestOtp(identifier: String, purpose: OtpPurpose, channel: String?): ApiResult<OtpChallenge>
    suspend fun resendOtp(challengeId: String, channel: String): ApiResult<OtpChallenge>
    suspend fun verifyOtp(
        challengeId: String,
        code: String,
        purpose: OtpPurpose = OtpPurpose.LOGIN,
    ): ApiResult<UserProfile?>
    suspend fun requestPasswordRecovery(identifier: String): ApiResult<OtpChallenge>
    suspend fun resetPassword(challengeId: String, newPassword: String): ApiResult<Unit>

    suspend fun updateProfile(
        fullName: String,
        email: String,
        phoneCountryCode: String,
        phone: String,
        newPassword: String?,
    ): ApiResult<UserProfile>

    suspend fun uploadProfileImage(bytes: ByteArray, fileName: String, mimeType: String): ApiResult<UserProfile>
    suspend fun logout()

    suspend fun getCountries(): ApiResult<List<CountryOption>>
    suspend fun getCities(countryId: String? = null): ApiResult<List<CityOption>>
    suspend fun getUpcomingTrips(limit: Int = 20): ApiResult<List<TripSummary>>
    suspend fun searchTrips(
        originCityId: String,
        destinationCityId: String,
        date: String,
        passengers: Int,
    ): ApiResult<List<TripSummary>>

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
    suspend fun submitPaymentProof(
        bookingId: String,
        paymentChannelCode: String?,
        bankAccountId: String?,
        transferReference: String?,
        receiptBytes: ByteArray?,
        receiptFileName: String?,
        receiptMimeType: String?,
    ): ApiResult<BookingRecord>
    suspend fun getTickets(): ApiResult<List<TicketRecord>>
    suspend fun getTicketDetail(ticketId: String): ApiResult<TicketRecord>
    suspend fun getNotifications(): ApiResult<List<AppNotification>>
    suspend fun markNotificationRead(notificationId: String): ApiResult<Unit>
    suspend fun getCompanyRatings(): ApiResult<List<CompanyRatingSummary>>
    suspend fun submitBookingReview(
        bookingId: String,
        rating: Int,
        companyRating: Int? = null,
        agentRating: Int? = null,
        recommendation: Boolean = true,
        comment: String? = null,
    ): ApiResult<TripReviewResult>
}

class RihlaRepositoryImpl(
    private val api: RihlaApiService,
    private val sessionStorage: SessionStorage,
    private val cookieJar: RihlaCookieJar,
    private val isConfiguredProvider: () -> Boolean = { NetworkConfig.isConfigured },
) : RihlaRepository {

    @Volatile
    private var cachedCompanies: List<CompanyDto>? = null

    override val languageFlow: Flow<AppLanguage> = sessionStorage.languageFlow

    override suspend fun setLanguage(language: AppLanguage) {
        sessionStorage.setLanguage(language)
    }

    override val themeModeFlow: Flow<ThemeMode> = sessionStorage.themeModeFlow

    override suspend fun setThemeMode(mode: ThemeMode) {
        sessionStorage.setThemeMode(mode)
    }

    override suspend fun checkHealth(): ApiResult<Boolean> = safeApiCall {
        val response = api.getHealth()
        val data = unwrapResponse(response)
        sessionStorage.saveCsrfToken(data.csrfToken)
        true
    }

    override suspend fun getCurrentUser(): ApiResult<UserProfile> = safeApiCall {
        val payload = unwrapResponse(api.getMe())
        sessionStorage.saveCsrfToken(payload.csrfToken ?: payload.user?.csrfToken)
        (payload.user ?: throw ApiHttpException(ApiError.SessionExpired())).toDomain()
    }

    override suspend fun login(identifier: String, password: String): ApiResult<LoginOutcome> = safeApiCall {
        val response = api.login(LoginRequestDto(identifier.trim(), password))
        val auth = unwrapResponse(response)
        persistAuthTokens(auth.token ?: auth.accessToken, auth.csrfToken)
        val challengeDto = auth.extractChallenge()
        if ((response.code() == 202 || auth.isOtpRequired()) && challengeDto != null) {
            LoginOutcome.OtpRequired(challengeDto.toDomain(OtpPurpose.LOGIN))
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
            ),
        )
        val auth = unwrapResponse(response)
        persistAuthTokens(auth.token ?: auth.accessToken, auth.csrfToken)
        val challengeDto = auth.extractChallenge()
        if ((response.code() == 202 || auth.isOtpRequired()) && challengeDto != null) {
            LoginOutcome.OtpRequired(challengeDto.toDomain(OtpPurpose.REGISTRATION))
        } else {
            ensureBearerTokenAfterAuth(auth)
            LoginOutcome.Authenticated(auth.user?.toDomain())
        }
    }

    override suspend fun getOtpChannels(): ApiResult<List<OtpChannel>> = safeApiCall {
        unwrapResponse(api.getOtpChannels()).channels.orEmpty().map { it.toDomain() }
    }

    override suspend fun requestOtp(
        identifier: String,
        purpose: OtpPurpose,
        channel: String?,
    ): ApiResult<OtpChallenge> = safeApiCall {
        val req = OtpRequestDto(identifier = identifier.trim(), channel = channel)
        val dto = when (purpose) {
            OtpPurpose.LOGIN -> unwrapResponse(api.requestLoginOtp(req))
            OtpPurpose.REGISTRATION -> unwrapResponse(api.requestRegistrationOtp(req))
            OtpPurpose.PASSWORD_RECOVERY -> unwrapResponse(api.requestPasswordResetOtp(req))
        }
        dto.toDomain(purpose)
    }

    override suspend fun resendOtp(challengeId: String, channel: String): ApiResult<OtpChallenge> = safeApiCall {
        unwrapResponse(api.resendOtp(OtpResendDto(challengeId = challengeId, channel = channel)))
            .toDomain(OtpPurpose.LOGIN)
    }

    override suspend fun verifyOtp(
        challengeId: String,
        code: String,
        purpose: OtpPurpose,
    ): ApiResult<UserProfile?> = safeApiCall {
        val auth = unwrapResponse(api.verifyOtp(OtpVerifyDto(challengeId = challengeId, code = code.trim())))
        persistAuthTokens(auth.token ?: auth.accessToken, auth.csrfToken)
        if (purpose != OtpPurpose.PASSWORD_RECOVERY) {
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

    override suspend fun logout() {
        if (isConfiguredProvider()) {
            runCatching { api.logout() }
        }
        cookieJar.clear()
        sessionStorage.clearSession()
    }

    override suspend fun getCountries(): ApiResult<List<CountryOption>> = safeApiCall {
        unwrapResponse(api.getCountries()).items.orEmpty().map { it.toDomain() }
    }

    override suspend fun getCities(countryId: String?): ApiResult<List<CityOption>> = safeApiCall {
        if (!countryId.isNullOrBlank()) {
            unwrapResponse(api.getCities(countryId)).items.orEmpty().map { it.toDomain() }
        } else {
            val countries = unwrapResponse(api.getCountries()).items.orEmpty()
            val allCities = mutableListOf<CityOption>()
            for (country in countries) {
                val cid = country.id?.takeIf { it.isNotBlank() } ?: continue
                val res = runCatching { unwrapResponse(api.getCities(cid)).items.orEmpty() }.getOrNull()
                if (res != null) {
                    allCities.addAll(res.map { it.toDomain() })
                }
            }
            allCities.distinctBy { it.id }
        }
    }

    override suspend fun getUpcomingTrips(limit: Int): ApiResult<List<TripSummary>> = safeApiCall {
        val trips = unwrapResponse(api.getUpcomingTrips(limit)).items.orEmpty().map { it.toDomain() }
        enrichTripsWithCompanyMedia(trips)
    }

    override suspend fun searchTrips(
        originCityId: String,
        destinationCityId: String,
        date: String,
        passengers: Int,
    ): ApiResult<List<TripSummary>> = safeApiCall {
        val trips = unwrapResponse(
            api.searchTrips(
                originCityId = originCityId,
                destinationCityId = destinationCityId,
                date = date,
                passengers = passengers,
            ),
        ).items.orEmpty().map { it.toDomain() }
        enrichTripsWithCompanyMedia(trips)
    }

    override suspend fun getTripDetail(tripId: String): ApiResult<TripDetail> = safeApiCall {
        val detail = unwrapResponse(api.getTripDetail(tripId)).toDomain()
        val enrichedSummary = enrichTripsWithCompanyMedia(listOf(detail.summary)).firstOrNull() ?: detail.summary
        detail.copy(summary = enrichedSummary)
    }

    override suspend fun getSeatMap(tripId: String, segmentId: String?): ApiResult<SeatMap> = safeApiCall {
        unwrapResponse(api.getTripSeats(tripId = tripId, segmentId = segmentId)).toDomain()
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
                    fullNameAr = p.fullNameAr.trim(),
                    gender = p.gender?.apiValue.orEmpty(),
                    phoneCountryCode = p.phoneCountryCode.trim(),
                    phone = p.phone.trim(),
                    passportNumber = p.passportNumber.trim(),
                    birthDate = p.birthDate.trim(),
                    birthPlace = p.birthPlace.trim(),
                    passportIssueDate = p.passportIssueDate.trim(),
                    passportIssuePlace = p.passportIssuePlace.trim(),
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

    override suspend fun getTickets(): ApiResult<List<TicketRecord>> = safeApiCall {
        unwrapResponse(api.getTickets()).items.orEmpty().map { it.toDomain() }
    }

    override suspend fun getTicketDetail(ticketId: String): ApiResult<TicketRecord> = safeApiCall {
        val envelope = unwrapResponse(api.getTicketDetail(ticketId))
        (envelope.ticket ?: throw ApiHttpException(ApiError.NotFound("التذكرة غير موجودة."))).toDomain()
    }

    override suspend fun getNotifications(): ApiResult<List<AppNotification>> = safeApiCall {
        val payload = unwrapResponse(api.getNotifications())
        (payload.items ?: payload.notifications).orEmpty().map { it.toDomain() }
    }

    override suspend fun markNotificationRead(notificationId: String): ApiResult<Unit> = safeApiCall {
        unwrapUnitResponse(api.markNotificationRead(notificationId))
    }

    override suspend fun getCompanyRatings(): ApiResult<List<CompanyRatingSummary>> = safeApiCall {
        val companies = unwrapResponse(api.getCompanies()).items.orEmpty()
        if (companies.isNotEmpty()) {
            cachedCompanies = companies
        }
        companies.map { it.toRatingSummary() }
    }

    override suspend fun submitBookingReview(
        bookingId: String,
        rating: Int,
        companyRating: Int?,
        agentRating: Int?,
        recommendation: Boolean,
        comment: String?,
    ): ApiResult<TripReviewResult> = safeApiCall {
        val response = api.submitBookingReview(
            bookingId = bookingId,
            body = SubmitReviewRequestDto(
                rating = rating.coerceIn(1, 5),
                companyRating = companyRating?.coerceIn(1, 5),
                agentRating = agentRating?.coerceIn(1, 5),
                comment = comment?.trim()?.takeIf { it.isNotEmpty() },
                recommendation = recommendation,
            ),
        )
        val envelope = unwrapResponse(response)
        val message = envelope.message?.takeIf { it.isNotBlank() }
            ?: response.body()?.message?.takeIf { it.isNotBlank() }
            ?: "تم إرسال تقييمك بنجاح."
        val review = envelope.review
        if (review != null) {
            review.toDomain(message)
        } else {
            TripReviewResult(
                id = bookingId,
                tripId = null,
                rating = rating.coerceIn(1, 5),
                companyRating = companyRating?.coerceIn(1, 5),
                agentRating = agentRating?.coerceIn(1, 5),
                recommendation = recommendation,
                message = message,
            )
        }
    }

    private suspend fun enrichTripsWithCompanyMedia(trips: List<TripSummary>): List<TripSummary> {
        if (trips.isEmpty()) return trips
        if (trips.none { it.galleryImages.isEmpty() || it.carrierLogoUrl.isNullOrBlank() || it.companyRating == null }) {
            return trips
        }
        val companies = cachedCompanies ?: runCatching {
            unwrapResponse(api.getCompanies()).items.orEmpty()
        }.getOrNull()?.also { fetched ->
            if (fetched.isNotEmpty()) cachedCompanies = fetched
        }.orEmpty()
        if (companies.isEmpty()) return trips

        return trips.map { trip ->
            if (trip.galleryImages.isNotEmpty() && !trip.carrierLogoUrl.isNullOrBlank() && trip.companyRating != null) {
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
                companyRating = trip.companyRating ?: matched.resolvedRating(),
                companyRatingCount = if (trip.companyRatingCount > 0) trip.companyRatingCount else matched.resolvedRatingCount(),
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
            ApiResult.Error(ex.error)
        } catch (t: Throwable) {
            ApiResult.Error(ApiErrorMapper.fromException(t))
        }
    }

    private fun <T> unwrapResponse(response: Response<ApiEnvelope<T>>): T {
        if (!response.isSuccessful) {
            val rawError = response.errorBody()?.string()
            throw ApiHttpException(ApiErrorMapper.fromHttp(response.code(), rawError))
        }
        val body = response.body()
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
        if (body != null && parseFlexibleBool(body.success) == false) {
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

        val rawChannels = (data["channels"] as? List<*>)
            ?: (data["methods"] as? List<*>)
            ?: (data["payment_methods"] as? List<*>)
            ?: (data["options"] as? List<*>)
            ?: (data["payment_options"] as? List<*>)

        if (!rawChannels.isNullOrEmpty()) {
            return rawChannels.mapNotNull { item ->
                val parsed = parseChannelItem(item) ?: return@mapNotNull null
                if (parsed.bankAccounts.isEmpty() && topLevelBanks.isNotEmpty() &&
                    (parsed.requiresReceiptUpload || parsed.code.contains("bank", ignoreCase = true))
                ) {
                    parsed.copy(bankAccounts = topLevelBanks)
                } else {
                    parsed
                }
            }
        }

        val settings = data["settings"] as? Map<*, *>
        val gateway = data["gateway"] as? Map<*, *>
        val providers = (gateway?.get("providers") as? List<*>)?.filterIsInstance<Map<*, *>>().orEmpty()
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
                ),
            )
        }

        if (providers.isNotEmpty()) {
            val firstProvider = providers.first()
            val label = (firstProvider["display_name_ar"] as? String)
                ?.takeIf { it.isNotBlank() }
                ?: "الدفع الإلكتروني"
            result.add(
                PaymentChannelOption(
                    id = "gateway",
                    code = "gateway",
                    name = label,
                    requiresTransferReference = false,
                    requiresReceiptUpload = false,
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
                ),
            )
        }
        return result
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
