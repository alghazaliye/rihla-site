package com.example.data.remote

import com.example.data.remote.dto.ApiEnvelope
import com.example.data.remote.dto.AuthMePayloadDto
import com.example.data.remote.dto.AuthResponseDto
import com.example.data.remote.dto.BookingDto
import com.example.data.remote.dto.BookingEnvelopeDto
import com.example.data.remote.dto.CancelBookingRequestDto
import com.example.data.remote.dto.CityDto
import com.example.data.remote.dto.CompanyDto
import com.example.data.remote.dto.CountryDto
import com.example.data.remote.dto.CreateBookingRequestDto
import com.example.data.remote.dto.EmptyEnvelopeDto
import com.example.data.remote.dto.HealthDto
import com.example.data.remote.dto.HostedPaymentEnvelopeDto
import com.example.data.remote.dto.ItemsPayloadDto
import com.example.data.remote.dto.LoginRequestDto
import com.example.data.remote.dto.NotificationDto
import com.example.data.remote.dto.OtpChallengeDto
import com.example.data.remote.dto.OtpChannelsPayloadDto
import com.example.data.remote.dto.OtpRequestDto
import com.example.data.remote.dto.OtpResendDto
import com.example.data.remote.dto.OtpVerifyDto
import com.example.data.remote.dto.ReceiptMediaEnvelopeDto
import com.example.data.remote.dto.RegisterRequestDto
import com.example.data.remote.dto.ResetPasswordRequestDto
import com.example.data.remote.dto.ReviewEnvelopeDto
import com.example.data.remote.dto.SeatMapDto
import com.example.data.remote.dto.SubmitReviewRequestDto
import com.example.data.remote.dto.TicketDto
import com.example.data.remote.dto.TicketEnvelopeDto
import com.example.data.remote.dto.TokenExchangeRequestDto
import com.example.data.remote.dto.TripDetailDto
import com.example.data.remote.dto.TripSummaryDto
import com.example.data.remote.dto.UpdateProfileRequestDto
import okhttp3.MultipartBody
import okhttp3.RequestBody
import okhttp3.ResponseBody
import retrofit2.Response
import retrofit2.http.Body
import retrofit2.http.GET
import retrofit2.http.Multipart
import retrofit2.http.POST
import retrofit2.http.PUT
import retrofit2.http.Part
import retrofit2.http.Path
import retrofit2.http.Query

/**
 * Retrofit contract strictly aligned with the actual PHP `api/v1/index.php?route=...` router and services.
 */
interface RihlaApiService {
    @GET("health")
    suspend fun getHealth(): Response<ApiEnvelope<HealthDto>>

    // Authentication & Bearer Token Exchange
    @POST("auth/login")
    suspend fun login(@Body body: LoginRequestDto): Response<ApiEnvelope<AuthResponseDto>>

    @POST("auth/register")
    suspend fun register(@Body body: RegisterRequestDto): Response<ApiEnvelope<AuthResponseDto>>

    @POST("auth/token")
    suspend fun exchangeToken(@Body body: TokenExchangeRequestDto): Response<ApiEnvelope<AuthResponseDto>>

    @POST("auth/logout")
    suspend fun logout(): Response<EmptyEnvelopeDto>

    @GET("auth/me")
    suspend fun getMe(): Response<ApiEnvelope<AuthMePayloadDto>>

    @PUT("auth/me")
    suspend fun updateMe(@Body body: UpdateProfileRequestDto): Response<ApiEnvelope<AuthMePayloadDto>>

    @Multipart
    @POST("auth/me/profile-image")
    suspend fun uploadProfileImage(@Part file: MultipartBody.Part): Response<ApiEnvelope<AuthMePayloadDto>>

    // OTP & Password Reset Flows
    @GET("auth/otp/channels")
    suspend fun getOtpChannels(): Response<ApiEnvelope<OtpChannelsPayloadDto>>

    @POST("auth/otp/login/request")
    suspend fun requestLoginOtp(@Body body: OtpRequestDto): Response<ApiEnvelope<OtpChallengeDto>>

    @POST("auth/otp/registration/request")
    suspend fun requestRegistrationOtp(@Body body: OtpRequestDto): Response<ApiEnvelope<OtpChallengeDto>>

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

    // Reference Data
    @GET("countries")
    suspend fun getCountries(): Response<ApiEnvelope<ItemsPayloadDto<CountryDto>>>

    @GET("cities")
    suspend fun getCities(@Query("country_id") countryId: String): Response<ApiEnvelope<ItemsPayloadDto<CityDto>>>

    @GET("companies")
    suspend fun getCompanies(): Response<ApiEnvelope<ItemsPayloadDto<CompanyDto>>>

    // Trips & Seats
    @GET("trips/upcoming")
    suspend fun getUpcomingTrips(@Query("limit") limit: Int = 20): Response<ApiEnvelope<ItemsPayloadDto<TripSummaryDto>>>

    @GET("trips/search")
    suspend fun searchTrips(
        @Query("origin_city_id") originCityId: String,
        @Query("destination_city_id") destinationCityId: String,
        @Query("date") date: String,
        @Query("passengers") passengers: Int? = null,
    ): Response<ApiEnvelope<ItemsPayloadDto<TripSummaryDto>>>

    @GET("trips/{id}")
    suspend fun getTripDetail(@Path("id") tripId: String): Response<ApiEnvelope<TripDetailDto>>

    @GET("trips/{id}/seats")
    suspend fun getTripSeats(
        @Path("id") tripId: String,
        @Query("segment_id") segmentId: String? = null,
    ): Response<ApiEnvelope<SeatMapDto>>

    // Payment Options, Bookings & Receipts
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

    @Multipart
    @POST("bookings/{id}/receipt")
    suspend fun uploadBookingReceipt(
        @Path("id") bookingId: String,
        @Part file: MultipartBody.Part,
        @Part("payment_channel") paymentChannel: RequestBody? = null,
        @Part("bank_id") bankId: RequestBody? = null,
        @Part("reference_number") referenceNumber: RequestBody? = null,
    ): Response<ApiEnvelope<ReceiptMediaEnvelopeDto>>

    @POST("bookings/{id}/review")
    suspend fun submitBookingReview(
        @Path("id") bookingId: String,
        @Body body: SubmitReviewRequestDto,
    ): Response<ApiEnvelope<ReviewEnvelopeDto>>

    @POST("bookings/{id}/payments/hosted")
    suspend fun createHostedPayment(@Path("id") bookingId: String): Response<ApiEnvelope<HostedPaymentEnvelopeDto>>

    @GET("payments/attempts/{id}")
    suspend fun getPaymentAttempt(@Path("id") attemptId: String): Response<ApiEnvelope<HostedPaymentEnvelopeDto>>

    // Tickets
    @GET("tickets")
    suspend fun getTickets(): Response<ApiEnvelope<ItemsPayloadDto<TicketDto>>>

    @GET("tickets/{id}")
    suspend fun getTicketDetail(@Path("id") ticketId: String): Response<ApiEnvelope<TicketEnvelopeDto>>

    // Notifications
    @GET("notifications")
    suspend fun getNotifications(): Response<ApiEnvelope<ItemsPayloadDto<NotificationDto>>>

    @PUT("notifications/{id}/read")
    suspend fun markNotificationRead(@Path("id") notificationId: String): Response<EmptyEnvelopeDto>
}
