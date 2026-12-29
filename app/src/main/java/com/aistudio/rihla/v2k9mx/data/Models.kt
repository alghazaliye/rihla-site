package com.aistudio.rihla.v2k9mx.data

sealed interface ApiResult<out T> {
    data class Success<T>(val data: T) : ApiResult<T>
    data class Failure(
        val message: String,
        val code: String = "",
        val httpStatus: Int = 0
    ) : ApiResult<Nothing>
}

data class BannerItem(
    val id: String,
    val title: String,
    val subtitle: String,
    val ctaText: String,
    val imageUrl: String?,
    val sortOrder: Int = 0
)

data class CityItem(
    val id: String,
    val nameAr: String,
    val nameEn: String,
    val countryId: String
) {
    val displayName: String get() = nameAr.ifBlank { nameEn }
}

data class CompanyItem(
    val id: String,
    val name: String,
    val logoUrl: String?,
    val busTypes: List<String> = emptyList()
)

data class TripItem(
    val id: String,
    val segmentId: String = "",
    val companyName: String,
    val companyLogoUrl: String?,
    val originCity: String,
    val destinationCity: String,
    val departureTime: String,
    val arrivalTime: String,
    val travelDate: String,
    val attendanceTime: String = "",
    val durationText: String = "",
    val tripNumber: String = "",
    val busType: String,
    val busName: String = "",
    val modelYear: String = "",
    val routeType: String = "",
    val journeyType: String = "",
    val tripType: String = "",
    val priceAmount: Double = 0.0,
    val currency: String = "SAR",
    val pricePreviousAmount: Double? = null,
    val priceChangeType: String = "",
    val availableSeats: Int = 0,
    val totalSeats: Int = 0,
    val rating: Double? = null,
    val ratingCount: Int = 0,
    val recommendationPercent: Int = 0,
    val galleryImages: List<String> = emptyList()
)

data class BusSeat(
    val id: String,
    val seatNumber: String,
    val row: Int,
    val column: Int,
    val status: String, // available, reserved, unavailable
    val type: String,   // standard, vip, ladies, accessible, driver, aisle, door, empty
    val occupantGender: String = "",
    val priceAmount: Double? = null
) {
    val isSelectable: Boolean
        get() = status == "available" &&
            type !in setOf("driver", "aisle", "door", "empty")
}

data class SeatMapData(
    val tripId: String,
    val segmentId: String,
    val columns: Int = 4,
    val currencyCode: String = "SAR",
    val seats: List<BusSeat> = emptyList()
)

data class PassengerDraft(
    val seatId: String,
    val seatNumber: String,
    val fullNameAr: String = "",
    val gender: String = "male",
    val phoneCountryCode: String = "+967",
    val phone: String = "",
    val passportNumber: String = "",
    val birthDate: String = "",
    val nationalityCode: String = "YE",
    val consentSave: Boolean = false
)

data class BankAccountOption(
    val id: String,
    val bankName: String,
    val accountHolder: String,
    val accountNumber: String,
    val iban: String = ""
)

data class PaymentChannelOption(
    val code: String,
    val name: String,
    val requiresReceiptUpload: Boolean = false,
    val requiresTransferReference: Boolean = false,
    val bankAccounts: List<BankAccountOption> = emptyList()
)

data class BookingItem(
    val id: String,
    val bookingCode: String,
    val status: String,
    val paymentStatus: String = "",
    val paymentChannel: String = "",
    val originCity: String,
    val destinationCity: String,
    val travelDate: String,
    val departureTime: String,
    val companyName: String,
    val totalAmount: String,
    val currency: String,
    val passengersCount: Int
)

data class TicketItem(
    val id: String,
    val ticketCode: String,
    val status: String,
    val passengerName: String,
    val seatNumber: String,
    val originCity: String,
    val destinationCity: String,
    val travelDate: String,
    val departureTime: String,
    val companyName: String,
    val qrToken: String = ""
)

data class ContactChannel(
    val id: String,
    val label: String,
    val value: String,
    val type: String
)

data class CmsPageItem(
    val slug: String,
    val title: String,
    val excerpt: String,
    val content: String
)

data class UserProfile(
    val id: String,
    val fullName: String,
    val email: String,
    val phone: String,
    val avatarUrl: String?,
    val emailVerified: Boolean,
    val phoneVerified: Boolean
)

data class LoginMethodsConfig(
    val emailLoginEnabled: Boolean = true,
    val phoneLoginEnabled: Boolean = true,
    val googleLoginEnabled: Boolean = false,
    val emailRegisterEnabled: Boolean = true,
    val phoneRegisterEnabled: Boolean = true,
    val googleRegisterEnabled: Boolean = false,
    val emailOtpEnabled: Boolean = true,
    val phoneOtpEnabled: Boolean = true
) {
    val orderedRegisterMethods: List<String>
        get() = buildList {
            if (googleRegisterEnabled) add("google")
            if (emailRegisterEnabled) add("email")
            if (phoneRegisterEnabled) add("phone")
        }
}

data class RegistrationSettings(
    val minLength: Int = 8,
    val policyCode: String = "normal",
    val policyDescription: String = "8 أحرف على الأقل"
)

data class PhoneCountry(
    val code: String,
    val dialCode: String,
    val nameAr: String,
    val nameEn: String,
    val flag: String
) {
    val displayLabel: String get() = "$flag $nameAr ($dialCode)"
}

data class OtpChallenge(
    val challengeId: String,
    val purpose: String,
    val destinationMasked: String,
    val channel: String,
    val expiresInSeconds: Int = 300,
    val otpSkipped: Boolean = false
)

sealed interface LoginOutcome {
    data class Authenticated(val user: UserProfile) : LoginOutcome
    data class OtpRequired(val challenge: OtpChallenge) : LoginOutcome
}

data class NotificationItem(
    val id: String,
    val title: String,
    val message: String,
    val isRead: Boolean,
    val createdAt: String
)

fun normalizeE164Phone(dialCode: String, rawLocal: String): String {
    val cleanDial = dialCode.filter { it.isDigit() }
    var digits = rawLocal.trim().filter { it.isDigit() }
    if (digits.startsWith("00$cleanDial")) {
        digits = digits.removePrefix("00$cleanDial")
    } else if (cleanDial.isNotEmpty() && digits.startsWith(cleanDial) && digits.length > cleanDial.length + 5) {
        digits = digits.removePrefix(cleanDial)
    }
    digits = digits.trimStart('0')
    return if (cleanDial.isEmpty() || digits.isEmpty()) "" else "+$cleanDial$digits"
}

fun validatePasswordPolicy(password: String, settings: RegistrationSettings): String? {
    val effectiveMin = when (settings.policyCode) {
        "optional" -> 0
        "numeric" -> maxOf(settings.minLength, 4)
        else -> maxOf(settings.minLength, 6)
    }
    if (password.isEmpty() && settings.policyCode == "optional") return null
    if (password.length < effectiveMin) {
        return "كلمة المرور يجب أن تتكون من $effectiveMin خانات على الأقل."
    }
    return when (settings.policyCode) {
        "numeric" -> if (!password.all { it.isDigit() }) "يجب أن تتكون كلمة المرور من أرقام فقط." else null
        "medium" -> if (!password.any { it.isLetter() } || !password.any { it.isDigit() }) {
            "يجب أن تحتوي كلمة المرور على حروف وأرقام."
        } else null
        "complex" -> if (!password.any { it.isUpperCase() } ||
            !password.any { it.isLowerCase() } ||
            !password.any { it.isDigit() } ||
            !password.any { !it.isLetterOrDigit() }
        ) {
            "يجب أن تحتوي على حرف كبير وصغير ورقم ورمز."
        } else null
        else -> null
    }
}

fun busTypeDisplayLabel(raw: String): String {
    val clean = raw.trim()
    return when (clean.lowercase(java.util.Locale.US)) {
        "vip", "tourist", "tourism", "سياحي" -> "سياحي"
        "standard", "normal", "regular", "economy", "اقتصادي" -> "اقتصادي"
        else -> clean
    }
}

val DefaultPhoneCountries = listOf(
    PhoneCountry("YE", "+967", "اليمن", "Yemen", "🇾🇪"),
    PhoneCountry("SA", "+966", "السعودية", "Saudi Arabia", "🇸🇦"),
    PhoneCountry("AE", "+971", "الإمارات", "UAE", "🇦🇪"),
    PhoneCountry("OM", "+968", "عُمان", "Oman", "🇴🇲"),
    PhoneCountry("EG", "+20", "مصر", "Egypt", "🇪🇬"),
    PhoneCountry("JO", "+962", "الأردن", "Jordan", "🇯🇴"),
    PhoneCountry("KW", "+965", "الكويت", "Kuwait", "🇰🇼"),
    PhoneCountry("QA", "+974", "قطر", "Qatar", "🇶🇦"),
    PhoneCountry("BH", "+973", "البحرين", "Bahrain", "🇧🇭"),
    PhoneCountry("SD", "+249", "السودان", "Sudan", "🇸🇩")
)
