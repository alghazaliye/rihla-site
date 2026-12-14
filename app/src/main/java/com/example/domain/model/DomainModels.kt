package com.example.domain.model

enum class AppLanguage(val code: String) {
    ARABIC("ar"),
    ENGLISH("en");

    companion object {
        fun fromCode(code: String?): AppLanguage =
            entries.firstOrNull { it.code == code } ?: ARABIC
    }
}

enum class ThemeMode(val code: String) {
    SYSTEM("system"),
    LIGHT("light"),
    DARK("dark");

    companion object {
        fun fromCode(code: String?): ThemeMode =
            entries.firstOrNull { it.code == code } ?: DARK
    }
}

enum class BackendConfigStatus {
    CONFIGURED,
    PLACEHOLDER_UNCONFIGURED,
    INVALID_HTTPS_IN_RELEASE,
}

data class UserProfile(
    val id: String,
    val fullName: String,
    val username: String? = null,
    val email: String,
    val phoneCountryCode: String = "",
    val phone: String = "",
    val countryId: String? = null,
    val countryName: String? = null,
    val cityId: String? = null,
    val cityName: String? = null,
    val profileImageUrl: String? = null,
)

enum class OtpPurpose(val apiScope: String) {
    LOGIN("login"),
    REGISTRATION("registration"),
    PASSWORD_RECOVERY("password_recovery"),
}

data class OtpChannel(
    val id: String,
    val label: String,
)

data class OtpChallenge(
    val challengeId: String,
    val purpose: OtpPurpose,
    val maskedDestination: String,
    val channel: String,
    val resendAfterSeconds: Int,
    val codeMinLength: Int = 4,
    val codeMaxLength: Int = 8,
)

data class CountryOption(
    val id: String,
    val name: String,
    val phoneCode: String = "",
)

data class CityOption(
    val id: String,
    val name: String,
    val countryId: String? = null,
)

data class TripSearchQuery(
    val originCity: CityOption? = null,
    val destinationCity: CityOption? = null,
    val travelDate: String = "",
    val passengersCount: Int = 1,
)

enum class TripSortOption {
    DEPARTURE_TIME_ASC,
    PRICE_ASC,
    PRICE_DESC,
    AVAILABLE_SEATS_DESC,
}

data class TripSummary(
    val id: String,
    val carrierName: String,
    val carrierLogoUrl: String? = null,
    val originCityName: String,
    val originStationName: String,
    val destinationCityName: String,
    val destinationStationName: String,
    val departureTime: String,
    val arrivalTime: String,
    val durationText: String,
    val priceAmount: Double,
    val currencyCode: String,
    val availableSeats: Int,
    val busClassLabel: String? = null,
    val defaultSegmentId: String? = null,
    val tripNumber: String? = null,
    val routeType: String? = null,
    val attendanceTime: String? = null,
    val totalSeats: Int = 0,
    val rating: Double? = null,
    val ratingCount: Int = 0,
    val recommendationPercent: Int? = null,
    val companyRating: Double? = null,
    val companyRatingCount: Int = 0,
    val galleryImages: List<String> = emptyList(),
    val companyId: String? = null,
)

data class TripStop(
    val id: String,
    val cityName: String,
    val stationName: String,
    val scheduledTime: String,
    val orderIndex: Int,
)

data class TripSegment(
    val id: String,
    val fromStation: String,
    val toStation: String,
    val departureTime: String,
    val arrivalTime: String,
    val priceAmount: Double,
    val currencyCode: String,
    val availableSeats: Int,
)

data class TripDetail(
    val summary: TripSummary,
    val stops: List<TripStop>,
    val segments: List<TripSegment>,
    val amenities: List<String>,
    val policies: List<String>,
)

enum class SeatStatus {
    AVAILABLE,
    RESERVED,
    UNAVAILABLE,
}

enum class SeatType {
    STANDARD,
    VIP,
    LADIES,
    ACCESSIBLE,
    DRIVER,
    AISLE,
    DOOR,
    EMPTY,
}

enum class SeatOccupantGender {
    MALE,
    FEMALE,
}

data class BusSeat(
    val id: String,
    val seatNumber: String,
    val row: Int,
    val column: Int,
    val status: SeatStatus,
    val type: SeatType,
    val occupantGender: SeatOccupantGender? = null,
    val priceAmount: Double? = null,
    val currencyCode: String? = null,
)

data class SeatMap(
    val tripId: String,
    val segmentId: String?,
    val rows: Int,
    val columns: Int,
    val aisleAfterColumn: Int? = null,
    val driverOnLeft: Boolean = true,
    val hasDoorsMetadata: Boolean = false,
    val seats: List<BusSeat>,
    val currencyCode: String,
)

enum class PassengerGender(val apiValue: String) {
    MALE("male"),
    FEMALE("female"),
}

data class PassengerForm(
    val seatId: String,
    val seatNumber: String,
    val fullNameAr: String = "",
    val gender: PassengerGender? = null,
    val phoneCountryCode: String = "+966",
    val phone: String = "",
    val passportNumber: String = "",
    val birthDate: String = "",
    val birthPlace: String = "",
    val passportIssueDate: String = "",
    val passportIssuePlace: String = "",
)

data class PassengerFieldErrors(
    val fullNameAr: String? = null,
    val gender: String? = null,
    val phoneCountryCode: String? = null,
    val phone: String? = null,
    val passportNumber: String? = null,
    val birthDate: String? = null,
    val birthPlace: String? = null,
    val passportIssueDate: String? = null,
    val passportIssuePlace: String? = null,
) {
    val hasErrors: Boolean
        get() = listOf(
            fullNameAr,
            gender,
            phoneCountryCode,
            phone,
            passportNumber,
            birthDate,
            birthPlace,
            passportIssueDate,
            passportIssuePlace,
        ).any { it != null }
}

data class BankAccountOption(
    val id: String,
    val bankName: String,
    val accountHolder: String,
    val accountNumber: String,
    val iban: String? = null,
)

data class PaymentChannelOption(
    val id: String,
    val code: String,
    val name: String,
    val requiresTransferReference: Boolean,
    val requiresReceiptUpload: Boolean,
    val maxReceiptSizeBytes: Long = 5L * 1024L * 1024L,
    val allowedMimeTypes: List<String> = listOf("image/jpeg", "image/png", "image/webp"),
    val bankAccounts: List<BankAccountOption> = emptyList(),
)

enum class BookingStatus(val apiValue: String) {
    PENDING("pending"),
    CONFIRMED("confirmed"),
    COMPLETED("completed"),
    REJECTED("rejected"),
    CANCELLED("cancelled"),
    EXPIRED("expired"),
    UNKNOWN("unknown");

    companion object {
        fun fromApi(raw: String?): BookingStatus = when (raw?.trim()?.lowercase()) {
            "pending", "awaiting_payment", "in_review" -> PENDING
            "confirmed", "paid", "approved" -> CONFIRMED
            "completed", "done", "finished" -> COMPLETED
            "rejected", "declined", "failed" -> REJECTED
            "cancelled", "canceled" -> CANCELLED
            "expired", "timed_out" -> EXPIRED
            else -> UNKNOWN
        }
    }
}

data class BookingRecord(
    val id: String,
    val bookingNumber: String,
    val status: BookingStatus,
    val statusLabel: String,
    val routeSummary: String,
    val travelDate: String,
    val departureTime: String,
    val carrierName: String,
    val totalAmount: Double,
    val currencyCode: String,
    val seatNumbers: List<String>,
    val passengerNames: List<String>,
    val serverMessage: String? = null,
    val ticketId: String? = null,
    val tripId: String? = null,
    val companyId: String? = null,
    val agentId: String? = null,
    val reviewSubmitted: Boolean = false,
)

data class CompanyRatingSummary(
    val id: String,
    val name: String,
    val logoUrl: String? = null,
    val coverImageUrl: String? = null,
    val busTypes: List<String> = emptyList(),
    val rating: Double? = null,
    val ratingCount: Int = 0,
    val completedTripsCount: Int = 0,
)

data class TripReviewResult(
    val id: String,
    val tripId: String?,
    val rating: Int,
    val companyRating: Int?,
    val agentRating: Int?,
    val recommendation: Boolean,
    val message: String,
)

data class TicketRecord(
    val id: String,
    val ticketNumber: String,
    val bookingId: String,
    val qrPayload: String?,
    val qrImageUrl: String?,
    val passengerName: String,
    val seatNumber: String,
    val routeSummary: String,
    val departureTime: String,
    val issuedAt: String,
)

data class AppNotification(
    val id: String,
    val title: String,
    val body: String,
    val createdAt: String,
    val isRead: Boolean,
    val type: String = "",
    val referenceType: String? = null,
    val referenceId: String? = null,
)

data class PendingBookingDraft(
    val searchQuery: TripSearchQuery,
    val selectedTrip: TripDetail? = null,
    val selectedSegment: TripSegment? = null,
    val selectedSeats: List<BusSeat> = emptyList(),
    val passengers: List<PassengerForm> = emptyList(),
    val returnDestinationRoute: String? = null,
)

data class RegisterDraft(
    val fullName: String = "",
    val phoneCountryCode: String = "+967",
    val phone: String = "",
    val countryId: String = "",
    val countryName: String = "",
    val cityId: String = "",
    val cityName: String = "",
    val email: String = "",
    val password: String = "",
    val confirmPassword: String = "",
)
