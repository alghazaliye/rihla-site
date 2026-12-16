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
    val emailVerified: Boolean = false,
    val phoneVerified: Boolean = false,
    val roles: List<String> = emptyList(),
    val permissions: List<String> = emptyList(),
    val companyId: String? = null,
    val agentId: String? = null,
)

data class CustomerSavedProfile(
    val fullNameAr: String = "",
    val fullNameEn: String = "",
    val gender: PassengerGender? = null,
    val phoneCountryCode: String = "+967",
    val phone: String = "",
    val passportNumber: String = "",
    val birthDate: String = "",
    val birthPlace: String = "",
    val passportIssueDate: String = "",
    val passportIssuePlace: String = "",
    val nationality: String = "",
)

data class UserSessionItem(
    val id: String,
    val deviceName: String,
    val ipAddress: String,
    val userAgent: String,
    val lastActiveAt: String,
    val createdAt: String,
    val isCurrent: Boolean,
)

data class UserActivityItem(
    val id: String,
    val action: String,
    val description: String,
    val ipAddress: String,
    val createdAt: String,
)

enum class OtpPurpose(val apiScope: String) {
    LOGIN("login"),
    REGISTRATION("registration"),
    PASSWORD_RECOVERY("password_recovery"),
    VERIFICATION("verification"),
}

data class OtpChannel(
    val id: String,
    val label: String,
    val enabled: Boolean = true,
)

data class OtpChallenge(
    val challengeId: String,
    val purpose: OtpPurpose,
    val maskedDestination: String,
    val channel: String,
    val resendAfterSeconds: Int,
    val codeMinLength: Int = 4,
    val codeMaxLength: Int = 8,
    val availableChannels: List<OtpChannel> = emptyList(),
    val expiresAt: String? = null,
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

data class CurrencyOption(
    val id: String,
    val code: String,
    val symbol: String,
    val name: String,
    val exchangeRate: Double = 1.0,
)

data class StationOption(
    val id: String,
    val name: String,
    val address: String = "",
    val cityId: String? = null,
    val cityName: String = "",
    val latitude: Double? = null,
    val longitude: Double? = null,
)

data class RouteSummary(
    val id: String,
    val name: String,
    val originCityName: String,
    val destinationCityName: String,
    val distanceKm: Double? = null,
    val estimatedMinutes: Int? = null,
    val stopsCount: Int = 0,
)

data class TripSearchQuery(
    val originCity: CityOption? = null,
    val destinationCity: CityOption? = null,
    val travelDate: String = "",
    val passengersCount: Int = 1,
    val busTypeFilter: String? = null,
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
    val galleryImages: List<String> = emptyList(),
    val companyId: String? = null,
    val busName: String? = null,
    val modelYear: Int? = null,
    val currencySymbol: String? = null,
    val rawCurrencyCode: String? = null,
    val pricePreviousAmount: Double? = null,
    val priceChangeType: String? = null,
    val companyRating: Double? = null,
    val companyRatingCount: Int = 0,
    val recommendationPercent: Int? = null,
    val routeName: String? = null,
    val companyPhone: String? = null,
)

data class TripStop(
    val id: String,
    val cityName: String,
    val stationName: String,
    val scheduledTime: String,
    val orderIndex: Int,
    val stationAddress: String? = null,
    val arrivalOffsetMinutes: Int? = null,
    val departureOffsetMinutes: Int? = null,
    val latitude: Double? = null,
    val longitude: Double? = null,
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
    val originOrder: Int? = null,
    val destinationOrder: Int? = null,
    val originStationAddress: String? = null,
    val destinationStationAddress: String? = null,
    val isDirect: Boolean = true,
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

enum class SeatLayoutType {
    AUTO,
    COACH_52,
    TWO_PLUS_TWO,
    TWO_PLUS_ONE,
    ONE_PLUS_TWO,
    ONE_PLUS_ONE,
    CUSTOM;

    companion object {
        fun fromApi(raw: String?): SeatLayoutType =
            when (raw?.trim()?.lowercase()?.replace("-", "_")?.replace(" ", "_")) {
                "52", "coach_52", "52_seats", "standard_52", "coach52" -> COACH_52
                "2+2", "2_2", "two_plus_two", "2x2" -> TWO_PLUS_TWO
                "2+1", "2_1", "two_plus_one", "2x1", "vip_2_1" -> TWO_PLUS_ONE
                "1+2", "1_2", "one_plus_two", "1x2" -> ONE_PLUS_TWO
                "1+1", "1_1", "one_plus_one", "1x1" -> ONE_PLUS_ONE
                "custom" -> CUSTOM
                else -> AUTO
            }
    }
}

enum class SeatNumberingMode {
    AUTO,
    SERPENTINE,
    CANONICAL_52,
    SEQUENTIAL,
    EXPLICIT;

    companion object {
        fun fromApi(raw: String?): SeatNumberingMode =
            when (raw?.trim()?.lowercase()?.replace("-", "_")) {
                "serpentine", "zigzag", "alternating" -> SERPENTINE
                "canonical_52", "coach_52", "standard_52" -> CANONICAL_52
                "sequential", "ltr", "linear" -> SEQUENTIAL
                "explicit", "fixed", "manual", "reference" -> EXPLICIT
                else -> AUTO
            }
    }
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
    val displayNumber: String = seatNumber,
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
    val totalCapacity: Int? = null,
    val layoutType: SeatLayoutType = SeatLayoutType.AUTO,
    val numberingMode: SeatNumberingMode = SeatNumberingMode.AUTO,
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
    val savedPassengerId: String? = null,
    val maskedPassportHint: String? = null,
    val nationalityCode: String = "",
    val nationalityName: String = "",
    val visaTypeId: String = "",
    val visaNumber: String = "",
    val passportImagePath: String? = null,
    val consentSave: Boolean = false,
    val dynamicFields: Map<String, String> = emptyMap(),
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
    val dynamicErrors: Map<String, String> = emptyMap(),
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
        ).any { it != null } || dynamicErrors.isNotEmpty()
}

data class BankAccountOption(
    val id: String,
    val bankName: String,
    val accountHolder: String,
    val accountNumber: String,
    val iban: String? = null,
    val branchName: String? = null,
    val notes: String? = null,
    val currencyCode: String? = null,
)

data class TaxSettings(
    val enabled: Boolean = false,
    val rate: Double = 0.0,
    val labelAr: String = "",
    val invoiceMode: String = "exclusive",
)

data class GatewayProviderOption(
    val code: String,
    val displayName: String,
    val description: String = "",
    val methods: List<String> = emptyList(),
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
    val taxSettings: TaxSettings? = null,
    val gatewayProviders: List<GatewayProviderOption> = emptyList(),
)

data class HostedPaymentAttempt(
    val id: String,
    val bookingId: String = "",
    val bookingNumber: String = "",
    val providerCode: String = "",
    val providerStatus: String = "",
    val state: String = "created",
    val checkoutUrl: String? = null,
    val amount: Double? = null,
    val currencyCode: String? = null,
    val expiresAt: String? = null,
    val createdAt: String? = null,
) {
    val isPaid: Boolean get() = state.equals("paid", ignoreCase = true)
    val isTerminalFailure: Boolean get() = state.lowercase() in setOf("failed", "expired", "refunded", "cancelled")
}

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
            "pending", "awaiting_payment", "in_review", "reserved" -> PENDING
            "confirmed", "paid", "approved" -> CONFIRMED
            "completed", "finished" -> COMPLETED
            "rejected", "declined", "failed" -> REJECTED
            "cancelled", "canceled" -> CANCELLED
            "expired" -> EXPIRED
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
    val paymentStatus: String? = null,
    val paymentChannel: String? = null,
    val paymentBankName: String? = null,
    val paymentBankAccount: String? = null,
    val paymentReferenceNumber: String? = null,
    val paymentReceiptImageUrl: String? = null,
    val reviewSubmitted: Boolean = false,
    val heldUntil: String? = null,
    val subtotalAmount: Double? = null,
    val taxAmount: Double? = null,
    val taxRate: Double? = null,
    val cancellationReason: String? = null,
    val tickets: List<TicketRecord> = emptyList(),
    val tripId: String? = null,
    val segmentId: String? = null,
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
    val status: String = "active",
    val amount: Double? = null,
    val companyName: String = "",
    val bookingNumber: String = "",
    val bookingStatus: String = "",
    val paymentStatus: String = "",
    val paymentChannel: String = "",
    val currencyCode: String = "",
    val gender: String? = null,
)

data class FeePolicy(
    val cancellationFeePercent: Double = 0.0,
    val cancellationFreeHours: Int = 24,
    val changeFeePercent: Double = 0.0,
    val notes: String = "",
)

data class BookingRequestRecord(
    val id: String,
    val bookingId: String,
    val bookingNumber: String = "",
    val requestType: String,
    val status: String,
    val reason: String = "",
    val feeAmount: Double? = null,
    val refundAmount: Double? = null,
    val createdAt: String = "",
    val adminNotes: String? = null,
)

data class CmsPageSummary(
    val slug: String,
    val title: String,
    val excerpt: String = "",
)

data class CmsPageDetail(
    val slug: String,
    val title: String,
    val content: String,
    val updatedAt: String = "",
)

data class ContactChannelOption(
    val id: String,
    val type: String,
    val label: String,
    val value: String,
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
    val username: String = "",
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
