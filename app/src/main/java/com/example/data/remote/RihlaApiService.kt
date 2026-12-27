package com.example.data.remote

import com.example.data.remote.dto.ApiEnvelope
import com.example.data.remote.dto.AuthMePayloadDto
import com.example.data.remote.dto.AuthResponseDto
import com.example.data.remote.dto.BookingDto
import com.example.data.remote.dto.BookingEnvelopeDto
import com.example.data.remote.dto.BookingRequestEnvelopeDto
import com.example.data.remote.dto.BookingRequestItemDto
import com.example.data.remote.dto.BookingReviewRequestDto
import com.example.data.remote.dto.CancelBookingRequestDto
import com.example.data.remote.dto.CityDto
import com.example.data.remote.dto.CmsPageEnvelopeDto
import com.example.data.remote.dto.CmsPageSummaryDto
import com.example.data.remote.dto.CompanyDto
import com.example.data.remote.dto.ContactChannelDto
import com.example.data.remote.dto.ContactMessageRequestDto
import com.example.data.remote.dto.CountryDto
import com.example.data.remote.dto.CreateBookingRequestDto
import com.example.data.remote.dto.CreateBookingRequestItemDto
import com.example.data.remote.dto.CurrencyDto
import com.example.data.remote.dto.CustomerProfileEnvelopeDto
import com.example.data.remote.dto.CustomerProfileUpdateDto
import com.example.data.remote.dto.DeviceStatusRequestDto
import com.example.data.remote.dto.DeviceTrustRequestDto
import com.example.data.remote.dto.EmptyEnvelopeDto
import com.example.data.remote.dto.ErrorReportRequestDto
import com.example.data.remote.dto.FeePolicyDto
import com.example.data.remote.dto.HealthDto
import com.example.data.remote.dto.HostedPaymentEnvelopeDto
import com.example.data.remote.dto.ItemsPayloadDto
import com.example.data.remote.dto.LanguageSetRequestDto
import com.example.data.remote.dto.LoginRequestDto
import com.example.data.remote.dto.NotificationDto
import com.example.data.remote.dto.OtpChallengeDto
import com.example.data.remote.dto.OtpChannelsPayloadDto
import com.example.data.remote.dto.OtpRequestDto
import com.example.data.remote.dto.OtpResendDto
import com.example.data.remote.dto.OtpVerifyDto
import com.example.data.remote.dto.ReceiptMediaEnvelopeDto
import com.example.data.remote.dto.RegisterRequestDto
import com.example.data.remote.dto.RegistrationOtpRequestDto
import com.example.data.remote.dto.ResetPasswordRequestDto
import com.example.data.remote.dto.RouteDto
import com.example.data.remote.dto.RouteEnvelopeDto
import com.example.data.remote.dto.SeatMapDto
import com.example.data.remote.dto.StationDto
import com.example.data.remote.dto.TicketDto
import com.example.data.remote.dto.TicketEnvelopeDto
import com.example.data.remote.dto.TimezoneUpdateRequestDto
import com.example.data.remote.dto.TokenExchangeRequestDto
import com.example.data.remote.dto.TripDetailDto
import com.example.data.remote.dto.TripSummaryDto
import com.example.data.remote.dto.UpdateProfileRequestDto
import com.example.data.remote.dto.UserActivityDto
import com.example.data.remote.dto.UserSessionDto
import com.example.data.remote.dto.VerificationRequestDto
import okhttp3.MultipartBody
import okhttp3.RequestBody
import okhttp3.ResponseBody
import retrofit2.Response
import retrofit2.http.Body
import retrofit2.http.DELETE
import retrofit2.http.GET
import retrofit2.http.Multipart
import retrofit2.http.POST
import retrofit2.http.PUT
import retrofit2.http.Part
import retrofit2.http.Path
import retrofit2.http.Query

/**
 * Retrofit contract aligned with RIHLA ANDROID CUSTOMER API DOCUMENTATION (`api/v1/index.php?route=...`).
 */
interface RihlaApiService {
    @GET("health")
    suspend fun getHealth(): Response<ApiEnvelope<HealthDto>>

    // Authentication, Session & Bearer Token Exchange
    @POST("auth/login")
    suspend fun login(@Body body: LoginRequestDto): Response<ApiEnvelope<AuthResponseDto>>

    @POST("auth/register")
    suspend fun register(@Body body: RegisterRequestDto): Response<ApiEnvelope<AuthResponseDto>>

    @POST("auth/token")
    suspend fun exchangeToken(@Body body: TokenExchangeRequestDto): Response<ApiEnvelope<AuthResponseDto>>

    @POST("auth/refresh")
    suspend fun refreshToken(): Response<ApiEnvelope<AuthResponseDto>>

    @POST("auth/logout")
    suspend fun logout(): Response<EmptyEnvelopeDto>

    @GET("auth/me")
    suspend fun getMe(): Response<ApiEnvelope<AuthMePayloadDto>>

    @PUT("auth/me")
    suspend fun updateMe(@Body body: UpdateProfileRequestDto): Response<ApiEnvelope<AuthMePayloadDto>>

    @POST("auth/me/verification/request")
    suspend fun requestVerification(@Body body: VerificationRequestDto): Response<ApiEnvelope<OtpChallengeDto>>

    @GET("auth/me/customer-profile")
    suspend fun getCustomerProfile(): Response<ApiEnvelope<CustomerProfileEnvelopeDto>>

    @PUT("auth/me/customer-profile")
    suspend fun updateCustomerProfile(@Body body: CustomerProfileUpdateDto): Response<ApiEnvelope<CustomerProfileEnvelopeDto>>

    @GET("auth/me/sessions")
    suspend fun getSessions(
        @Query("scope") scope: String? = null,
    ): Response<ApiEnvelope<ItemsPayloadDto<UserSessionDto>>>

    @POST("auth/me/sessions/{id}/revoke")
    suspend fun revokeSession(@Path("id") sessionId: String): Response<EmptyEnvelopeDto>

    @POST("auth/me/sessions/revoke-others")
    suspend fun revokeOtherSessions(): Response<EmptyEnvelopeDto>

    @GET("auth/me/activity")
    suspend fun getActivity(
        @Query("action") action: String? = null,
        @Query("from") from: String? = null,
        @Query("to") to: String? = null,
    ): Response<ApiEnvelope<ItemsPayloadDto<UserActivityDto>>>

    @Multipart
    @POST("auth/me/profile-image")
    suspend fun uploadProfileImage(@Part file: MultipartBody.Part): Response<ApiEnvelope<AuthMePayloadDto>>

    // OTP & Password Reset Flows
    @GET("auth/otp/channels")
    suspend fun getOtpChannels(
        @Query("email") email: String? = null,
        @Query("phone") phone: String? = null,
    ): Response<ApiEnvelope<OtpChannelsPayloadDto>>

    @POST("auth/otp/login/request")
    suspend fun requestLoginOtp(@Body body: OtpRequestDto): Response<ApiEnvelope<OtpChallengeDto>>

    @POST("auth/otp/registration/request")
    suspend fun requestRegistrationOtp(@Body body: RegistrationOtpRequestDto): Response<ApiEnvelope<OtpChallengeDto>>

    @POST("auth/otp/password-reset/request")
    suspend fun requestPasswordResetOtp(@Body body: OtpRequestDto): Response<ApiEnvelope<OtpChallengeDto>>

    @POST("auth/otp/resend")
    suspend fun resendOtp(@Body body: OtpResendDto): Response<ApiEnvelope<OtpChallengeDto>>

    @POST("auth/otp/verify")
    suspend fun verifyOtp(@Body body: OtpVerifyDto): Response<ApiEnvelope<AuthResponseDto>>

    @GET("auth/otp/status")
    suspend fun getOtpStatus(@Query("challenge_id") challengeId: String): Response<ApiEnvelope<OtpChallengeDto>>

    @POST("auth/password/reset")
    suspend fun resetPassword(@Body body: ResetPasswordRequestDto): Response<EmptyEnvelopeDto>

    // Reference Data & Language
    @GET("countries")
    suspend fun getCountries(): Response<ApiEnvelope<ItemsPayloadDto<CountryDto>>>

    @GET("cities")
    suspend fun getCities(@Query("country_id") countryId: String? = null): Response<ApiEnvelope<ItemsPayloadDto<CityDto>>>

    @GET("currencies")
    suspend fun getCurrencies(): Response<ApiEnvelope<ItemsPayloadDto<CurrencyDto>>>

    @GET("stations")
    suspend fun getStations(@Query("city_id") cityId: String? = null): Response<ApiEnvelope<ItemsPayloadDto<StationDto>>>

    @GET("companies")
    suspend fun getCompanies(): Response<ApiEnvelope<ItemsPayloadDto<CompanyDto>>>

    @GET("routes")
    suspend fun getRoutes(): Response<ApiEnvelope<ItemsPayloadDto<RouteDto>>>

    @GET("routes/{id}")
    suspend fun getRouteDetail(@Path("id") routeId: String): Response<ApiEnvelope<RouteEnvelopeDto>>

    @GET("language/context")
    suspend fun getLanguageContext(): Response<ResponseBody>

    @POST("language/set")
    suspend fun setServerLanguage(@Body body: LanguageSetRequestDto): Response<EmptyEnvelopeDto>

    // Trips & Seats
    @GET("trips/upcoming")
    suspend fun getUpcomingTrips(@Query("limit") limit: Int = 20): Response<ApiEnvelope<ItemsPayloadDto<TripSummaryDto>>>

    @GET("trips/search")
    suspend fun searchTrips(
        @Query("origin_city_id") originCityId: String,
        @Query("destination_city_id") destinationCityId: String,
        @Query("date") date: String,
        @Query("bus_type") busType: String? = null,
    ): Response<ApiEnvelope<ItemsPayloadDto<TripSummaryDto>>>

    @GET("trip-display-public")
    suspend fun getTripDisplayPublic(): Response<ResponseBody>

    @GET("trips/{id}")
    suspend fun getTripDetail(@Path("id") tripId: String): Response<ApiEnvelope<TripDetailDto>>

    @GET("trips/{id}/seats")
    suspend fun getTripSeats(
        @Path("id") tripId: String,
        @Query("segment_id") segmentId: String? = null,
    ): Response<ApiEnvelope<SeatMapDto>>

    // Payment Options, Hosted Payments, Bookings, Reviews & Requests
    @GET("payment-options")
    suspend fun getPaymentOptions(): Response<ResponseBody>

    @POST("bookings")
    suspend fun createBooking(@Body body: CreateBookingRequestDto): Response<ApiEnvelope<BookingEnvelopeDto>>

    @GET("bookings")
    suspend fun getBookings(): Response<ApiEnvelope<ItemsPayloadDto<BookingDto>>>

    @GET("bookings/{id}")
    suspend fun getBookingDetail(@Path("id") bookingId: String): Response<ApiEnvelope<BookingEnvelopeDto>>

    @POST("bookings/{id}/cancel")
    suspend fun cancelBooking(
        @Path("id") bookingId: String,
        @Body body: CancelBookingRequestDto = CancelBookingRequestDto(),
    ): Response<ApiEnvelope<BookingEnvelopeDto>>

    @POST("bookings/{id}/review")
    suspend fun submitBookingReview(
        @Path("id") bookingId: String,
        @Body body: BookingReviewRequestDto,
    ): Response<EmptyEnvelopeDto>

    @Multipart
    @POST("bookings/{id}/receipt")
    suspend fun uploadBookingReceipt(
        @Path("id") bookingId: String,
        @Part file: MultipartBody.Part,
        @Part("payment_channel") paymentChannel: RequestBody? = null,
        @Part("bank_id") bankId: RequestBody? = null,
        @Part("reference_number") referenceNumber: RequestBody? = null,
    ): Response<ApiEnvelope<ReceiptMediaEnvelopeDto>>

    @POST("bookings/{id}/payments/hosted")
    suspend fun createHostedPayment(@Path("id") bookingId: String): Response<ApiEnvelope<HostedPaymentEnvelopeDto>>

    @GET("payments/attempts/{id}")
    suspend fun getPaymentAttempt(@Path("id") attemptId: String): Response<ApiEnvelope<HostedPaymentEnvelopeDto>>

    @GET("payments/return")
    suspend fun getPaymentReturn(@Query("key") key: String): Response<ApiEnvelope<HostedPaymentEnvelopeDto>>

    @GET("fee-policy")
    suspend fun getFeePolicy(
        @Query("company_id") companyId: String? = null,
    ): Response<ApiEnvelope<FeePolicyDto>>

    @POST("booking-requests")
    suspend fun createBookingRequest(@Body body: CreateBookingRequestItemDto): Response<ApiEnvelope<BookingRequestEnvelopeDto>>

    @GET("booking-requests")
    suspend fun getBookingRequests(): Response<ApiEnvelope<ItemsPayloadDto<BookingRequestItemDto>>>

    @GET("booking-requests/{id}")
    suspend fun getBookingRequestDetail(@Path("id") requestId: String): Response<ApiEnvelope<BookingRequestEnvelopeDto>>

    // Tickets (Section 9)
    @GET("tickets")
    suspend fun getTickets(
        @Query("booking_id") bookingId: String? = null,
        @Query("ticket_status") ticketStatus: String? = null,
        @Query("booking_date_from") bookingDateFrom: String? = null,
        @Query("booking_date_to") bookingDateTo: String? = null,
        @Query("travel_date_from") travelDateFrom: String? = null,
        @Query("travel_date_to") travelDateTo: String? = null,
    ): Response<ApiEnvelope<ItemsPayloadDto<TicketDto>>>

    @GET("tickets/{id}")
    suspend fun getTicketDetail(@Path("id") ticketId: String): Response<ApiEnvelope<TicketEnvelopeDto>>

    @GET("tickets/verify/{qr_token}")
    suspend fun verifyTicketQr(@Path("qr_token") qrToken: String): Response<ApiEnvelope<TicketEnvelopeDto>>

    // Notifications
    @GET("notifications")
    suspend fun getNotifications(): Response<ApiEnvelope<ItemsPayloadDto<NotificationDto>>>

    @PUT("notifications/{id}/read")
    suspend fun markNotificationRead(@Path("id") notificationId: String): Response<EmptyEnvelopeDto>

    // CMS & Contact Support
    @GET("cms/pages")
    suspend fun getCmsPages(): Response<ApiEnvelope<ItemsPayloadDto<CmsPageSummaryDto>>>

    @GET("cms/pages/{slug}")
    suspend fun getCmsPage(@Path("slug") slug: String): Response<ApiEnvelope<CmsPageEnvelopeDto>>

    @GET("cms/menus")
    suspend fun getCmsMenus(): Response<ResponseBody>

    @GET("cms/contact-branches")
    suspend fun getCmsContactBranches(): Response<ResponseBody>

    @GET("cms/settings")
    suspend fun getCmsSettings(): Response<ResponseBody>

    @GET("contact-channels")
    suspend fun getContactChannels(): Response<ApiEnvelope<ItemsPayloadDto<ContactChannelDto>>>

    @POST("contact-messages")
    suspend fun sendContactMessage(@Body body: ContactMessageRequestDto): Response<EmptyEnvelopeDto>

    // Section 12: Public App Settings, Status, Version, Error Reports & Timezones
    @GET("app/status")
    suspend fun getAppStatus(): Response<ResponseBody>

    @GET("app/version")
    suspend fun getAppVersion(
        @Query("current") currentVersion: String,
        @Query("build") buildNumber: Int? = null,
    ): Response<ResponseBody>

    @POST("app/error-reports")
    suspend fun submitErrorReport(@Body body: ErrorReportRequestDto): Response<ResponseBody>

    @GET("settings/android-app/sync")
    suspend fun getAndroidAppSync(
        @Query("since_revision") sinceRevision: Long = 0L,
        @Query("current") currentVersion: String? = null,
        @Query("build") buildNumber: Int? = null,
    ): Response<ResponseBody>

    @GET("settings/android-app")
    suspend fun getAndroidAppSettings(): Response<ResponseBody>

    @GET("settings/android-app/sections")
    suspend fun getAndroidAppSections(): Response<ResponseBody>

    @GET("settings/android-app/home")
    suspend fun getAndroidAppHome(): Response<ResponseBody>

    @GET("site-settings")
    suspend fun getSiteSettings(): Response<ResponseBody>

    @GET("settings/registration")
    suspend fun getRegistrationSettings(): Response<ResponseBody>

    @GET("settings/passenger-fields")
    suspend fun getPassengerFields(
        @Query("nationality_code") nationalityCode: String? = null,
        @Query("visa_type_id") visaTypeId: String? = null,
        @Query("channel") channel: String = "app",
    ): Response<ResponseBody>

    @GET("settings/visa-types")
    suspend fun getVisaTypes(): Response<ResponseBody>

    @GET("settings/passport-rules")
    suspend fun getPassportRules(): Response<ResponseBody>

    @GET("settings/ticket-template")
    suspend fun getTicketTemplate(@Query("channel") channel: String = "app"): Response<ResponseBody>

    @GET("timezones")
    suspend fun getTimezones(): Response<ResponseBody>

    // Section 13: Customer Timezone
    @GET("me/timezone")
    suspend fun getMyTimezone(): Response<ResponseBody>

    @PUT("me/timezone")
    suspend fun updateMyTimezone(@Body body: TimezoneUpdateRequestDto): Response<ResponseBody>

    // Section 14: Saved Passengers
    @GET("me/passengers")
    suspend fun getSavedPassengers(): Response<ResponseBody>

    @POST("me/passengers")
    suspend fun createSavedPassenger(
        @Body body: @JvmSuppressWildcards Map<String, Any?>,
    ): Response<ResponseBody>

    @GET("me/passengers/{id}")
    suspend fun getSavedPassenger(@Path("id") passengerId: String): Response<ResponseBody>

    @PUT("me/passengers/{id}")
    suspend fun updateSavedPassenger(
        @Path("id") passengerId: String,
        @Body body: @JvmSuppressWildcards Map<String, Any?>,
    ): Response<ResponseBody>

    @DELETE("me/passengers/{id}")
    suspend fun deleteSavedPassenger(@Path("id") passengerId: String): Response<EmptyEnvelopeDto>

    // Section 15: Passport Document Upload
    @Multipart
    @POST("documents/passport")
    suspend fun uploadPassportDocument(
        @Part file: MultipartBody.Part,
        @Part("passenger_id") passengerId: RequestBody? = null,
        @Part("booking_id") bookingId: RequestBody? = null,
    ): Response<ResponseBody>

    // Section 16: Trusted Devices
    @GET("me/devices")
    suspend fun getMyDevices(): Response<ResponseBody>

    @POST("me/devices/status")
    suspend fun getDeviceStatus(@Body body: DeviceStatusRequestDto): Response<ResponseBody>

    @POST("me/devices/trust")
    suspend fun trustDevice(@Body body: DeviceTrustRequestDto): Response<ResponseBody>

    @POST("me/devices/untrust")
    suspend fun untrustDevice(@Body body: DeviceStatusRequestDto): Response<EmptyEnvelopeDto>
}
