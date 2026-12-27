package com.example.data.remote.dto

import com.example.core.config.NetworkConfig
import com.example.core.validation.SeatLayoutCalculator
import com.example.domain.model.AppNotification
import com.example.domain.model.BankAccountOption
import com.example.domain.model.BookingFormatters
import com.example.domain.model.BookingRecord
import com.example.domain.model.BookingStatus
import com.example.domain.model.BusSeat
import com.example.domain.model.CityOption
import com.example.domain.model.CountryOption
import com.example.domain.model.HostedPaymentAttempt
import com.example.domain.model.OtpChallenge
import com.example.domain.model.OtpChannel
import com.example.domain.model.OtpPurpose
import com.example.domain.model.PaymentChannelOption
import com.example.domain.model.SeatLayoutType
import com.example.domain.model.SeatMap
import com.example.domain.model.SeatNumberingMode
import com.example.domain.model.SeatOccupantGender
import com.example.domain.model.SeatStatus
import com.example.domain.model.SeatType
import com.example.domain.model.TicketRecord
import com.example.domain.model.TripDetail
import com.example.domain.model.TripSegment
import com.example.domain.model.TripStop
import com.example.domain.model.TripSummary
import com.example.domain.model.UserProfile
import com.squareup.moshi.Json
import com.squareup.moshi.JsonClass
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale

@JsonClass(generateAdapter = true)
data class HealthDto(
    val service: String? = null,
    val version: String? = null,
    val status: String? = null,
    @Json(name = "csrf_token") val csrfToken: String? = null,
)

@JsonClass(generateAdapter = true)
data class ItemsPayloadDto<T>(
    val items: List<T>? = null,
    val countries: List<T>? = null,
    val cities: List<T>? = null,
    val trips: List<T>? = null,
    val notifications: List<T>? = null,
    val channels: List<T>? = null,
    val sessions: List<T>? = null,
    val tickets: List<T>? = null,
    val pages: List<T>? = null,
    @Json(name = "unread_count") val unreadCount: Int? = null,
)

@JsonClass(generateAdapter = true)
data class LoginRequestDto(
    @Json(name = "identifier") val identifier: String,
    val password: String,
    @Json(name = "otp_mode") val otpMode: String? = null,
)

@JsonClass(generateAdapter = true)
data class TokenExchangeRequestDto(
    val name: String = "تطبيق رحلة Android",
)

@JsonClass(generateAdapter = true)
data class ResetPasswordRequestDto(
    @Json(name = "challenge_id") val challengeId: String,
    @Json(name = "password") val password: String,
)

@JsonClass(generateAdapter = true)
data class CancelBookingRequestDto(
    val reason: String? = null,
)

@JsonClass(generateAdapter = true)
data class MediaDto(
    val id: String? = null,
    val path: String? = null,
    val url: String? = null,
)

@JsonClass(generateAdapter = true)
data class ReceiptMediaEnvelopeDto(
    val media: MediaDto? = null,
    val booking: BookingDto? = null,
)

@JsonClass(generateAdapter = true)
data class HostedPaymentDto(
    val id: String? = null,
    @Json(name = "attempt_id") val attemptId: String? = null,
    @Json(name = "booking_id") val bookingId: String? = null,
    @Json(name = "booking_number") val bookingNumber: String? = null,
    @Json(name = "provider_code") val providerCode: String? = null,
    @Json(name = "provider_status") val providerStatus: String? = null,
    @Json(name = "checkout_url") val checkoutUrl: String? = null,
    @Json(name = "redirect_url") val redirectUrl: String? = null,
    val url: String? = null,
    val state: String? = null,
    val status: String? = null,
    val amount: Double? = null,
    @Json(name = "currency_code") val currencyCode: String? = null,
    @Json(name = "expires_at") val expiresAt: String? = null,
    @Json(name = "created_at") val createdAt: String? = null,
) {
    fun toDomain(): HostedPaymentAttempt = HostedPaymentAttempt(
        id = id ?: attemptId.orEmpty(),
        bookingId = bookingId.orEmpty(),
        bookingNumber = bookingNumber.orEmpty(),
        providerCode = providerCode.orEmpty(),
        providerStatus = providerStatus.orEmpty(),
        state = state ?: status ?: "created",
        // Always prioritize documented checkout_url over redirect_url
        checkoutUrl = checkoutUrl?.takeIf { it.isNotBlank() }
            ?: url?.takeIf { it.isNotBlank() }
            ?: redirectUrl?.takeIf { it.isNotBlank() },
        amount = amount,
        currencyCode = currencyCode,
        expiresAt = expiresAt,
        createdAt = createdAt,
    )
}

@JsonClass(generateAdapter = true)
data class HostedPaymentEnvelopeDto(
    val attempt: HostedPaymentDto? = null,
    val payment: HostedPaymentDto? = null,
    val booking: BookingDto? = null,
)

@JsonClass(generateAdapter = true)
data class RegisterRequestDto(
    @Json(name = "full_name") val fullName: String,
    @Json(name = "phone_country_code") val phoneCountryCode: String,
    val phone: String,
    @Json(name = "country_id") val countryId: String? = null,
    @Json(name = "city_id") val cityId: String? = null,
    val email: String,
    val password: String,
    val username: String? = null,
)

@JsonClass(generateAdapter = true)
data class UpdateProfileRequestDto(
    @Json(name = "full_name") val fullName: String,
    val email: String,
    @Json(name = "phone_country_code") val phoneCountryCode: String,
    val phone: String,
    val password: String? = null,
)

@JsonClass(generateAdapter = true)
data class AuthResponseDto(
    val token: String? = null,
    @Json(name = "access_token") val accessToken: String? = null,
    @Json(name = "csrf_token") val csrfToken: String? = null,
    @Json(name = "expires_at") val expiresAt: String? = null,
    val user: UserDto? = null,
    @Json(name = "otp_required") val otpRequired: Boolean? = null,
    @Json(name = "requires_otp") val requiresOtp: Boolean? = null,
    @Json(name = "challenge") val challenge: OtpChallengeDto? = null,
    @Json(name = "otp_challenge") val otpChallenge: OtpChallengeDto? = null,
    @Json(name = "challenge_id") val challengeId: String? = null,
    val channel: String? = null,
    val destination: String? = null,
    @Json(name = "masked_destination") val maskedDestination: String? = null,
    @Json(name = "resend_after_seconds") val resendAfterSeconds: Int? = null,
    @Json(name = "code_min_length") val codeMinLength: Int? = null,
    @Json(name = "code_max_length") val codeMaxLength: Int? = null,
    @Json(name = "available_channels") val availableChannels: List<OtpChannelDto>? = null,
    val message: String? = null,
) {
    fun extractChallenge(): OtpChallengeDto? {
        val nested = challenge ?: otpChallenge
        if (nested != null) {
            return if (nested.availableChannels == null && !availableChannels.isNullOrEmpty()) {
                nested.copy(availableChannels = availableChannels)
            } else {
                nested
            }
        }
        if (!challengeId.isNullOrBlank()) {
            return OtpChallengeDto(
                challengeId = challengeId,
                destination = destination,
                maskedDestination = maskedDestination,
                channel = channel,
                resendAfterSeconds = resendAfterSeconds,
                codeMinLength = codeMinLength,
                codeMaxLength = codeMaxLength,
                availableChannels = availableChannels,
                expiresAt = expiresAt,
            )
        }
        return null
    }
}

@JsonClass(generateAdapter = true)
data class AuthMePayloadDto(
    val user: UserDto? = null,
    @Json(name = "csrf_token") val csrfToken: String? = null,
    val media: MediaDto? = null,
)

@JsonClass(generateAdapter = true)
data class UserDto(
    val id: String? = null,
    @Json(name = "full_name") val fullName: String? = null,
    val username: String? = null,
    val email: String? = null,
    @Json(name = "phone_country_code") val phoneCountryCode: String? = null,
    val phone: String? = null,
    @Json(name = "country_id") val countryId: String? = null,
    @Json(name = "country_name") val countryName: String? = null,
    @Json(name = "city_id") val cityId: String? = null,
    @Json(name = "city_name") val cityName: String? = null,
    @Json(name = "profile_image_path") val profileImagePath: String? = null,
    @Json(name = "profile_image_url") val profileImageUrl: String? = null,
    @Json(name = "email_verified") val emailVerified: Boolean? = null,
    @Json(name = "phone_verified") val phoneVerified: Boolean? = null,
    val roles: List<String>? = null,
    val permissions: List<String>? = null,
    @Json(name = "company_id") val companyId: String? = null,
    @Json(name = "agent_id") val agentId: String? = null,
    @Json(name = "csrf_token") val csrfToken: String? = null,
) {
    fun toDomain(): UserProfile = UserProfile(
        id = id.orEmpty(),
        fullName = fullName.orEmpty(),
        username = username,
        email = email.orEmpty(),
        phoneCountryCode = phoneCountryCode.orEmpty(),
        phone = phone.orEmpty(),
        countryId = countryId,
        countryName = countryName,
        cityId = cityId,
        cityName = cityName,
        profileImageUrl = NetworkConfig.resolveMediaUrl(profileImageUrl ?: profileImagePath),
        emailVerified = emailVerified ?: false,
        phoneVerified = phoneVerified ?: false,
        roles = roles.orEmpty(),
        permissions = permissions.orEmpty(),
        companyId = companyId,
        agentId = agentId,
    )
}

@JsonClass(generateAdapter = true)
data class OtpChannelDto(
    val id: String? = null,
    val channel: String? = null,
    val label: String? = null,
    @Json(name = "label_ar") val labelAr: String? = null,
    val enabled: Boolean? = null,
) {
    fun toDomain(): OtpChannel = OtpChannel(
        id = channel ?: id.orEmpty(),
        label = labelAr ?: label ?: channel.orEmpty(),
        enabled = enabled ?: true,
    )
}

@JsonClass(generateAdapter = true)
data class OtpSettingsDto(
    val enabled: Boolean? = null,
    @Json(name = "code_length") val codeLength: Int? = null,
    @Json(name = "ttl_minutes") val ttlMinutes: Int? = null,
    @Json(name = "resend_after_seconds") val resendAfterSeconds: Int? = null,
    @Json(name = "max_attempts") val maxAttempts: Int? = null,
    @Json(name = "default_channel") val defaultChannel: String? = null,
)

@JsonClass(generateAdapter = true)
data class OtpChannelsPayloadDto(
    val channels: List<OtpChannelDto>? = null,
    val settings: OtpSettingsDto? = null,
)

@JsonClass(generateAdapter = true)
data class OtpRequestDto(
    val identifier: String,
    val channel: String? = null,
)

@JsonClass(generateAdapter = true)
data class OtpResendDto(
    @Json(name = "challenge_id") val challengeId: String,
    val channel: String? = null,
)

@JsonClass(generateAdapter = true)
data class OtpVerifyDto(
    @Json(name = "challenge_id") val challengeId: String,
    val code: String,
)

@JsonClass(generateAdapter = true)
data class OtpChallengeDto(
    @Json(name = "challenge_id") val challengeId: String? = null,
    @Json(name = "masked_destination") val maskedDestination: String? = null,
    val destination: String? = null,
    val channel: String? = null,
    @Json(name = "resend_after_seconds") val resendAfterSeconds: Int? = null,
    @Json(name = "code_min_length") val codeMinLength: Int? = null,
    @Json(name = "code_max_length") val codeMaxLength: Int? = null,
    @Json(name = "available_channels") val availableChannels: List<OtpChannelDto>? = null,
    @Json(name = "expires_at") val expiresAt: String? = null,
) {
    fun toDomain(purpose: OtpPurpose): OtpChallenge = OtpChallenge(
        challengeId = challengeId.orEmpty(),
        purpose = purpose,
        maskedDestination = maskedDestination ?: destination.orEmpty(),
        channel = channel.orEmpty(),
        resendAfterSeconds = (resendAfterSeconds ?: 60).coerceAtLeast(0),
        codeMinLength = (codeMinLength ?: 4).coerceIn(4, 8),
        codeMaxLength = (codeMaxLength ?: 8).coerceIn(4, 8),
        availableChannels = availableChannels.orEmpty().map { it.toDomain() },
        expiresAt = expiresAt,
    )
}

@JsonClass(generateAdapter = true)
data class CountryDto(
    val id: String? = null,
    val code: String? = null,
    @Json(name = "name_ar") val nameAr: String? = null,
    @Json(name = "name_en") val nameEn: String? = null,
    val name: String? = null,
    @Json(name = "phone_code") val phoneCode: String? = null,
) {
    fun toDomain(): CountryOption = CountryOption(
        id = id.orEmpty(),
        name = nameAr?.takeIf { it.isNotBlank() }
            ?: name?.takeIf { it.isNotBlank() }
            ?: nameEn.orEmpty(),
        phoneCode = phoneCode.orEmpty(),
    )
}

@JsonClass(generateAdapter = true)
data class CityDto(
    val id: String? = null,
    @Json(name = "name_ar") val nameAr: String? = null,
    @Json(name = "name_en") val nameEn: String? = null,
    @Json(name = "city_name") val cityName: String? = null,
    val name: String? = null,
    @Json(name = "country_id") val countryId: String? = null,
) {
    fun toDomain(): CityOption = CityOption(
        id = id.orEmpty(),
        name = nameAr?.takeIf { it.isNotBlank() }
            ?: name?.takeIf { it.isNotBlank() }
            ?: cityName?.takeIf { it.isNotBlank() }
            ?: nameEn.orEmpty(),
        countryId = countryId,
    )
}

@JsonClass(generateAdapter = true)
data class CompanyDto(
    val id: String? = null,
    @Json(name = "trade_name") val tradeName: String? = null,
    @Json(name = "legal_name") val legalName: String? = null,
    val name: String? = null,
    @Json(name = "logo_path") val logoPath: Any? = null,
    @Json(name = "cover_image_path") val coverImagePath: Any? = null,
    @Json(name = "gallery_images") val galleryImages: Any? = null,
) {
    fun resolvedLogoUrl(): String? =
        extractMediaPaths(logoPath).firstNotNullOfOrNull { NetworkConfig.resolveMediaUrl(it) }

    fun resolvedGalleryUrls(): List<String> = buildList {
        extractMediaPaths(galleryImages).forEach { path ->
            NetworkConfig.resolveMediaUrl(path)?.let(::add)
        }
        extractMediaPaths(coverImagePath).forEach { path ->
            NetworkConfig.resolveMediaUrl(path)?.let(::add)
        }
    }.distinct()
}

@JsonClass(generateAdapter = true)
data class TripSummaryDto(
    val id: String? = null,
    @Json(name = "trip_number") val tripNumber: String? = null,
    @Json(name = "route_type") val routeType: String? = null,
    @Json(name = "journey_type") val journeyType: String? = null,
    @Json(name = "route_name") val routeName: String? = null,
    @Json(name = "company_id") val companyId: String? = null,
    @Json(name = "company_name") val companyName: String? = null,
    @Json(name = "carrier_name") val carrierName: String? = null,
    @Json(name = "company_phone") val companyPhone: String? = null,
    @Json(name = "logo_path") val logoPath: Any? = null,
    @Json(name = "company_logo_path") val companyLogoPath: Any? = null,
    @Json(name = "carrier_logo_url") val carrierLogoUrl: Any? = null,
    @Json(name = "cover_image_path") val coverImagePath: Any? = null,
    @Json(name = "company_cover_image_path") val companyCoverImagePath: Any? = null,
    @Json(name = "interior_image_path") val interiorImagePath: Any? = null,
    @Json(name = "exterior_image_path") val exteriorImagePath: Any? = null,
    @Json(name = "bus_image_path") val busImagePath: Any? = null,
    @Json(name = "bus_cover_image_path") val busCoverImagePath: Any? = null,
    @Json(name = "gallery_images") val galleryImages: Any? = null,
    val images: Any? = null,
    @Json(name = "origin_name") val originName: String? = null,
    @Json(name = "origin_city_name") val originCityName: String? = null,
    @Json(name = "origin_station_name") val originStationName: String? = null,
    @Json(name = "destination_name") val destinationName: String? = null,
    @Json(name = "destination_city_name") val destinationCityName: String? = null,
    @Json(name = "destination_station_name") val destinationStationName: String? = null,
    @Json(name = "attendance_time") val attendanceTime: String? = null,
    @Json(name = "departure_at") val departureAt: String? = null,
    @Json(name = "departure_time") val departureTime: String? = null,
    @Json(name = "arrival_at") val arrivalAt: String? = null,
    @Json(name = "arrival_time") val arrivalTime: String? = null,
    @Json(name = "duration_text") val durationText: String? = null,
    val amount: Double? = null,
    val price: Double? = null,
    @Json(name = "price_previous_amount") val pricePreviousAmount: Double? = null,
    @Json(name = "price_change_type") val priceChangeType: String? = null,
    @Json(name = "currency_code") val currencyCode: String? = null,
    @Json(name = "currency_symbol") val currencySymbol: String? = null,
    val currency: String? = null,
    @Json(name = "available_seats") val availableSeats: Int? = null,
    @Json(name = "total_seats") val totalSeats: Int? = null,
    @Json(name = "seat_count") val seatCount: Int? = null,
    @Json(name = "bus_name") val busName: String? = null,
    @Json(name = "bus_type") val busType: String? = null,
    @Json(name = "bus_class_label") val busClassLabel: String? = null,
    @Json(name = "model_year") val modelYear: Int? = null,
    @Json(name = "segment_id") val segmentId: String? = null,
    val rating: Double? = null,
    @Json(name = "rating_count") val ratingCount: Int? = null,
    @Json(name = "company_rating") val companyRating: Double? = null,
    @Json(name = "company_rating_count") val companyRatingCount: Int? = null,
    @Json(name = "recommendation_percent") val recommendationPercent: Int? = null,
) {
    fun toDomain(): TripSummary {
        val resolvedGallery = collectGalleryMediaUrls(
            galleryImages,
            images,
            interiorImagePath,
            exteriorImagePath,
            coverImagePath,
            busImagePath,
            busCoverImagePath,
            companyCoverImagePath,
        )
        val resolvedLogo = firstResolvedMediaUrl(carrierLogoUrl, logoPath, companyLogoPath)
        val resolvedAvailable = availableSeats ?: 0
        val resolvedTotal = (totalSeats ?: seatCount ?: resolvedAvailable).coerceAtLeast(resolvedAvailable)
        val resolvedRating = rating ?: companyRating
        val resolvedRatingCount = ratingCount ?: companyRatingCount ?: 0
        return TripSummary(
            id = id.orEmpty(),
            carrierName = companyName ?: carrierName.orEmpty(),
            carrierLogoUrl = resolvedLogo,
            originCityName = originName ?: originCityName.orEmpty(),
            originStationName = originStationName.orEmpty(),
            destinationCityName = destinationName ?: destinationCityName.orEmpty(),
            destinationStationName = destinationStationName.orEmpty(),
            departureTime = departureAt ?: departureTime.orEmpty(),
            arrivalTime = arrivalAt ?: arrivalTime.orEmpty(),
            durationText = durationText.orEmpty(),
            priceAmount = amount ?: price ?: 0.0,
            currencyCode = currencySymbol ?: currencyCode ?: currency.orEmpty(),
            availableSeats = resolvedAvailable,
            busClassLabel = busType ?: busClassLabel,
            defaultSegmentId = segmentId,
            tripNumber = tripNumber,
            routeType = routeType ?: journeyType,
            attendanceTime = attendanceTime,
            totalSeats = resolvedTotal,
            rating = resolvedRating,
            ratingCount = resolvedRatingCount,
            galleryImages = resolvedGallery,
            companyId = companyId?.takeIf { it.isNotBlank() },
            busName = busName?.takeIf { it.isNotBlank() },
            modelYear = modelYear,
            currencySymbol = currencySymbol?.takeIf { it.isNotBlank() },
            rawCurrencyCode = currencyCode?.takeIf { it.isNotBlank() },
            pricePreviousAmount = pricePreviousAmount,
            priceChangeType = priceChangeType,
            companyRating = companyRating,
            companyRatingCount = companyRatingCount ?: 0,
            recommendationPercent = recommendationPercent,
            routeName = routeName?.takeIf { it.isNotBlank() },
            companyPhone = companyPhone?.takeIf { it.isNotBlank() },
        )
    }
}

@JsonClass(generateAdapter = true)
data class TripStopDto(
    val id: String? = null,
    @Json(name = "city_name") val cityName: String? = null,
    @Json(name = "station_name") val stationName: String? = null,
    @Json(name = "station_address") val stationAddress: String? = null,
    @Json(name = "scheduled_time") val scheduledTime: String? = null,
    @Json(name = "arrival_offset_minutes") val arrivalOffsetMinutes: Int? = null,
    @Json(name = "departure_offset_minutes") val departureOffsetMinutes: Int? = null,
    @Json(name = "stop_order") val stopOrder: Int? = null,
    @Json(name = "order_index") val orderIndex: Int? = null,
    val latitude: Double? = null,
    val longitude: Double? = null,
) {
    fun toDomain(tripDepartureAt: String? = null): TripStop {
        val computedTime = scheduledTime?.takeIf { it.isNotBlank() }
            ?: computeOffsetTime(tripDepartureAt, arrivalOffsetMinutes ?: departureOffsetMinutes)
            ?: ""
        return TripStop(
            id = id.orEmpty(),
            cityName = cityName.orEmpty(),
            stationName = stationName.orEmpty(),
            scheduledTime = computedTime,
            orderIndex = stopOrder ?: orderIndex ?: 0,
            stationAddress = stationAddress?.takeIf { it.isNotBlank() },
            arrivalOffsetMinutes = arrivalOffsetMinutes,
            departureOffsetMinutes = departureOffsetMinutes,
            latitude = latitude,
            longitude = longitude,
        )
    }
}

@JsonClass(generateAdapter = true)
data class TripSegmentDto(
    val id: String? = null,
    @Json(name = "origin_order") val originOrder: Int? = null,
    @Json(name = "destination_order") val destinationOrder: Int? = null,
    @Json(name = "origin_station") val originStation: String? = null,
    @Json(name = "origin_station_address") val originStationAddress: String? = null,
    @Json(name = "from_station") val fromStation: String? = null,
    @Json(name = "destination_station") val destinationStation: String? = null,
    @Json(name = "destination_station_address") val destinationStationAddress: String? = null,
    @Json(name = "to_station") val toStation: String? = null,
    @Json(name = "departure_time") val departureTime: String? = null,
    @Json(name = "arrival_time") val arrivalTime: String? = null,
    val amount: Double? = null,
    val price: Double? = null,
    @Json(name = "currency_code") val currencyCode: String? = null,
    @Json(name = "currency_symbol") val currencySymbol: String? = null,
    val currency: String? = null,
    @Json(name = "available_seats") val availableSeats: Int? = null,
    @Json(name = "is_direct") val isDirect: Boolean? = null,
) {
    fun toDomain(
        fallbackDeparture: String = "",
        fallbackArrival: String = "",
        fallbackAvailableSeats: Int = 0,
    ): TripSegment = TripSegment(
        id = id.orEmpty(),
        fromStation = originStation ?: fromStation.orEmpty(),
        toStation = destinationStation ?: toStation.orEmpty(),
        departureTime = departureTime?.takeIf { it.isNotBlank() } ?: fallbackDeparture,
        arrivalTime = arrivalTime?.takeIf { it.isNotBlank() } ?: fallbackArrival,
        priceAmount = amount ?: price ?: 0.0,
        currencyCode = currencySymbol ?: currencyCode ?: currency.orEmpty(),
        availableSeats = availableSeats ?: fallbackAvailableSeats,
        originOrder = originOrder,
        destinationOrder = destinationOrder,
        originStationAddress = originStationAddress?.takeIf { it.isNotBlank() },
        destinationStationAddress = destinationStationAddress?.takeIf { it.isNotBlank() },
        isDirect = isDirect ?: true,
    )
}

@JsonClass(generateAdapter = true)
data class TripDetailItemDto(
    val id: String? = null,
    @Json(name = "trip_number") val tripNumber: String? = null,
    @Json(name = "route_type") val routeType: String? = null,
    @Json(name = "journey_type") val journeyType: String? = null,
    @Json(name = "route_name") val routeName: String? = null,
    @Json(name = "company_id") val companyId: String? = null,
    @Json(name = "company_name") val companyName: String? = null,
    @Json(name = "carrier_name") val carrierName: String? = null,
    @Json(name = "company_phone") val companyPhone: String? = null,
    @Json(name = "logo_path") val logoPath: Any? = null,
    @Json(name = "company_logo_path") val companyLogoPath: Any? = null,
    @Json(name = "carrier_logo_url") val carrierLogoUrl: Any? = null,
    @Json(name = "cover_image_path") val coverImagePath: Any? = null,
    @Json(name = "company_cover_image_path") val companyCoverImagePath: Any? = null,
    @Json(name = "interior_image_path") val interiorImagePath: Any? = null,
    @Json(name = "exterior_image_path") val exteriorImagePath: Any? = null,
    @Json(name = "bus_image_path") val busImagePath: Any? = null,
    @Json(name = "bus_cover_image_path") val busCoverImagePath: Any? = null,
    @Json(name = "gallery_images") val galleryImages: Any? = null,
    val images: Any? = null,
    @Json(name = "origin_name") val originName: String? = null,
    @Json(name = "origin_city_name") val originCityName: String? = null,
    @Json(name = "origin_station_name") val originStationName: String? = null,
    @Json(name = "destination_name") val destinationName: String? = null,
    @Json(name = "destination_city_name") val destinationCityName: String? = null,
    @Json(name = "destination_station_name") val destinationStationName: String? = null,
    @Json(name = "attendance_time") val attendanceTime: String? = null,
    @Json(name = "departure_at") val departureAt: String? = null,
    @Json(name = "arrival_at") val arrivalAt: String? = null,
    val amount: Double? = null,
    val price: Double? = null,
    @Json(name = "currency_code") val currencyCode: String? = null,
    @Json(name = "currency_symbol") val currencySymbol: String? = null,
    @Json(name = "available_seats") val availableSeats: Int? = null,
    @Json(name = "total_seats") val totalSeats: Int? = null,
    @Json(name = "seat_count") val seatCount: Int? = null,
    @Json(name = "bus_name") val busName: String? = null,
    @Json(name = "bus_type") val busType: String? = null,
    @Json(name = "model_year") val modelYear: Int? = null,
    @Json(name = "segment_id") val segmentId: String? = null,
    val rating: Double? = null,
    @Json(name = "rating_count") val ratingCount: Int? = null,
    @Json(name = "company_rating") val companyRating: Double? = null,
    @Json(name = "company_rating_count") val companyRatingCount: Int? = null,
    @Json(name = "recommendation_percent") val recommendationPercent: Int? = null,
    val stops: List<TripStopDto>? = null,
    val segments: List<TripSegmentDto>? = null,
    val amenities: Any? = null,
    val policies: Any? = null,
    @Json(name = "is_air_conditioned") val isAirConditioned: Int? = null,
    @Json(name = "has_wifi") val hasWifi: Int? = null,
    @Json(name = "has_usb_charging") val hasUsbCharging: Int? = null,
    @Json(name = "has_toilet") val hasToilet: Int? = null,
    @Json(name = "has_entertainment") val hasEntertainment: Int? = null,
    @Json(name = "has_power_outlet") val hasPowerOutlet: Int? = null,
    @Json(name = "has_seat_belts") val hasSeatBelts: Int? = null,
) {
    fun toDomain(): TripDetail {
        val resolvedAvailable = availableSeats ?: 0
        val resolvedTotal = (totalSeats ?: seatCount ?: resolvedAvailable).coerceAtLeast(resolvedAvailable)
        val domainSegments = segments.orEmpty().map {
            it.toDomain(
                fallbackDeparture = departureAt.orEmpty(),
                fallbackArrival = arrivalAt.orEmpty(),
                fallbackAvailableSeats = resolvedAvailable,
            )
        }
        val domainStops = stops.orEmpty().map { it.toDomain(departureAt) }
        val derivedOrigin = originName ?: originCityName ?: domainStops.firstOrNull()?.cityName.orEmpty()
        val derivedDest = destinationName ?: destinationCityName ?: domainStops.lastOrNull()?.cityName.orEmpty()
        val derivedAmenities = buildList {
            addAll(extractTextItems(amenities))
            if (isAirConditioned == 1) add("تكييف")
            if (hasWifi == 1) add("واي فاي")
            if (hasUsbCharging == 1) add("شحن USB")
            if (hasPowerOutlet == 1) add("مقبس كهرباء")
            if (hasToilet == 1) add("دورة مياه")
            if (hasEntertainment == 1) add("ترفيه")
            if (hasSeatBelts == 1) add("أحزمة أمان")
        }.distinct()
        val resolvedGallery = collectGalleryMediaUrls(
            galleryImages,
            images,
            interiorImagePath,
            exteriorImagePath,
            coverImagePath,
            busImagePath,
            busCoverImagePath,
            companyCoverImagePath,
        )
        val resolvedLogo = firstResolvedMediaUrl(carrierLogoUrl, logoPath, companyLogoPath)

        return TripDetail(
            summary = TripSummary(
                id = id.orEmpty(),
                carrierName = companyName ?: carrierName.orEmpty(),
                carrierLogoUrl = resolvedLogo,
                originCityName = derivedOrigin,
                originStationName = originStationName ?: domainSegments.firstOrNull()?.fromStation.orEmpty(),
                destinationCityName = derivedDest,
                destinationStationName = destinationStationName ?: domainSegments.lastOrNull()?.toStation.orEmpty(),
                departureTime = departureAt.orEmpty(),
                arrivalTime = arrivalAt.orEmpty(),
                durationText = "",
                priceAmount = amount ?: price ?: domainSegments.firstOrNull()?.priceAmount ?: 0.0,
                currencyCode = currencySymbol ?: currencyCode ?: domainSegments.firstOrNull()?.currencyCode.orEmpty(),
                availableSeats = resolvedAvailable,
                busClassLabel = busType,
                defaultSegmentId = segmentId ?: domainSegments.firstOrNull()?.id,
                tripNumber = tripNumber,
                routeType = routeType ?: journeyType,
                attendanceTime = attendanceTime,
                totalSeats = resolvedTotal,
                rating = rating ?: companyRating,
                ratingCount = ratingCount ?: companyRatingCount ?: 0,
                galleryImages = resolvedGallery,
                companyId = companyId?.takeIf { it.isNotBlank() },
                busName = busName?.takeIf { it.isNotBlank() },
                modelYear = modelYear,
                currencySymbol = currencySymbol?.takeIf { it.isNotBlank() },
                rawCurrencyCode = currencyCode?.takeIf { it.isNotBlank() },
                companyRating = companyRating,
                companyRatingCount = companyRatingCount ?: 0,
                recommendationPercent = recommendationPercent,
                routeName = routeName?.takeIf { it.isNotBlank() },
                companyPhone = companyPhone?.takeIf { it.isNotBlank() },
            ),
            stops = domainStops,
            segments = domainSegments,
            amenities = derivedAmenities,
            policies = extractTextItems(policies),
        )
    }
}

@JsonClass(generateAdapter = true)
data class TripDetailDto(
    val item: TripDetailItemDto? = null,
    val trip: TripSummaryDto? = null,
    val stops: List<TripStopDto>? = null,
    val segments: List<TripSegmentDto>? = null,
    val amenities: Any? = null,
    val policies: Any? = null,
) {
    fun toDomain(): TripDetail {
        if (item != null) return item.toDomain()
        val summary = (trip ?: TripSummaryDto()).toDomain()
        return TripDetail(
            summary = summary,
            stops = stops.orEmpty().map { it.toDomain(summary.departureTime) },
            segments = segments.orEmpty().map {
                it.toDomain(summary.departureTime, summary.arrivalTime, summary.availableSeats)
            },
            amenities = extractTextItems(amenities),
            policies = extractTextItems(policies),
        )
    }
}

@JsonClass(generateAdapter = true)
data class BusSeatDto(
    val id: String? = null,
    @Json(name = "seat_id") val seatId: String? = null,
    @Json(name = "seat_code") val seatCode: String? = null,
    val code: String? = null,
    @Json(name = "seat_number") val seatNumber: String? = null,
    @Json(name = "seat_row") val seatRow: Int? = null,
    val row: Int? = null,
    @Json(name = "column_code") val columnCode: String? = null,
    val column: Int? = null,
    @Json(name = "seat_type") val seatType: String? = null,
    val type: String? = null,
    @Json(name = "seat_is_available") val seatIsAvailable: Boolean? = null,
    @Json(name = "is_available") val isAvailable: Boolean? = null,
    @Json(name = "is_booked") val isBooked: Boolean? = null,
    @Json(name = "seat_gender") val seatGender: String? = null,
    val status: String? = null,
    val price: Double? = null,
    val currency: String? = null,
) {
    fun toDomain(): BusSeat {
        val statusNorm = status?.trim()?.lowercase()
        val resolvedAvailFlag = seatIsAvailable ?: isAvailable
        val isBookedState = isBooked == true || statusNorm in listOf("reserved", "booked", "occupied")
        val isUnavailableState = !isBookedState && (
            resolvedAvailFlag == false || statusNorm in listOf("unavailable", "blocked", "disabled")
            )
        val resolvedStatus = when {
            isBookedState -> SeatStatus.RESERVED
            isUnavailableState -> SeatStatus.UNAVAILABLE
            resolvedAvailFlag == true || statusNorm in listOf("available", "free", null) -> SeatStatus.AVAILABLE
            else -> SeatStatus.UNAVAILABLE
        }
        val resolvedCol = column ?: parseColumnCode(columnCode)
        val rawType = (seatType ?: type)?.lowercase()
        val resolvedOccupantGender = when (seatGender?.trim()?.lowercase()) {
            "male", "m", "ذكر" -> SeatOccupantGender.MALE
            "female", "f", "أنثى" -> SeatOccupantGender.FEMALE
            else -> null
        }
        val resolvedId = id?.takeIf { it.isNotBlank() }
            ?: seatId?.takeIf { it.isNotBlank() }
            ?: seatCode?.takeIf { it.isNotBlank() }
            ?: code.orEmpty()
        val resolvedCode = seatCode?.takeIf { it.isNotBlank() }
            ?: code?.takeIf { it.isNotBlank() }
            ?: seatNumber?.takeIf { it.isNotBlank() }
            ?: resolvedId
        return BusSeat(
            id = resolvedId,
            seatNumber = resolvedCode,
            row = seatRow ?: row ?: 1,
            column = resolvedCol,
            status = resolvedStatus,
            type = when (rawType) {
                "vip", "premium" -> SeatType.VIP
                "female_only", "ladies", "female" -> SeatType.LADIES
                "disabled", "accessible" -> SeatType.ACCESSIBLE
                "driver" -> SeatType.DRIVER
                "aisle" -> SeatType.AISLE
                "door" -> SeatType.DOOR
                "empty" -> SeatType.EMPTY
                else -> SeatType.STANDARD
            },
            occupantGender = resolvedOccupantGender,
            priceAmount = price,
            currencyCode = currency,
        )
    }

    private fun parseColumnCode(raw: String?): Int {
        val trimmed = raw?.trim()?.uppercase().orEmpty()
        trimmed.toIntOrNull()?.let { return it.coerceAtLeast(1) }
        return when (trimmed) {
            "L1", "LEFT_1" -> 1
            "L2", "LEFT_2" -> 2
            "R1", "RIGHT_1" -> 3
            "R2", "RIGHT_2" -> 4
            "M", "MID", "MIDDLE", "CENTER" -> 5
            else -> {
                val colNum = Regex("^(?:COL|C)_?(\\d+)$").matchEntire(trimmed)
                    ?.groupValues?.getOrNull(1)?.toIntOrNull()
                if (colNum != null) return colNum.coerceAtLeast(1)
                val ch = trimmed.firstOrNull() ?: return 1
                if (ch in 'A'..'Z') (ch - 'A' + 1) else 1
            }
        }
    }
}

@JsonClass(generateAdapter = true)
data class SeatMapDto(
    @Json(name = "trip_id") val tripId: String? = null,
    @Json(name = "segment_id") val segmentId: String? = null,
    val rows: Int? = null,
    val columns: Int? = null,
    @Json(name = "aisle_after_column") val aisleAfterColumn: Int? = null,
    @Json(name = "driver_on_left") val driverOnLeft: Boolean? = null,
    @Json(name = "has_doors_metadata") val hasDoorsMetadata: Boolean? = null,
    @Json(name = "layout_type") val layoutType: String? = null,
    @Json(name = "bus_layout") val busLayout: String? = null,
    val layout: String? = null,
    @Json(name = "total_seats") val totalSeats: Int? = null,
    val capacity: Int? = null,
    @Json(name = "numbering_mode") val numberingMode: String? = null,
    val serpentine: Boolean? = null,
    val items: List<BusSeatDto>? = null,
    val seats: List<BusSeatDto>? = null,
    val currency: String? = null,
) {
    fun toDomain(): SeatMap {
        val resolvedLayoutType = SeatLayoutType.fromApi(layoutType ?: busLayout ?: layout)
        val resolvedNumberingMode = when {
            !numberingMode.isNullOrBlank() -> SeatNumberingMode.fromApi(numberingMode)
            serpentine == true -> SeatNumberingMode.SERPENTINE
            serpentine == false -> SeatNumberingMode.SEQUENTIAL
            else -> SeatNumberingMode.AUTO
        }
        val resolvedDriverOnLeft = driverOnLeft ?: true
        val rawMappedSeats = (items ?: seats).orEmpty().map { it.toDomain() }
        val mappedSeats = SeatLayoutCalculator.assignSequentialDisplayNumbers(
            seats = rawMappedSeats,
            layoutType = resolvedLayoutType,
            numberingMode = resolvedNumberingMode,
            driverOnLeft = resolvedDriverOnLeft,
        )
        val maxRow = mappedSeats.maxOfOrNull { it.row } ?: 1
        val maxCol = mappedSeats.maxOfOrNull { it.column } ?: 4
        val inferredColsFromLayout = when (resolvedLayoutType) {
            SeatLayoutType.ONE_PLUS_ONE -> 2
            SeatLayoutType.TWO_PLUS_ONE, SeatLayoutType.ONE_PLUS_TWO -> 3
            SeatLayoutType.TWO_PLUS_TWO, SeatLayoutType.COACH_52 -> 4
            SeatLayoutType.AUTO, SeatLayoutType.CUSTOM -> maxCol
        }
        val hasDistinctCoords = SeatLayoutCalculator.hasDistinctGridCoordinates(mappedSeats, rows ?: maxRow)
        val resolvedCols = (columns ?: if (hasDistinctCoords) maxCol else inferredColsFromLayout).coerceAtLeast(1)
        val defaultAisle = when {
            resolvedLayoutType == SeatLayoutType.ONE_PLUS_ONE -> 1
            resolvedLayoutType == SeatLayoutType.ONE_PLUS_TWO -> 1
            resolvedLayoutType == SeatLayoutType.TWO_PLUS_ONE -> 2
            resolvedCols == 2 -> 1
            resolvedCols == 3 -> 2
            resolvedCols >= 4 -> 2
            else -> null
        }
        val passengerCount = mappedSeats.count {
            it.type !in setOf(SeatType.EMPTY, SeatType.AISLE, SeatType.DRIVER, SeatType.DOOR)
        }
        return SeatMap(
            tripId = tripId.orEmpty(),
            segmentId = segmentId,
            rows = (rows ?: maxRow).coerceAtLeast(1),
            columns = resolvedCols,
            aisleAfterColumn = aisleAfterColumn ?: defaultAisle,
            driverOnLeft = resolvedDriverOnLeft,
            hasDoorsMetadata = hasDoorsMetadata ?: mappedSeats.any { it.type == SeatType.DOOR },
            seats = mappedSeats,
            currencyCode = currency.orEmpty(),
            totalCapacity = totalSeats ?: capacity ?: passengerCount.takeIf { it > 0 },
            layoutType = resolvedLayoutType,
            numberingMode = resolvedNumberingMode,
        )
    }
}

@JsonClass(generateAdapter = true)
data class PassengerRequestDto(
    @Json(name = "seat_id") val seatId: String,
    @Json(name = "full_name_ar") val fullNameAr: String? = null,
    val gender: String? = null,
    @Json(name = "phone_country_code") val phoneCountryCode: String? = null,
    val phone: String? = null,
    @Json(name = "passport_number") val passportNumber: String? = null,
    @Json(name = "birth_date") val birthDate: String? = null,
    @Json(name = "birth_place") val birthPlace: String? = null,
    @Json(name = "passport_issue_date") val passportIssueDate: String? = null,
    @Json(name = "passport_issue_place") val passportIssuePlace: String? = null,
    @Json(name = "saved_passenger_id") val savedPassengerId: String? = null,
    val nationality: String? = null,
    @Json(name = "visa_type") val visaType: String? = null,
    @Json(name = "visa_number") val visaNumber: String? = null,
    @Json(name = "passport_image") val passportImage: String? = null,
    @Json(name = "consent_save") val consentSave: Boolean? = null,
    @Json(name = "dynamic_fields") val dynamicFields: Map<String, String>? = null,
)

@JsonClass(generateAdapter = true)
data class CreateBookingRequestDto(
    @Json(name = "trip_id") val tripId: String,
    @Json(name = "segment_id") val segmentId: String?,
    val seats: List<String>,
    val passengers: List<PassengerRequestDto>,
    @Json(name = "payment_channel") val paymentChannel: String? = null,
    @Json(name = "bank_id") val bankId: String? = null,
    @Json(name = "reference_number") val referenceNumber: String? = null,
)

@JsonClass(generateAdapter = true)
data class BankAccountDto(
    val id: String? = null,
    @Json(name = "name_ar") val nameAr: String? = null,
    @Json(name = "bank_name") val bankName: String? = null,
    @Json(name = "account_name_ar") val accountNameAr: String? = null,
    @Json(name = "account_holder") val accountHolder: String? = null,
    @Json(name = "account_number") val accountNumber: String? = null,
    val iban: String? = null,
    @Json(name = "branch_name_ar") val branchNameAr: String? = null,
    @Json(name = "notes_ar") val notesAr: String? = null,
    @Json(name = "currency_code") val currencyCode: String? = null,
) {
    fun toDomain(): BankAccountOption = BankAccountOption(
        id = id.orEmpty(),
        bankName = nameAr ?: bankName.orEmpty(),
        accountHolder = accountNameAr ?: accountHolder.orEmpty(),
        accountNumber = accountNumber.orEmpty(),
        iban = iban,
        branchName = branchNameAr?.takeIf { it.isNotBlank() },
        notes = notesAr?.takeIf { it.isNotBlank() },
        currencyCode = currencyCode?.takeIf { it.isNotBlank() },
    )
}

@JsonClass(generateAdapter = true)
data class PaymentChannelDto(
    val id: String? = null,
    val code: String? = null,
    val name: String? = null,
    @Json(name = "requires_transfer_reference") val requiresTransferReference: Boolean? = null,
    @Json(name = "requires_receipt_upload") val requiresReceiptUpload: Boolean? = null,
    @Json(name = "max_receipt_size_bytes") val maxReceiptSizeBytes: Long? = null,
    @Json(name = "allowed_mime_types") val allowedMimeTypes: List<String>? = null,
    @Json(name = "bank_accounts") val bankAccounts: List<BankAccountDto>? = null,
) {
    fun toDomain(): PaymentChannelOption = PaymentChannelOption(
        id = id.orEmpty(),
        code = code.orEmpty(),
        name = name.orEmpty(),
        requiresTransferReference = requiresTransferReference ?: false,
        requiresReceiptUpload = requiresReceiptUpload ?: false,
        maxReceiptSizeBytes = maxReceiptSizeBytes ?: (5L * 1024L * 1024L),
        allowedMimeTypes = allowedMimeTypes ?: listOf("image/jpeg", "image/png", "image/webp"),
        bankAccounts = bankAccounts.orEmpty().map { it.toDomain() },
    )
}

@JsonClass(generateAdapter = true)
data class BookingPassengerItemDto(
    @Json(name = "full_name_ar") val fullNameAr: String? = null,
    @Json(name = "seat_code") val seatCode: String? = null,
)

@JsonClass(generateAdapter = true)
data class BookingSegmentItemDto(
    @Json(name = "origin_name_ar") val originNameAr: String? = null,
    @Json(name = "destination_name_ar") val destinationNameAr: String? = null,
)

@JsonClass(generateAdapter = true)
data class BookingTicketRefDto(
    val id: String? = null,
    @Json(name = "ticket_number") val ticketNumber: String? = null,
    val status: String? = null,
    val amount: Double? = null,
    @Json(name = "issued_at") val issuedAt: String? = null,
    @Json(name = "seat_code") val seatCode: String? = null,
    @Json(name = "full_name_ar") val fullNameAr: String? = null,
    @Json(name = "qr_token") val qrToken: String? = null,
) {
    fun toTicketRecord(bookingId: String, routeSummary: String, departureTime: String): TicketRecord =
        TicketRecord(
            id = id.orEmpty(),
            ticketNumber = ticketNumber.orEmpty(),
            bookingId = bookingId,
            qrPayload = qrToken,
            qrImageUrl = null,
            passengerName = fullNameAr.orEmpty(),
            seatNumber = seatCode.orEmpty(),
            routeSummary = routeSummary,
            departureTime = departureTime,
            issuedAt = issuedAt.orEmpty(),
            status = status ?: "active",
            amount = amount,
        )
}

@JsonClass(generateAdapter = true)
data class BookingEnvelopeDto(
    val booking: BookingDto? = null,
)

@JsonClass(generateAdapter = true)
data class BookingDto(
    val id: String? = null,
    @Json(name = "booking_number") val bookingNumber: String? = null,
    @Json(name = "trip_id") val tripId: String? = null,
    @Json(name = "segment_id") val segmentId: String? = null,
    val status: String? = null,
    @Json(name = "status_label") val statusLabel: String? = null,
    @Json(name = "route_name") val routeName: String? = null,
    @Json(name = "route_summary") val routeSummary: String? = null,
    @Json(name = "travel_date") val travelDate: String? = null,
    @Json(name = "departure_at") val departureAt: String? = null,
    @Json(name = "departure_time") val departureTime: String? = null,
    @Json(name = "company_name") val companyName: String? = null,
    @Json(name = "carrier_name") val carrierName: String? = null,
    @Json(name = "subtotal_amount") val subtotalAmount: Double? = null,
    @Json(name = "tax_amount") val taxAmount: Double? = null,
    @Json(name = "tax_rate") val taxRate: Double? = null,
    @Json(name = "total_amount") val totalAmount: Double? = null,
    @Json(name = "currency_code") val currencyCode: String? = null,
    @Json(name = "currency_symbol") val currencySymbol: String? = null,
    val currency: String? = null,
    @Json(name = "seat_numbers") val seatNumbers: List<String>? = null,
    @Json(name = "passenger_names") val passengerNames: List<String>? = null,
    val passengers: List<BookingPassengerItemDto>? = null,
    val segments: List<BookingSegmentItemDto>? = null,
    val tickets: List<BookingTicketRefDto>? = null,
    val message: String? = null,
    @Json(name = "ticket_id") val ticketId: String? = null,
    @Json(name = "payment_status") val paymentStatus: String? = null,
    @Json(name = "payment_channel") val paymentChannel: String? = null,
    @Json(name = "payment_bank_name") val paymentBankName: String? = null,
    @Json(name = "payment_bank_account") val paymentBankAccount: String? = null,
    @Json(name = "payment_reference_number") val paymentReferenceNumber: String? = null,
    @Json(name = "payment_receipt_image_path") val paymentReceiptImagePath: String? = null,
    @Json(name = "review_submitted") val reviewSubmitted: Boolean? = null,
    @Json(name = "held_until") val heldUntil: String? = null,
    @Json(name = "cancellation_reason") val cancellationReason: String? = null,
) {
    fun toDomain(): BookingRecord {
        val computedRoute = routeSummary
            ?: routeName
            ?: segments?.firstOrNull()?.let { seg ->
                listOfNotNull(seg.originNameAr, seg.destinationNameAr)
                    .filter { it.isNotBlank() }
                    .joinToString(" ← ")
            }
            ?: ""
        val computedSeats = seatNumbers ?: passengers?.mapNotNull { it.seatCode }.orEmpty()
        val computedPassengers = passengerNames ?: passengers?.mapNotNull { it.fullNameAr }.orEmpty()
        val computedTicketId = ticketId ?: tickets?.firstOrNull()?.id
        val depTime = departureAt ?: departureTime.orEmpty()
        val resolvedId = id.orEmpty()

        val parsedStatus = BookingStatus.fromApi(status)
        return BookingRecord(
            id = resolvedId,
            bookingNumber = bookingNumber ?: resolvedId,
            status = parsedStatus,
            statusLabel = BookingFormatters.bookingStatusLabel(
                status = parsedStatus,
                rawLabel = statusLabel ?: status,
                isArabic = true,
            ),
            routeSummary = computedRoute,
            travelDate = travelDate ?: departureAt?.take(10).orEmpty(),
            departureTime = depTime,
            carrierName = companyName ?: carrierName.orEmpty(),
            totalAmount = totalAmount ?: 0.0,
            currencyCode = currencySymbol ?: currencyCode ?: currency.orEmpty(),
            seatNumbers = computedSeats,
            passengerNames = computedPassengers,
            serverMessage = message,
            ticketId = computedTicketId,
            paymentStatus = paymentStatus,
            paymentChannel = paymentChannel,
            paymentBankName = paymentBankName,
            paymentBankAccount = paymentBankAccount,
            paymentReferenceNumber = paymentReferenceNumber,
            paymentReceiptImageUrl = NetworkConfig.resolveMediaUrl(paymentReceiptImagePath),
            reviewSubmitted = reviewSubmitted ?: false,
            heldUntil = heldUntil,
            subtotalAmount = subtotalAmount,
            taxAmount = taxAmount,
            taxRate = taxRate,
            cancellationReason = cancellationReason,
            tickets = tickets.orEmpty().map { it.toTicketRecord(resolvedId, computedRoute, depTime) },
            tripId = tripId,
            segmentId = segmentId,
        )
    }
}

@JsonClass(generateAdapter = true)
data class TicketEnvelopeDto(
    val ticket: TicketDto? = null,
    val valid: Boolean? = null,
)

@JsonClass(generateAdapter = true)
data class TicketDto(
    val id: String? = null,
    @Json(name = "ticket_number") val ticketNumber: String? = null,
    @Json(name = "booking_id") val bookingId: String? = null,
    @Json(name = "booking_number") val bookingNumber: String? = null,
    @Json(name = "booking_status") val bookingStatus: String? = null,
    @Json(name = "payment_status") val paymentStatus: String? = null,
    @Json(name = "payment_channel") val paymentChannel: String? = null,
    @Json(name = "company_name") val companyName: String? = null,
    @Json(name = "qr_token") val qrToken: String? = null,
    @Json(name = "qr_payload") val qrPayload: String? = null,
    @Json(name = "qr_image_url") val qrImageUrl: String? = null,
    @Json(name = "full_name_ar") val fullNameAr: String? = null,
    @Json(name = "passenger_name") val passengerName: String? = null,
    @Json(name = "seat_code") val seatCode: String? = null,
    @Json(name = "seat_number") val seatNumber: String? = null,
    @Json(name = "route_label") val routeLabel: String? = null,
    @Json(name = "route_summary") val routeSummary: String? = null,
    @Json(name = "departure_at") val departureAt: String? = null,
    @Json(name = "departure_time") val departureTime: String? = null,
    @Json(name = "issued_at") val issuedAt: String? = null,
    val status: String? = null,
    val amount: Double? = null,
    @Json(name = "currency_code") val currencyCode: String? = null,
    @Json(name = "currency_symbol") val currencySymbol: String? = null,
    val gender: String? = null,
) {
    fun toDomain(): TicketRecord = TicketRecord(
        id = id.orEmpty(),
        ticketNumber = ticketNumber.orEmpty(),
        bookingId = bookingId.orEmpty(),
        qrPayload = qrToken ?: qrPayload,
        qrImageUrl = qrImageUrl,
        passengerName = fullNameAr ?: passengerName.orEmpty(),
        seatNumber = seatCode ?: seatNumber.orEmpty(),
        routeSummary = routeLabel ?: routeSummary.orEmpty(),
        departureTime = departureAt ?: departureTime.orEmpty(),
        issuedAt = issuedAt.orEmpty(),
        status = status ?: "active",
        amount = amount,
        companyName = companyName.orEmpty(),
        bookingNumber = bookingNumber.orEmpty(),
        bookingStatus = bookingStatus.orEmpty(),
        paymentStatus = paymentStatus.orEmpty(),
        paymentChannel = paymentChannel.orEmpty(),
        currencyCode = currencySymbol ?: currencyCode.orEmpty(),
        gender = gender,
    )
}

@JsonClass(generateAdapter = true)
data class NotificationDto(
    val id: String? = null,
    val type: String? = null,
    @Json(name = "title_ar") val titleAr: String? = null,
    @Json(name = "title_en") val titleEn: String? = null,
    val title: String? = null,
    val subject: String? = null,
    @Json(name = "body_ar") val bodyAr: String? = null,
    @Json(name = "body_en") val bodyEn: String? = null,
    val body: String? = null,
    val message: String? = null,
    @Json(name = "reference_type") val referenceType: String? = null,
    @Json(name = "reference_id") val referenceId: String? = null,
    @Json(name = "created_at") val createdAt: String? = null,
    @Json(name = "read_at") val readAt: String? = null,
    @Json(name = "is_read") val isRead: Boolean? = null,
) {
    fun toDomain(): AppNotification = AppNotification(
        id = id.orEmpty(),
        title = titleAr?.takeIf { it.isNotBlank() }
            ?: title?.takeIf { it.isNotBlank() }
            ?: subject?.takeIf { it.isNotBlank() }
            ?: titleEn.orEmpty(),
        body = bodyAr?.takeIf { it.isNotBlank() }
            ?: body?.takeIf { it.isNotBlank() }
            ?: message?.takeIf { it.isNotBlank() }
            ?: bodyEn.orEmpty(),
        createdAt = createdAt.orEmpty(),
        isRead = isRead ?: !readAt.isNullOrBlank(),
        type = type.orEmpty(),
        referenceType = referenceType?.takeIf { it.isNotBlank() },
        referenceId = referenceId?.takeIf { it.isNotBlank() },
    )
}

@JsonClass(generateAdapter = true)
data class ApiEnvelope<T>(
    val success: Boolean? = null,
    val data: T? = null,
    val message: String? = null,
    @Json(name = "error_code") val errorCode: String? = null,
    @Json(name = "otp_required") val otpRequired: Boolean? = null,
    @Json(name = "requires_otp") val requiresOtp: Boolean? = null,
)

@JsonClass(generateAdapter = true)
data class EmptyEnvelopeDto(
    val success: Boolean? = null,
    val message: String? = null,
    @Json(name = "error_code") val errorCode: String? = null,
)

private fun computeOffsetTime(baseTimestamp: String?, offsetMinutes: Int?): String? {
    val raw = baseTimestamp?.trim()?.takeIf { it.isNotEmpty() } ?: return null
    val offset = offsetMinutes ?: return null
    val formats = listOf("yyyy-MM-dd HH:mm:ss", "yyyy-MM-dd'T'HH:mm:ss", "yyyy-MM-dd HH:mm", "HH:mm:ss", "HH:mm")
    for (pattern in formats) {
        val parsed = runCatching {
            val sdf = SimpleDateFormat(pattern, Locale.US)
            sdf.isLenient = false
            sdf.parse(raw)
        }.getOrNull()
        if (parsed != null) {
            val cal = Calendar.getInstance().apply {
                time = parsed
                add(Calendar.MINUTE, offset)
            }
            val outPattern = if (pattern.contains("yyyy")) "yyyy-MM-dd HH:mm" else "HH:mm"
            return SimpleDateFormat(outPattern, Locale.US).format(cal.time)
        }
    }
    return null
}

private val MEDIA_PATH_KEYS = listOf(
    "url",
    "image_url",
    "full_url",
    "src",
    "media_url",
    "image_path",
    "path",
    "file_path",
    "image",
    "thumbnail_url",
    "thumb_url",
)

private val TEXT_ITEM_KEYS = listOf(
    "label",
    "name_ar",
    "name",
    "title_ar",
    "title",
    "text",
    "value",
    "description",
)

private val JSON_MEDIA_STRING_TOKEN_REGEX = Regex(""""([^"]+)"""")

private fun collectGalleryMediaUrls(vararg sources: Any?): List<String> = buildList {
    for (source in sources) {
        extractMediaPaths(source).forEach { rawPath ->
            NetworkConfig.resolveMediaUrl(rawPath)?.let(::add)
        }
    }
}.distinct()

private fun firstResolvedMediaUrl(vararg sources: Any?): String? {
    for (source in sources) {
        val resolved = extractMediaPaths(source)
            .firstNotNullOfOrNull { NetworkConfig.resolveMediaUrl(it) }
        if (resolved != null) return resolved
    }
    return null
}

private fun extractMediaPaths(raw: Any?): List<String> = when (raw) {
    null -> emptyList()
    is String -> {
        val trimmed = raw.trim()
        when {
            trimmed.isEmpty() -> emptyList()
            trimmed.startsWith("[") || trimmed.startsWith("{") -> {
                val decoded = JSON_MEDIA_STRING_TOKEN_REGEX.findAll(trimmed)
                    .map { it.groupValues[1].replace("\\/", "/").trim() }
                    .filter {
                        it.isNotEmpty() &&
                            it !in MEDIA_PATH_KEYS &&
                            (it.contains('/') || it.contains('.'))
                    }
                    .toList()
                decoded
            }
            else -> listOf(trimmed)
        }
    }
    is Iterable<*> -> raw.flatMap(::extractMediaPaths)
    is Map<*, *> -> {
        val preferred = buildList {
            for (key in MEDIA_PATH_KEYS) {
                if (raw.containsKey(key)) {
                    addAll(extractMediaPaths(raw[key]))
                }
            }
        }
        if (preferred.isNotEmpty()) {
            preferred
        } else {
            buildList {
                raw.values.forEach { value ->
                    when (value) {
                        is String -> {
                            val candidate = value.trim()
                            if (candidate.contains('/') || candidate.contains('.')) {
                                addAll(extractMediaPaths(candidate))
                            }
                        }
                        is Map<*, *>, is Iterable<*> -> addAll(extractMediaPaths(value))
                    }
                }
            }
        }
    }
    else -> emptyList()
}

private fun extractTextItems(raw: Any?): List<String> = when (raw) {
    null -> emptyList()
    is String -> raw.trim().takeIf { it.isNotEmpty() }?.let(::listOf).orEmpty()
    is Iterable<*> -> raw.flatMap(::extractTextItems)
    is Map<*, *> -> {
        val single = extractTextItem(raw)
        if (single != null) {
            listOf(single)
        } else {
            raw.values.flatMap(::extractTextItems)
        }
    }
    else -> emptyList()
}

private fun extractTextItem(raw: Any?): String? {
    return when (raw) {
        is String -> raw.trim().takeIf { it.isNotEmpty() }
        is Map<*, *> -> {
            for (key in TEXT_ITEM_KEYS) {
                val candidate = (raw[key] as? String)?.trim()
                if (!candidate.isNullOrEmpty()) return candidate
            }
            null
        }
        else -> null
    }
}
