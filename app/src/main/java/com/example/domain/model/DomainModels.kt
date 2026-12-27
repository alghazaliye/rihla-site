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

    fun localizedLabel(isArabic: Boolean): String = when (this) {
        PENDING -> if (isArabic) "قيد الانتظار" else "Pending"
        CONFIRMED -> if (isArabic) "مؤكد" else "Confirmed"
        COMPLETED -> if (isArabic) "مكتمل" else "Completed"
        REJECTED -> if (isArabic) "مرفوض" else "Rejected"
        CANCELLED -> if (isArabic) "ملغي" else "Cancelled"
        EXPIRED -> if (isArabic) "منتهي الصلاحية" else "Expired"
        UNKNOWN -> if (isArabic) "غير معروف" else "Unknown"
    }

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

object BookingFormatters {
    private val knownRawTokens = setOf(
        "pending", "awaiting_payment", "awaiting payment", "in_review", "in review",
        "pending_review", "pending review", "reserved", "confirmed", "paid", "approved",
        "completed", "finished", "rejected", "declined", "failed", "cancelled", "canceled",
        "expired", "unknown", "active", "unpaid",
    )

    private fun containsArabic(text: String): Boolean = text.any { it in '\u0600'..'\u06FF' }

    fun bookingStatusLabel(status: BookingStatus, rawLabel: String?, isArabic: Boolean): String {
        val trimmed = rawLabel?.trim().orEmpty()
        val lower = trimmed.lowercase()
        if (isArabic) {
            if (trimmed.isBlank()) return status.localizedLabel(true)
            if (lower in knownRawTokens || trimmed.equals(status.apiValue, ignoreCase = true)) {
                return status.localizedLabel(true)
            }
            if (containsArabic(trimmed)) return trimmed
            val mappedFromLabel = BookingStatus.fromApi(trimmed)
            if (mappedFromLabel != BookingStatus.UNKNOWN) return mappedFromLabel.localizedLabel(true)
            return if (status != BookingStatus.UNKNOWN) status.localizedLabel(true) else trimmed
        } else {
            if (trimmed.isBlank()) return status.localizedLabel(false)
            if (containsArabic(trimmed) || lower in knownRawTokens || trimmed.equals(status.apiValue, ignoreCase = true)) {
                return status.localizedLabel(false)
            }
            return trimmed.replace('_', ' ').replaceFirstChar { it.uppercase() }
        }
    }

    fun paymentStatusLabel(raw: String?, isArabic: Boolean): String {
        val trimmed = raw?.trim().orEmpty()
        if (trimmed.isBlank()) return ""
        return when (trimmed.lowercase()) {
            "paid", "completed", "confirmed", "succeeded", "settled" ->
                if (isArabic) "مدفوع" else "Paid"
            "pending", "awaiting_payment", "unpaid", "in_review", "review", "processing", "created", "initiated", "pending_review" ->
                if (isArabic) "بانتظار الدفع" else "Pending Payment"
            "partially_paid", "partial" ->
                if (isArabic) "مدفوع جزئيًا" else "Partially Paid"
            "refunded" ->
                if (isArabic) "مسترد" else "Refunded"
            "partially_refunded" ->
                if (isArabic) "مسترد جزئيًا" else "Partially Refunded"
            "failed", "declined", "error" ->
                if (isArabic) "فشل الدفع" else "Payment Failed"
            "expired" ->
                if (isArabic) "منتهي الصلاحية" else "Expired"
            "cancelled", "canceled" ->
                if (isArabic) "ملغي" else "Cancelled"
            else -> if (containsArabic(trimmed)) trimmed else trimmed.replace('_', ' ')
        }
    }

    fun paymentChannelLabel(raw: String?, isArabic: Boolean): String {
        val trimmed = raw?.trim().orEmpty()
        if (trimmed.isBlank()) return ""
        return when (trimmed.lowercase()) {
            "bank_transfer", "bank", "transfer" ->
                if (isArabic) "تحويل بنكي" else "Bank Transfer"
            "gateway", "online", "card", "moyasar", "mada", "apple_pay", "hosted" ->
                if (isArabic) "بوابة الدفع الإلكتروني" else "Online Payment"
            "company", "cash", "office", "counter" ->
                if (isArabic) "الدفع لدى الشركة" else "Pay at Company"
            "agent", "wallet" ->
                if (isArabic) "عبر الوكيل" else "Via Agent"
            else -> if (containsArabic(trimmed)) trimmed else trimmed.replace('_', ' ')
        }
    }

    fun ticketStatusLabel(raw: String?, isArabic: Boolean): String {
        val trimmed = raw?.trim().orEmpty()
        if (trimmed.isBlank()) return if (isArabic) "غير معروفة" else "Unknown"
        return when (trimmed.lowercase()) {
            "active", "issued", "valid", "confirmed" ->
                if (isArabic) "فعّالة" else "Active"
            "used", "checked_in", "boarded", "completed" ->
                if (isArabic) "مستخدمة" else "Used"
            "cancelled", "canceled" ->
                if (isArabic) "ملغاة" else "Cancelled"
            "void", "voided", "revoked" ->
                if (isArabic) "لاغية" else "Void"
            "expired" ->
                if (isArabic) "منتهية" else "Expired"
            "pending" ->
                if (isArabic) "قيد الانتظار" else "Pending"
            "refunded" ->
                if (isArabic) "مستردة" else "Refunded"
            else -> if (containsArabic(trimmed)) trimmed else trimmed.replace('_', ' ')
        }
    }

    fun bookingRequestTypeLabel(raw: String?, isArabic: Boolean): String {
        val trimmed = raw?.trim().orEmpty()
        if (trimmed.isBlank()) return if (isArabic) "طلب" else "Request"
        return when (trimmed.lowercase()) {
            "cancel", "cancellation" ->
                if (isArabic) "طلب إلغاء" else "Cancellation"
            "modify", "modification", "change", "reschedule" ->
                if (isArabic) "طلب تعديل" else "Modification"
            "route_change" ->
                if (isArabic) "طلب تغيير المسار" else "Route Change"
            "seat_change" ->
                if (isArabic) "طلب تغيير المقعد" else "Seat Change"
            "passenger_update", "name_change" ->
                if (isArabic) "تعديل بيانات المسافر" else "Passenger Update"
            else -> if (containsArabic(trimmed)) trimmed else trimmed.replace('_', ' ')
        }
    }

    fun bookingRequestStatusLabel(raw: String?, isArabic: Boolean): String {
        val trimmed = raw?.trim().orEmpty()
        if (trimmed.isBlank()) return if (isArabic) "قيد المتابعة" else "Open"
        return when (trimmed.lowercase()) {
            "new", "open", "pending", "submitted" ->
                if (isArabic) "جديد" else "New"
            "under_review", "in_review", "reviewing", "processing" ->
                if (isArabic) "قيد المراجعة" else "Under Review"
            "approved", "accepted" ->
                if (isArabic) "تمت الموافقة" else "Approved"
            "rejected", "declined", "denied" ->
                if (isArabic) "مرفوض" else "Rejected"
            "executed", "completed", "done" ->
                if (isArabic) "تم التنفيذ" else "Executed"
            "cancelled", "canceled" ->
                if (isArabic) "ملغي" else "Cancelled"
            else -> if (containsArabic(trimmed)) trimmed else trimmed.replace('_', ' ')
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
) {
    fun displayStatusLabel(isArabic: Boolean): String =
        BookingFormatters.bookingStatusLabel(status, statusLabel, isArabic)
}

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
