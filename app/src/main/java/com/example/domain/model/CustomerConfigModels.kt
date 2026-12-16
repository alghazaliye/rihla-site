package com.example.domain.model

data class TrustedDevicePolicy(
    val trustedDevicesEnabled: Boolean = false,
    val trustDays: Int = 30,
    val sessionDays: Int = 30,
    val requireOtpNewDevice: Boolean = false,
    val reverifyOnSecurityEvent: Boolean = false,
)

data class AppStatusInfo(
    val maintenanceMode: Boolean = false,
    val maintenanceMessage: String = "",
    val appName: String = "",
    val serverTimeUtc: String = "",
    val trustedDevicePolicy: TrustedDevicePolicy = TrustedDevicePolicy(),
)

enum class AppUpdateType(val apiValue: String) {
    NONE("none"),
    OPTIONAL("optional"),
    FORCED("forced");

    companion object {
        fun fromApi(raw: String?): AppUpdateType = when (raw?.trim()?.lowercase()) {
            "forced", "force", "required" -> FORCED
            "optional", "soft" -> OPTIONAL
            else -> NONE
        }
    }
}

data class AppVersionInfo(
    val updateType: AppUpdateType = AppUpdateType.NONE,
    val latestVersion: String = "",
    val minSupportedVersion: String = "",
    val updateMessage: String = "",
    val updateUrl: String? = null,
    val forceUpdate: Boolean = false,
) {
    val isForced: Boolean get() = forceUpdate || updateType == AppUpdateType.FORCED
    val isOptional: Boolean get() = !isForced && updateType == AppUpdateType.OPTIONAL
}

data class AndroidAppSettings(
    val appName: String = "",
    val logoUrl: String? = null,
    val splashLogoUrl: String? = null,
    val splashImageUrl: String? = null,
    val primaryColorHex: String? = null,
    val secondaryColorHex: String? = null,
    val backgroundColorHex: String? = null,
    val introText: String = "",
    val apiVersion: String = "",
    val connectTimeoutSeconds: Int = 20,
    val responseTimeoutSeconds: Int = 30,
    val maintenanceMode: Boolean = false,
    val maintenanceMessage: String = "",
)

data class AppSectionItem(
    val id: String,
    val sectionKey: String,
    val titleAr: String,
    val titleEn: String,
    val descriptionAr: String = "",
    val descriptionEn: String = "",
    val icon: String = "",
    val imageUrl: String? = null,
    val isVisible: Boolean = true,
    val showOnHome: Boolean = true,
    val showInNav: Boolean = true,
    val requiresLogin: Boolean = false,
    val sortOrder: Int = 0,
) {
    fun localizedTitle(isArabic: Boolean): String =
        if (isArabic) titleAr.ifBlank { titleEn } else titleEn.ifBlank { titleAr }

    fun localizedDescription(isArabic: Boolean): String =
        if (isArabic) descriptionAr.ifBlank { descriptionEn } else descriptionEn.ifBlank { descriptionAr }
}

enum class HomeElementType(val apiValue: String) {
    BANNER("banner"),
    TEXT("text"),
    QUICK_LINK("quick_link");

    companion object {
        fun fromApi(raw: String?): HomeElementType = when (raw?.trim()?.lowercase()) {
            "banner" -> BANNER
            "quick_link", "quicklink", "link" -> QUICK_LINK
            else -> TEXT
        }
    }
}

data class HomeBannerElement(
    val id: String,
    val elementType: HomeElementType,
    val titleAr: String = "",
    val titleEn: String = "",
    val bodyAr: String = "",
    val bodyEn: String = "",
    val imageUrl: String? = null,
    val linkUrl: String? = null,
    val linkTarget: String? = null,
    val isVisible: Boolean = true,
    val sortOrder: Int = 0,
) {
    fun localizedTitle(isArabic: Boolean): String =
        if (isArabic) titleAr.ifBlank { titleEn } else titleEn.ifBlank { titleAr }

    fun localizedBody(isArabic: Boolean): String =
        if (isArabic) bodyAr.ifBlank { bodyEn } else bodyEn.ifBlank { bodyAr }
}

data class RegistrationSettings(
    val emailVisible: Boolean = true,
    val emailRequired: Boolean = true,
    val phoneVisible: Boolean = true,
    val phoneRequired: Boolean = true,
    val fullNameRequired: Boolean = true,
    val usernameEnabled: Boolean = false,
    val passwordMinLength: Int = 8,
    val passwordPolicyCode: String = "",
    val passwordPolicyLabel: String = "",
    val passwordPolicyDescription: String = "",
    val isPolicyLoadedFromServer: Boolean = false,
) {
    fun effectivePolicyCode(): String =
        passwordPolicyCode.trim().lowercase()

    fun effectiveMinLength(): Int {
        val code = effectivePolicyCode()
        return when {
            code == "optional" -> 0
            code == "numeric" -> passwordMinLength.coerceAtLeast(0)
            passwordMinLength > 0 -> passwordMinLength
            code == "normal" -> 8
            code == "medium" -> 10
            code == "complex" -> 12
            else -> passwordMinLength.coerceAtLeast(0)
        }
    }

    fun resolvedPasswordPolicyDescription(isArabic: Boolean): String {
        val serverDesc = passwordPolicyDescription.trim()
        if (isArabic && serverDesc.isNotEmpty()) return serverDesc
        val code = effectivePolicyCode()
        val min = effectiveMinLength()
        return when (code) {
            "optional" -> if (isArabic) {
                "أي كلمة مرور تُقبل: حروف أو أرقام أو رموز أو مزيج بينها، وبدون حد أدنى للطول."
            } else {
                "Any non-empty password is accepted (letters, numbers, or symbols) with no minimum length."
            }
            "numeric" -> if (min > 0) {
                if (isArabic) "أرقام فقط، بطول $min خانات على الأقل." else "Digits only, at least $min digits."
            } else {
                if (isArabic) "أرقام فقط بأي عدد من الخانات." else "Digits only, any length."
            }
            "normal" -> if (isArabic) {
                "$min أحرف على الأقل."
            } else {
                "At least $min characters."
            }
            "complex" -> if (isArabic) {
                "$min حرفًا على الأقل مع حرف كبير وصغير ورقم ورمز."
            } else {
                "At least $min characters with uppercase, lowercase, number, and symbol."
            }
            "medium" -> if (isArabic) {
                "$min أحرف على الأقل مع حروف وأرقام."
            } else {
                "At least $min characters including letters and numbers."
            }
            else -> {
                if (!isPolicyLoadedFromServer) {
                    if (isArabic) "أدخل الرمز السري المعتمد لحسابك." else "Enter your account password."
                } else if (min > 0) {
                    if (isArabic) "$min أحرف على الأقل." else "At least $min characters."
                } else {
                    if (isArabic) "أدخل الرمز السري." else "Enter password."
                }
            }
        }
    }
}

enum class CanonicalPassengerField {
    FULL_NAME_AR,
    GENDER,
    PHONE_COUNTRY_CODE,
    PHONE,
    PASSPORT_NUMBER,
    BIRTH_DATE,
    BIRTH_PLACE,
    PASSPORT_ISSUE_DATE,
    PASSPORT_ISSUE_PLACE,
    NATIONALITY,
    VISA_TYPE,
    VISA_NUMBER,
    PASSPORT_IMAGE,
    CONSENT_SAVE,
    CUSTOM,
}

object PassengerFieldSchema {
    fun resolveCanonical(def: PassengerFieldDef): CanonicalPassengerField {
        val candidates = listOfNotNull(
            def.fieldKey.trim().lowercase().takeIf { it.isNotEmpty() },
            def.column?.trim()?.lowercase()?.takeIf { it.isNotEmpty() },
        )
        for (raw in candidates) {
            when (raw) {
                "full_name_ar", "full_name", "name_ar", "name", "passenger_name" -> return CanonicalPassengerField.FULL_NAME_AR
                "gender", "sex" -> return CanonicalPassengerField.GENDER
                "phone_country_code", "country_code", "dial_code" -> return CanonicalPassengerField.PHONE_COUNTRY_CODE
                "phone", "mobile", "phone_number" -> return CanonicalPassengerField.PHONE
                "passport_number", "passport_no", "passport" -> return CanonicalPassengerField.PASSPORT_NUMBER
                "birth_date", "dob", "date_of_birth" -> return CanonicalPassengerField.BIRTH_DATE
                "birth_place", "place_of_birth", "birth_city" -> return CanonicalPassengerField.BIRTH_PLACE
                "passport_issue_date", "issue_date" -> return CanonicalPassengerField.PASSPORT_ISSUE_DATE
                "passport_issue_place", "issue_place" -> return CanonicalPassengerField.PASSPORT_ISSUE_PLACE
                "nationality", "nationality_code", "nationality_country_id", "country_id" -> return CanonicalPassengerField.NATIONALITY
                "visa_type", "visa_type_id" -> return CanonicalPassengerField.VISA_TYPE
                "visa_number", "visa_no" -> return CanonicalPassengerField.VISA_NUMBER
                "passport_image", "passport_image_path", "passport_doc", "passport_file" -> return CanonicalPassengerField.PASSPORT_IMAGE
                "consent_save", "save_passenger" -> return CanonicalPassengerField.CONSENT_SAVE
            }
        }
        return CanonicalPassengerField.CUSTOM
    }

    fun deduplicationKey(def: PassengerFieldDef): String {
        val canonical = resolveCanonical(def)
        return if (canonical == CanonicalPassengerField.CUSTOM) {
            "custom:${def.fieldKey.trim().lowercase()}"
        } else {
            "canonical:${canonical.name}"
        }
    }

    fun activeAppFields(fields: List<PassengerFieldDef>): List<PassengerFieldDef> {
        val seen = HashSet<String>(fields.size)
        return fields
            .filter { it.isActive && it.showOnApp }
            .sortedWith(compareBy<PassengerFieldDef>({ it.sortOrder }, { it.id }))
            .filter { def -> seen.add(deduplicationKey(def)) }
    }

    fun isExplicitlyDisabled(fields: List<PassengerFieldDef>, canonical: CanonicalPassengerField): Boolean =
        fields.any { resolveCanonical(it) == canonical && (!it.isActive || !it.showOnApp) }
}

enum class PassengerFieldType(val apiValue: String) {
    TEXT("text"),
    NUMBER("number"),
    DATE("date"),
    SELECT("select"),
    MULTISELECT("multiselect"),
    PASSPORT_NUMBER("passport_number"),
    VISA_NUMBER("visa_number"),
    PHONE("phone"),
    EMAIL("email"),
    FILE("file"),
    IMAGE("image");

    companion object {
        fun fromApi(raw: String?): PassengerFieldType = when (raw?.trim()?.lowercase()) {
            "number", "int", "integer", "decimal" -> NUMBER
            "date" -> DATE
            "select", "dropdown" -> SELECT
            "multiselect", "multi_select" -> MULTISELECT
            "passport_number", "passport" -> PASSPORT_NUMBER
            "visa_number", "visa" -> VISA_NUMBER
            "phone", "tel" -> PHONE
            "email" -> EMAIL
            "file" -> FILE
            "image" -> IMAGE
            else -> TEXT
        }
    }
}

data class PassengerFieldOption(
    val value: String,
    val labelAr: String,
    val labelEn: String = "",
) {
    fun localizedLabel(isArabic: Boolean): String =
        if (isArabic) labelAr.ifBlank { labelEn.ifBlank { value } }
        else labelEn.ifBlank { labelAr.ifBlank { value } }
}

data class PassengerFieldDef(
    val id: String,
    val fieldKey: String,
    val nameAr: String,
    val nameEn: String = "",
    val descriptionAr: String = "",
    val descriptionEn: String = "",
    val fieldType: PassengerFieldType = PassengerFieldType.TEXT,
    val isActive: Boolean = true,
    val isRequired: Boolean = false,
    val minLength: Int? = null,
    val maxLength: Int? = null,
    val minValue: Double? = null,
    val maxValue: Double? = null,
    val inputPattern: String? = null,
    val errorMessageAr: String = "",
    val errorMessageEn: String = "",
    val defaultValue: String = "",
    val allowedChars: String? = null,
    val allowedLanguages: String? = null,
    val showOnSite: Boolean = true,
    val showOnApp: Boolean = true,
    val dependsOnNationality: String? = null,
    val dependsOnVisaTypeId: String? = null,
    val sortOrder: Int = 0,
    val options: List<PassengerFieldOption> = emptyList(),
    val column: String? = null,
) {
    fun localizedName(isArabic: Boolean): String =
        if (isArabic) nameAr.ifBlank { nameEn.ifBlank { fieldKey } }
        else nameEn.ifBlank { nameAr.ifBlank { fieldKey } }

    fun localizedDescription(isArabic: Boolean): String =
        if (isArabic) descriptionAr.ifBlank { descriptionEn }
        else descriptionEn.ifBlank { descriptionAr }

    fun localizedError(isArabic: Boolean): String? =
        if (isArabic) errorMessageAr.takeIf { it.isNotBlank() } ?: errorMessageEn.takeIf { it.isNotBlank() }
        else errorMessageEn.takeIf { it.isNotBlank() } ?: errorMessageAr.takeIf { it.isNotBlank() }
}

data class VisaTypeOption(
    val id: String,
    val code: String = "",
    val nameAr: String,
    val nameEn: String = "",
    val requiresVisaNumber: Boolean = false,
    val isResident: Boolean = false,
) {
    fun localizedName(isArabic: Boolean): String =
        if (isArabic) nameAr.ifBlank { nameEn.ifBlank { code } }
        else nameEn.ifBlank { nameAr.ifBlank { code } }
}

data class PassportRule(
    val countryCode: String = "",
    val isEnabled: Boolean = true,
    val minLength: Int = 5,
    val maxLength: Int = 20,
    val allowedChars: String? = null,
    val regex: String? = null,
    val errorMessageAr: String = "",
    val errorMessageEn: String = "",
)

data class PassportRulesConfig(
    val general: PassportRule = PassportRule(),
    val byCountry: List<PassportRule> = emptyList(),
) {
    fun ruleForNationality(nationalityCode: String?): PassportRule {
        val code = nationalityCode?.trim()?.uppercase().orEmpty()
        if (code.isNotEmpty()) {
            val matched = byCountry.firstOrNull {
                it.isEnabled && it.countryCode.trim().equals(code, ignoreCase = true)
            }
            if (matched != null) return matched
        }
        return general
    }
}

data class TicketTemplate(
    val titleAr: String = "",
    val titleEn: String = "",
    val subtitleAr: String = "",
    val headerText: String = "",
    val footerText: String = "",
    val showQr: Boolean = true,
    val showPassengerName: Boolean = true,
    val showSeatNumber: Boolean = true,
    val showCompanyName: Boolean = true,
    val showBookingNumber: Boolean = true,
    val showPrice: Boolean = true,
    val showPaymentStatus: Boolean = true,
    val visibleFields: List<String> = emptyList(),
)

data class TimezoneOption(
    val id: String,
    val name: String,
    val offsetNow: String = "",
)

data class UserTimezoneInfo(
    val timezone: String = "Asia/Riyadh",
    val source: String = "account",
    val utcNow: String = "",
)

data class SavedPassenger(
    val id: String,
    val customerId: String = "",
    val nationalityCountryId: String? = null,
    val nationalityName: String = "",
    val nationalityCode: String = "",
    val fullNameAr: String,
    val gender: PassengerGender? = null,
    val phoneCountryCode: String = "+967",
    val phone: String = "",
    val birthDate: String = "",
    val birthPlace: String = "",
    val passportIssueDate: String = "",
    val passportIssuePlace: String = "",
    val visaTypeId: String? = null,
    val visaTypeName: String = "",
    val visaNumber: String = "",
    val passportNumberMasked: String = "",
    val hasPassportImage: Boolean = false,
    val passportImageUrl: String? = null,
    val consentSave: Boolean = true,
    val isSaved: Boolean = true,
    val isActive: Boolean = true,
    val dynamicFields: Map<String, String> = emptyMap(),
)

data class SavedPassengerUpsert(
    val fullNameAr: String,
    val gender: PassengerGender,
    val phoneCountryCode: String,
    val phone: String,
    val passportNumber: String? = null,
    val birthDate: String = "",
    val birthPlace: String = "",
    val passportIssueDate: String = "",
    val passportIssuePlace: String = "",
    val nationalityCode: String = "",
    val visaTypeId: String = "",
    val visaNumber: String = "",
    val passportImagePath: String? = null,
    val consentSave: Boolean = true,
    val dynamicFields: Map<String, String> = emptyMap(),
)

data class PassportDocument(
    val path: String,
    val mimeType: String = "",
    val sizeBytes: Long = 0L,
)

data class TrustedDeviceStatus(
    val deviceIdentifier: String,
    val known: Boolean = false,
    val trusted: Boolean = false,
    val blocked: Boolean = false,
    val trustExpiresAt: String? = null,
    val requiresOtp: Boolean = false,
    val policy: TrustedDevicePolicy = TrustedDevicePolicy(),
)

data class TrustedDeviceTrustResult(
    val deviceIdentifier: String,
    val trustToken: String = "",
    val trustExpiresAt: String? = null,
)

data class TrustedDeviceItem(
    val id: String,
    val deviceIdentifier: String,
    val deviceName: String = "",
    val deviceType: String = "",
    val platform: String = "",
    val operatingSystem: String = "",
    val browser: String = "",
    val lastIpAddress: String = "",
    val isTrusted: Boolean = false,
    val trustedAt: String? = null,
    val trustExpiresAt: String? = null,
    val unlimitedTrust: Boolean = false,
    val blocked: Boolean = false,
    val lastOtpVerifiedAt: String? = null,
    val lastSeenAt: String? = null,
    val createdAt: String? = null,
    val expired: Boolean = false,
)

data class ErrorReportResult(
    val id: String = "",
    val status: String = "new",
    val receivedAt: String = "",
)
