package com.example.data.remote.dto

import com.example.core.config.NetworkConfig
import com.example.domain.model.BookingRequestRecord
import com.example.domain.model.CmsPageDetail
import com.example.domain.model.CmsPageSummary
import com.example.domain.model.ContactChannelOption
import com.example.domain.model.CurrencyOption
import com.example.domain.model.CustomerSavedProfile
import com.example.domain.model.FeePolicy
import com.example.domain.model.PassengerGender
import com.example.domain.model.RouteSummary
import com.example.domain.model.StationOption
import com.example.domain.model.UserActivityItem
import com.example.domain.model.UserSessionItem
import com.squareup.moshi.Json
import com.squareup.moshi.JsonClass

@JsonClass(generateAdapter = true)
data class RegistrationOtpRequestDto(
    @Json(name = "full_name") val fullName: String,
    val email: String,
    @Json(name = "phone_country_code") val phoneCountryCode: String,
    val phone: String,
    val password: String,
    @Json(name = "country_id") val countryId: String? = null,
    @Json(name = "city_id") val cityId: String? = null,
    val channel: String? = null,
)

@JsonClass(generateAdapter = true)
data class VerificationRequestDto(
    val field: String,
    val value: String,
    val channel: String? = null,
)

@JsonClass(generateAdapter = true)
data class CustomerProfileEnvelopeDto(
    @Json(name = "customer_profile") val customerProfile: CustomerProfileDto? = null,
    val profile: CustomerProfileDto? = null,
)

@JsonClass(generateAdapter = true)
data class CustomerProfileDto(
    @Json(name = "full_name_ar") val fullNameAr: String? = null,
    @Json(name = "full_name_en") val fullNameEn: String? = null,
    val gender: String? = null,
    @Json(name = "phone_country_code") val phoneCountryCode: String? = null,
    val phone: String? = null,
    @Json(name = "passport_number") val passportNumber: String? = null,
    @Json(name = "birth_date") val birthDate: String? = null,
    @Json(name = "birth_place") val birthPlace: String? = null,
    @Json(name = "passport_issue_date") val passportIssueDate: String? = null,
    @Json(name = "passport_issue_place") val passportIssuePlace: String? = null,
    val nationality: String? = null,
) {
    fun toDomain(): CustomerSavedProfile = CustomerSavedProfile(
        fullNameAr = fullNameAr.orEmpty(),
        fullNameEn = fullNameEn.orEmpty(),
        gender = when (gender?.trim()?.lowercase()) {
            "male", "m" -> PassengerGender.MALE
            "female", "f" -> PassengerGender.FEMALE
            else -> null
        },
        phoneCountryCode = phoneCountryCode?.takeIf { it.isNotBlank() } ?: "+967",
        phone = phone.orEmpty(),
        passportNumber = passportNumber.orEmpty(),
        birthDate = birthDate.orEmpty(),
        birthPlace = birthPlace.orEmpty(),
        passportIssueDate = passportIssueDate.orEmpty(),
        passportIssuePlace = passportIssuePlace.orEmpty(),
        nationality = nationality.orEmpty(),
    )
}

@JsonClass(generateAdapter = true)
data class CustomerProfileUpdateDto(
    @Json(name = "full_name_ar") val fullNameAr: String,
    @Json(name = "full_name_en") val fullNameEn: String? = null,
    val gender: String? = null,
    @Json(name = "phone_country_code") val phoneCountryCode: String,
    val phone: String,
    @Json(name = "passport_number") val passportNumber: String? = null,
    @Json(name = "birth_date") val birthDate: String? = null,
    @Json(name = "birth_place") val birthPlace: String? = null,
    @Json(name = "passport_issue_date") val passportIssueDate: String? = null,
    @Json(name = "passport_issue_place") val passportIssuePlace: String? = null,
    val nationality: String? = null,
)

@JsonClass(generateAdapter = true)
data class UserSessionDto(
    val id: String? = null,
    @Json(name = "device_name") val deviceName: String? = null,
    @Json(name = "ip_address") val ipAddress: String? = null,
    @Json(name = "user_agent") val userAgent: String? = null,
    @Json(name = "last_active_at") val lastActiveAt: String? = null,
    @Json(name = "created_at") val createdAt: String? = null,
    @Json(name = "is_current") val isCurrent: Boolean? = null,
) {
    fun toDomain(): UserSessionItem = UserSessionItem(
        id = id.orEmpty(),
        deviceName = deviceName?.takeIf { it.isNotBlank() } ?: "جهاز متصل",
        ipAddress = ipAddress.orEmpty(),
        userAgent = userAgent.orEmpty(),
        lastActiveAt = lastActiveAt.orEmpty(),
        createdAt = createdAt.orEmpty(),
        isCurrent = isCurrent ?: false,
    )
}

@JsonClass(generateAdapter = true)
data class UserActivityDto(
    val id: String? = null,
    val action: String? = null,
    val description: String? = null,
    @Json(name = "ip_address") val ipAddress: String? = null,
    @Json(name = "created_at") val createdAt: String? = null,
) {
    fun toDomain(): UserActivityItem = UserActivityItem(
        id = id.orEmpty(),
        action = action.orEmpty(),
        description = description.orEmpty(),
        ipAddress = ipAddress.orEmpty(),
        createdAt = createdAt.orEmpty(),
    )
}

@JsonClass(generateAdapter = true)
data class CurrencyDto(
    val id: String? = null,
    val code: String? = null,
    val symbol: String? = null,
    @Json(name = "name_ar") val nameAr: String? = null,
    val name: String? = null,
    @Json(name = "exchange_rate") val exchangeRate: Double? = null,
) {
    fun toDomain(): CurrencyOption = CurrencyOption(
        id = id.orEmpty(),
        code = code.orEmpty(),
        symbol = symbol ?: code.orEmpty(),
        name = nameAr ?: name.orEmpty(),
        exchangeRate = exchangeRate ?: 1.0,
    )
}

@JsonClass(generateAdapter = true)
data class StationDto(
    val id: String? = null,
    @Json(name = "name_ar") val nameAr: String? = null,
    val name: String? = null,
    val address: String? = null,
    @Json(name = "city_id") val cityId: String? = null,
    @Json(name = "city_name") val cityName: String? = null,
    val latitude: Double? = null,
    val longitude: Double? = null,
) {
    fun toDomain(): StationOption = StationOption(
        id = id.orEmpty(),
        name = nameAr ?: name.orEmpty(),
        address = address.orEmpty(),
        cityId = cityId,
        cityName = cityName.orEmpty(),
        latitude = latitude,
        longitude = longitude,
    )
}

@JsonClass(generateAdapter = true)
data class RouteDto(
    val id: String? = null,
    @Json(name = "name_ar") val nameAr: String? = null,
    val name: String? = null,
    @Json(name = "origin_name") val originName: String? = null,
    @Json(name = "origin_city_name") val originCityName: String? = null,
    @Json(name = "destination_name") val destinationName: String? = null,
    @Json(name = "destination_city_name") val destinationCityName: String? = null,
    @Json(name = "distance_km") val distanceKm: Double? = null,
    @Json(name = "estimated_minutes") val estimatedMinutes: Int? = null,
    @Json(name = "stops_count") val stopsCount: Int? = null,
) {
    fun toDomain(): RouteSummary = RouteSummary(
        id = id.orEmpty(),
        name = nameAr ?: name.orEmpty(),
        originCityName = originName ?: originCityName.orEmpty(),
        destinationCityName = destinationName ?: destinationCityName.orEmpty(),
        distanceKm = distanceKm,
        estimatedMinutes = estimatedMinutes,
        stopsCount = stopsCount ?: 0,
    )
}

@JsonClass(generateAdapter = true)
data class RouteEnvelopeDto(
    val route: RouteDto? = null,
    val item: RouteDto? = null,
)

@JsonClass(generateAdapter = true)
data class BookingReviewRequestDto(
    val rating: Int,
    val comment: String? = null,
)

@JsonClass(generateAdapter = true)
data class FeePolicyDto(
    @Json(name = "cancellation_fee_percent") val cancellationFeePercent: Double? = null,
    @Json(name = "cancellation_free_hours") val cancellationFreeHours: Int? = null,
    @Json(name = "change_fee_percent") val changeFeePercent: Double? = null,
    @Json(name = "notes_ar") val notesAr: String? = null,
    val notes: String? = null,
) {
    fun toDomain(): FeePolicy = FeePolicy(
        cancellationFeePercent = cancellationFeePercent ?: 0.0,
        cancellationFreeHours = cancellationFreeHours ?: 24,
        changeFeePercent = changeFeePercent ?: 0.0,
        notes = notesAr ?: notes.orEmpty(),
    )
}

@JsonClass(generateAdapter = true)
data class CreateBookingRequestItemDto(
    @Json(name = "booking_id") val bookingId: String,
    @Json(name = "request_type") val requestType: String,
    val reason: String,
    @Json(name = "new_trip_id") val newTripId: String? = null,
)

@JsonClass(generateAdapter = true)
data class BookingRequestItemDto(
    val id: String? = null,
    @Json(name = "booking_id") val bookingId: String? = null,
    @Json(name = "booking_number") val bookingNumber: String? = null,
    @Json(name = "request_type") val requestType: String? = null,
    val status: String? = null,
    val reason: String? = null,
    @Json(name = "fee_amount") val feeAmount: Double? = null,
    @Json(name = "refund_amount") val refundAmount: Double? = null,
    @Json(name = "created_at") val createdAt: String? = null,
    @Json(name = "admin_notes") val adminNotes: String? = null,
) {
    fun toDomain(): BookingRequestRecord = BookingRequestRecord(
        id = id.orEmpty(),
        bookingId = bookingId.orEmpty(),
        bookingNumber = bookingNumber.orEmpty(),
        requestType = requestType.orEmpty(),
        status = status.orEmpty(),
        reason = reason.orEmpty(),
        feeAmount = feeAmount,
        refundAmount = refundAmount,
        createdAt = createdAt.orEmpty(),
        adminNotes = adminNotes,
    )
}

@JsonClass(generateAdapter = true)
data class BookingRequestEnvelopeDto(
    val request: BookingRequestItemDto? = null,
    val item: BookingRequestItemDto? = null,
)

@JsonClass(generateAdapter = true)
data class CmsPageSummaryDto(
    val slug: String? = null,
    @Json(name = "title_ar") val titleAr: String? = null,
    val title: String? = null,
    val excerpt: String? = null,
) {
    fun toDomain(): CmsPageSummary = CmsPageSummary(
        slug = slug.orEmpty(),
        title = titleAr ?: title.orEmpty(),
        excerpt = excerpt.orEmpty(),
    )
}

@JsonClass(generateAdapter = true)
data class CmsPageDetailDto(
    val slug: String? = null,
    @Json(name = "title_ar") val titleAr: String? = null,
    val title: String? = null,
    @Json(name = "content_ar") val contentAr: String? = null,
    val content: String? = null,
    val body: String? = null,
    @Json(name = "updated_at") val updatedAt: String? = null,
) {
    fun toDomain(): CmsPageDetail = CmsPageDetail(
        slug = slug.orEmpty(),
        title = titleAr ?: title.orEmpty(),
        content = contentAr ?: content ?: body.orEmpty(),
        updatedAt = updatedAt.orEmpty(),
    )
}

@JsonClass(generateAdapter = true)
data class CmsPageEnvelopeDto(
    val page: CmsPageDetailDto? = null,
    val item: CmsPageDetailDto? = null,
)

@JsonClass(generateAdapter = true)
data class ContactChannelDto(
    val id: String? = null,
    val type: String? = null,
    @Json(name = "label_ar") val labelAr: String? = null,
    val label: String? = null,
    val value: String? = null,
) {
    fun toDomain(): ContactChannelOption = ContactChannelOption(
        id = id.orEmpty(),
        type = type.orEmpty(),
        label = labelAr ?: label ?: type.orEmpty(),
        value = value.orEmpty(),
    )
}

@JsonClass(generateAdapter = true)
data class ContactMessageRequestDto(
    val name: String,
    val email: String,
    val phone: String? = null,
    val subject: String,
    val message: String,
    val website: String = "",
)

@JsonClass(generateAdapter = true)
data class LanguageSetRequestDto(
    val language: String,
)
