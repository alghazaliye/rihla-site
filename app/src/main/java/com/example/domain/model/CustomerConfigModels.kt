package com.example.domain.model

data class TrustedDevicePolicy(
    val trustedDevicesEnabled: Boolean = false,
    val trustDays: Int = 30,
    val sessionDays: Int = 30,
    val requireOtpNewDevice: Boolean = false,
    val reverifyOnSecurityEvent: Boolean = false,
)

data class AppStatusInfo(
    val configRevision: Long = 0L,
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
    val latestBuildNumber: Int = 0,
    val minSupportedVersion: String = "",
    val minBuildNumber: Int = 0,
    val updateMessage: String = "",
    val updateUrl: String? = null,
    val apkSha256: String = "",
    val apkSignerSha256: String = "",
    val releaseNotes: String = "",
    val publishedAt: String? = null,
    val isDisabled: Boolean = false,
    val forceUpdate: Boolean = false,
) {
    val isForced: Boolean get() = !isDisabled && (forceUpdate || updateType == AppUpdateType.FORCED)
    val isOptional: Boolean get() = !isDisabled && !isForced && updateType == AppUpdateType.OPTIONAL
}

data class AndroidAppSettings(
    val configRevision: Long = 0L,
    val lastConfigUpdatedAt: String = "",
    val appName: String = "",
    val appDescription: String = "",
    val logoUrl: String? = null,
    val splashLogoUrl: String? = null,
    val splashImageUrl: String? = null,
    val primaryColorHex: String? = null,
    val secondaryColorHex: String? = null,
    val backgroundColorHex: String? = null,
    val darkModePolicy: String = "user_choice",
    val fontFamily: String = "default",
    val forceDirection: String = "auto",
    val introText: String = "",
    val supportEmail: String = "",
    val supportPhone: String = "",
    val privacyUrl: String? = null,
    val termsUrl: String? = null,
    val playStoreUrl: String? = null,
    val defaultLanguage: String = "ar",
    val allowGuestBrowsing: Boolean = true,
    val pushNotificationsEnabled: Boolean = true,
    val showSupportContact: Boolean = true,
    val priceShowFees: Boolean = true,
    val priceShowDiscounts: Boolean = true,
    val priceShowTaxes: Boolean = false,
    val seatMapStyle: String = "compact",
    val seatMapTemplate: String = "mobile_compact",
    val seatMapOrientation: String = "portrait",
    val seatMapShowLegend: Boolean = true,
    val seatMapShowPrices: Boolean = true,
    val seatMapShowGender: Boolean = true,
    val seatMapShowVehicleShell: Boolean = false,
    val seatMapMaxColumns: Int = 4,
    val seatNumberingVisible: Boolean = true,
    val seatNumberingFormat: String = "western",
    val seatNumberingPrefix: String = "",
    val seatNumberingStart: Int = 1,
    val seatNumberingOrder: String = "row_major",
    val seatNumberingShowRowLabel: Boolean = false,
    val activeEnv: String = "production",
    val apiUrlProduction: String? = null,
    val apiUrlStaging: String? = null,
    val apiUrlFallback: String? = null,
    val trustedApiHosts: List<String> = emptyList(),
    val apiVersion: String = "",
    val connectTimeoutSeconds: Int = 20,
    val responseTimeoutSeconds: Int = 30,
    val retryMaxAttempts: Int = 1,
    val syncIntervalMinutes: Int = 15,
    val maintenanceMode: Boolean = false,
    val maintenanceMessage: String = "",
)

enum class RemoteSyncStatus {
    IDLE,
    SYNCING,
    SYNCED,
    CACHED_OFFLINE,
    ERROR,
}

data class RemoteSyncBundle(
    val configRevision: Long = 0L,
    val upToDate: Boolean = false,
    val syncIntervalMinutes: Int = 15,
    val serverTimeUtc: String = "",
    val lastConfigUpdatedAt: String = "",
    val maintenanceMode: Boolean = false,
    val maintenanceMessage: String = "",
    val settings: AndroidAppSettings? = null,
    val version: AppVersionInfo? = null,
    val sections: List<AppSectionItem>? = null,
    val homeElements: List<HomeBannerElement>? = null,
    val registration: RegistrationSettings? = null,
    val tripDisplay: TripDisplaySettings? = null,
    val trustedDevicePolicy: TrustedDevicePolicy? = null,
    val publishedLayouts: List<VisualLayoutScreen> = emptyList(),
    val hasLayoutsField: Boolean = false,
    val rawJson: String = "",
)

data class VisualLayoutProps(
    val titleAr: String = "",
    val titleEn: String = "",
    val bodyAr: String = "",
    val bodyEn: String = "",
    val fontSize: Int = 15,
    val fontWeight: String = "medium",
    val align: String = "start",
    val textColorHex: String = "#0F172A",
    val bgColorHex: String = "#FFFFFF",
    val borderColorHex: String = "#E2E8F0",
    val borderWidthDp: Int = 0,
    val cornerRadiusDp: Int = 16,
    val paddingDp: Int = 14,
    val marginBottomDp: Int = 10,
    val widthPercent: Int = 100,
    val heightDp: Int = 0,
    val imageUrl: String? = null,
    val imageFit: String = "cover",
    val altText: String = "",
    val icon: String = "info",
    val buttonShape: String = "rounded",
    val action: String = "none",
    val actionUrl: String? = null,
    val dataSource: String = "static",
) {
    fun localizedTitle(isArabic: Boolean): String =
        if (isArabic) titleAr.ifBlank { titleEn } else titleEn.ifBlank { titleAr }

    fun localizedBody(isArabic: Boolean): String =
        if (isArabic) bodyAr.ifBlank { bodyEn } else bodyEn.ifBlank { bodyAr }
}

data class VisualLayoutElement(
    val id: String,
    val type: String,
    val sortOrder: Int = 0,
    val isVisible: Boolean = true,
    val props: VisualLayoutProps = VisualLayoutProps(),
)

data class VisualLayoutScreen(
    val id: String = "",
    val screenKey: String,
    val versionNumber: Int = 1,
    val minAppVersion: String = "1.0",
    val schemaVersion: Int = 1,
    val elements: List<VisualLayoutElement> = emptyList(),
) {
    fun visibleElements(): List<VisualLayoutElement> =
        elements.filter { it.isVisible }.sortedBy { it.sortOrder }
}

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

sealed interface AppSectionDestination {
    data object Home : AppSectionDestination
    data object Bookings : AppSectionDestination
    data object Tickets : AppSectionDestination
    data object SavedPassengers : AppSectionDestination
    data object Profile : AppSectionDestination
    data object Security : AppSectionDestination
    data object Notifications : AppSectionDestination
    data class Support(val cmsSlug: String? = null) : AppSectionDestination
}

object AppSectionVisibilityHelper {
    private val keyAliases: Map<String, String> = mapOf(
        "home" to "home",
        "search" to "home",
        "trips" to "trips",
        "bookings" to "bookings",
        "my_bookings" to "bookings",
        "tickets" to "tickets",
        "my_tickets" to "tickets",
        "saved_passengers" to "saved_passengers",
        "passengers" to "saved_passengers",
        "profile" to "profile",
        "account" to "profile",
        "security" to "security",
        "devices" to "security",
        "notifications" to "notifications",
        "support" to "support",
        "help" to "support",
        "contact" to "support",
        "contact_us" to "support",
        "faq" to "support",
        "about" to "about",
        "about_us" to "about",
        "privacy" to "support",
        "terms" to "support",
    )

    fun canonicalKey(raw: String): String {
        val cleaned = raw.trim().lowercase().replace('-', '_').trimStart('/')
        return keyAliases[cleaned] ?: cleaned
    }

    fun isVisibleInNav(sections: List<AppSectionItem>, vararg keys: String): Boolean {
        if (sections.isEmpty()) return true
        val match = findSection(sections, *keys) ?: return true
        return match.isVisible && match.showInNav
    }

    fun findSection(sections: List<AppSectionItem>, vararg keys: String): AppSectionItem? {
        if (sections.isEmpty()) return null
        val normalizedTargets = keys.map(::canonicalKey).toSet()
        return sections.firstOrNull { canonicalKey(it.sectionKey) in normalizedTargets }
    }

    fun localizedNavLabel(
        sections: List<AppSectionItem>,
        defaultLabel: String,
        isArabic: Boolean,
        vararg keys: String,
    ): String {
        val match = findSection(sections, *keys) ?: return defaultLabel
        return match.localizedTitle(isArabic).ifBlank { defaultLabel }
    }

    fun navSortOrder(
        sections: List<AppSectionItem>,
        defaultOrder: Int,
        vararg keys: String,
    ): Int {
        val match = findSection(sections, *keys) ?: return defaultOrder
        return match.sortOrder
    }

    fun visibleHomeSections(sections: List<AppSectionItem>): List<AppSectionItem> =
        sections
            .filter { it.isVisible && it.showOnHome }
            .sortedWith(compareBy<AppSectionItem>({ it.sortOrder }, { it.id }))

    fun resolveDestination(rawTarget: String): AppSectionDestination? {
        val cleaned = rawTarget.trim().lowercase().replace('-', '_').trimStart('/')
        if (cleaned.isEmpty()) return null
        return when (cleaned) {
            "home", "trips", "search", "upcoming" -> AppSectionDestination.Home
            "bookings", "my_bookings" -> AppSectionDestination.Bookings
            "tickets", "my_tickets" -> AppSectionDestination.Tickets
            "passengers", "saved_passengers" -> AppSectionDestination.SavedPassengers
            "profile", "account", "me" -> AppSectionDestination.Profile
            "security", "devices", "trusted_devices" -> AppSectionDestination.Security
            "notifications" -> AppSectionDestination.Notifications
            "support", "help", "contact", "contact_us", "contact-messages" -> AppSectionDestination.Support(null)
            "about", "about_us" -> AppSectionDestination.Support("about")
            "faq", "faqs" -> AppSectionDestination.Support("faq")
            "privacy", "privacy_policy" -> AppSectionDestination.Support("privacy")
            "terms", "terms_of_service" -> AppSectionDestination.Support("terms")
            else -> null
        }
    }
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

data class PasswordPolicyRequirement(
    val label: String,
    val isMet: Boolean,
)

data class RegistrationSettings(
    val emailVisible: Boolean = true,
    val emailRequired: Boolean = true,
    val phoneVisible: Boolean = true,
    val phoneRequired: Boolean = true,
    val fullNameRequired: Boolean = true,
    val usernameEnabled: Boolean = false,
    val passwordMinLength: Int = 0,
    val passwordPolicyCode: String = "",
    val passwordPolicyLabel: String = "",
    val passwordPolicyDescription: String = "",
    val isPolicyLoadedFromServer: Boolean = false,
) {
    fun effectivePolicyCode(): String =
        passwordPolicyCode.trim().lowercase()

    fun effectiveMinLength(): Int {
        val code = effectivePolicyCode()
        return when (code) {
            "optional" -> 0
            "numeric" -> passwordMinLength.coerceAtLeast(0)
            "normal" -> if (passwordMinLength > 0) passwordMinLength else 8
            "medium" -> if (passwordMinLength > 0) passwordMinLength else 10
            "complex" -> if (passwordMinLength > 0) passwordMinLength else 12
            else -> passwordMinLength.coerceAtLeast(0)
        }
    }

    fun resolvedPasswordPolicyLabel(isArabic: Boolean): String {
        val serverLabel = passwordPolicyLabel.trim()
        if (isArabic && serverLabel.isNotEmpty()) return serverLabel
        return when (effectivePolicyCode()) {
            "optional" -> if (isArabic) "اختياري — اختيار المستخدم" else "Optional — User Choice"
            "numeric" -> if (isArabic) "أرقام فقط" else "Digits Only"
            "normal" -> if (isArabic) "عادية" else "Normal"
            "medium" -> if (isArabic) "متوسطة" else "Medium"
            "complex" -> if (isArabic) "معقدة" else "Complex"
            else -> if (isPolicyLoadedFromServer) {
                if (isArabic) "سياسة الخادم" else "Server Policy"
            } else {
                if (isArabic) "سياسة كلمة المرور" else "Password Policy"
            }
        }
    }

    fun resolvedPasswordPolicyDescription(isArabic: Boolean): String {
        val serverDesc = passwordPolicyDescription.trim()
        if (isArabic && serverDesc.isNotEmpty()) return serverDesc
        val code = effectivePolicyCode()
        val min = effectiveMinLength()
        return when (code) {
            "optional" -> if (isArabic) {
                "اختيار المستخدم: أي كلمة مرور غير فارغة تُقبل (حروف أو أرقام أو رموز) بدون حد أدنى."
            } else {
                "User choice: any non-empty password is accepted (letters, numbers, or symbols) with no minimum length."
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
                    if (isArabic) "يتم اعتماد كلمة المرور وفق سياسة الخادم." else "Password is validated against active server policy."
                } else if (min > 0) {
                    if (isArabic) "$min أحرف على الأقل." else "At least $min characters."
                } else {
                    if (isArabic) "أدخل كلمة المرور." else "Enter password."
                }
            }
        }
    }

    fun passwordPolicyRequirements(
        password: String,
        isArabic: Boolean,
    ): List<PasswordPolicyRequirement> {
        val code = effectivePolicyCode()
        val min = effectiveMinLength()
        return when (code) {
            "optional" -> listOf(
                PasswordPolicyRequirement(
                    label = if (isArabic) {
                        "أي كلمة مرور غير فارغة مقبولة (بدون اشتراط نوع محدد أو طول)"
                    } else {
                        "Any non-empty password accepted (no character or length limits)"
                    },
                    isMet = password.isNotEmpty(),
                ),
            )
            "numeric" -> buildList {
                add(
                    PasswordPolicyRequirement(
                        label = if (isArabic) "تحتوي على أرقام إنجليزية فقط (0-9)" else "Digits only (0-9)",
                        isMet = password.isNotEmpty() && password.all { it in '0'..'9' },
                    ),
                )
                if (min > 0) {
                    add(
                        PasswordPolicyRequirement(
                            label = if (isArabic) "$min أرقام على الأقل" else "At least $min digits",
                            isMet = password.length >= min,
                        ),
                    )
                }
            }
            "normal" -> listOf(
                PasswordPolicyRequirement(
                    label = if (isArabic) "$min أحرف على الأقل" else "At least $min characters",
                    isMet = password.length >= min,
                ),
            )
            "medium" -> listOf(
                PasswordPolicyRequirement(
                    label = if (isArabic) "$min أحرف على الأقل" else "At least $min characters",
                    isMet = password.length >= min,
                ),
                PasswordPolicyRequirement(
                    label = if (isArabic) "حرف إنجليزي واحد على الأقل (A-Z أو a-z)" else "At least one Latin letter (A-Z or a-z)",
                    isMet = password.any { it in 'a'..'z' || it in 'A'..'Z' },
                ),
                PasswordPolicyRequirement(
                    label = if (isArabic) "رقم واحد على الأقل (0-9)" else "At least one digit (0-9)",
                    isMet = password.any { it in '0'..'9' },
                ),
            )
            "complex" -> listOf(
                PasswordPolicyRequirement(
                    label = if (isArabic) "$min حرفًا على الأقل" else "At least $min characters",
                    isMet = password.length >= min,
                ),
                PasswordPolicyRequirement(
                    label = if (isArabic) "حرف إنجليزي كبير (A-Z)" else "One uppercase letter (A-Z)",
                    isMet = password.any { it in 'A'..'Z' },
                ),
                PasswordPolicyRequirement(
                    label = if (isArabic) "حرف إنجليزي صغير (a-z)" else "One lowercase letter (a-z)",
                    isMet = password.any { it in 'a'..'z' },
                ),
                PasswordPolicyRequirement(
                    label = if (isArabic) "رقم واحد على الأقل (0-9)" else "One digit (0-9)",
                    isMet = password.any { it in '0'..'9' },
                ),
                PasswordPolicyRequirement(
                    label = if (isArabic) "رمز خاص واحد على الأقل (!@#...)" else "One special character (!@#...)",
                    isMet = password.any { it !in 'a'..'z' && it !in 'A'..'Z' && it !in '0'..'9' },
                ),
            )
            else -> if (isPolicyLoadedFromServer && min > 0) {
                listOf(
                    PasswordPolicyRequirement(
                        label = if (isArabic) "$min أحرف على الأقل" else "At least $min characters",
                        isMet = password.length >= min,
                    ),
                )
            } else {
                emptyList()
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
    fun resolveCanonicalKey(rawKey: String?): CanonicalPassengerField {
        val raw = rawKey?.trim()?.lowercase().orEmpty()
        if (raw.isEmpty()) return CanonicalPassengerField.CUSTOM
        return when (raw) {
            "full_name_ar", "full_name", "name_ar", "name", "passenger_name" -> CanonicalPassengerField.FULL_NAME_AR
            "gender", "sex" -> CanonicalPassengerField.GENDER
            "phone_country_code", "country_code", "dial_code" -> CanonicalPassengerField.PHONE_COUNTRY_CODE
            "phone", "mobile", "phone_number", "passenger_phone" -> CanonicalPassengerField.PHONE
            "passport_number", "passport_no", "passport" -> CanonicalPassengerField.PASSPORT_NUMBER
            "birth_date", "dob", "date_of_birth" -> CanonicalPassengerField.BIRTH_DATE
            "birth_place", "place_of_birth", "birth_city" -> CanonicalPassengerField.BIRTH_PLACE
            "passport_issue_date", "issue_date" -> CanonicalPassengerField.PASSPORT_ISSUE_DATE
            "passport_issue_place", "issue_place" -> CanonicalPassengerField.PASSPORT_ISSUE_PLACE
            "nationality", "nationality_code", "nationality_country_id", "nationality_name", "country_id" -> CanonicalPassengerField.NATIONALITY
            "visa_type", "visa_type_id", "visa_type_name" -> CanonicalPassengerField.VISA_TYPE
            "visa_number", "visa_no" -> CanonicalPassengerField.VISA_NUMBER
            "passport_image", "passport_image_path", "passport_doc", "passport_file", "has_passport_image" -> CanonicalPassengerField.PASSPORT_IMAGE
            "consent_save", "save_passenger", "is_saved" -> CanonicalPassengerField.CONSENT_SAVE
            else -> CanonicalPassengerField.CUSTOM
        }
    }

    fun isCanonicalKey(rawKey: String?): Boolean =
        resolveCanonicalKey(rawKey) != CanonicalPassengerField.CUSTOM

    fun resolveCanonical(def: PassengerFieldDef): CanonicalPassengerField {
        val fromKey = resolveCanonicalKey(def.fieldKey)
        if (fromKey != CanonicalPassengerField.CUSTOM) return fromKey
        return resolveCanonicalKey(def.column)
    }

    fun deduplicationKey(def: PassengerFieldDef): String {
        val canonical = resolveCanonical(def)
        return if (canonical == CanonicalPassengerField.CUSTOM) {
            "custom:${def.fieldKey.trim().lowercase()}"
        } else {
            "canonical:${canonical.name}"
        }
    }

    fun deduplicateAll(fields: List<PassengerFieldDef>): List<PassengerFieldDef> {
        val seen = HashSet<String>(fields.size)
        return fields
            .sortedWith(
                compareByDescending<PassengerFieldDef> { it.isActive && it.showOnApp }
                    .thenBy { it.sortOrder }
                    .thenBy { it.id },
            )
            .filter { def -> seen.add(deduplicationKey(def)) }
    }

    fun activeAppFields(fields: List<PassengerFieldDef>): List<PassengerFieldDef> {
        val seen = HashSet<String>(fields.size)
        return fields
            .filter { it.isActive && it.showOnApp }
            .sortedWith(compareBy<PassengerFieldDef>({ it.sortOrder }, { it.id }))
            .filter { def -> seen.add(deduplicationKey(def)) }
    }

    fun customAppFields(fields: List<PassengerFieldDef>): List<PassengerFieldDef> =
        activeAppFields(fields).filter { resolveCanonical(it) == CanonicalPassengerField.CUSTOM }

    fun canonicalDef(
        fields: List<PassengerFieldDef>,
        canonical: CanonicalPassengerField,
    ): PassengerFieldDef? =
        fields
            .filter { resolveCanonical(it) == canonical }
            .sortedWith(
                compareByDescending<PassengerFieldDef> { it.isActive && it.showOnApp }
                    .thenBy { it.sortOrder },
            )
            .firstOrNull()

    fun isCanonicalVisible(
        fields: List<PassengerFieldDef>,
        canonical: CanonicalPassengerField,
    ): Boolean {
        val def = canonicalDef(fields, canonical)
        return def?.let { it.isActive && it.showOnApp } ?: true
    }

    fun isCanonicalRequired(
        fields: List<PassengerFieldDef>,
        canonical: CanonicalPassengerField,
        defaultRequired: Boolean,
    ): Boolean = canonicalDef(fields, canonical)?.isRequired ?: defaultRequired

    fun isExplicitlyDisabled(fields: List<PassengerFieldDef>, canonical: CanonicalPassengerField): Boolean =
        !isCanonicalVisible(fields, canonical) && canonicalDef(fields, canonical) != null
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
) {
    fun ianaCode(): String = when {
        name.contains("/") || name.equals("UTC", ignoreCase = true) -> name.trim()
        id.contains("/") || id.equals("UTC", ignoreCase = true) -> id.trim()
        else -> name.trim().ifBlank { id.trim() }
    }
}

object TimezoneFormatter {
    private val arabicLabels: Map<String, String> = mapOf(
        "asia/riyadh" to "الرياض — السعودية",
        "asia/aden" to "عدن / صنعاء — اليمن",
        "asia/sanaa" to "صنعاء — اليمن",
        "asia/dubai" to "دبي — الإمارات",
        "asia/abu_dhabi" to "أبوظبي — الإمارات",
        "asia/kuwait" to "الكويت",
        "asia/qatar" to "الدوحة — قطر",
        "asia/bahrain" to "المنامة — البحرين",
        "asia/muscat" to "مسقط — عُمان",
        "asia/amman" to "عمّان — الأردن",
        "asia/damascus" to "دمشق — سوريا",
        "asia/beirut" to "بيروت — لبنان",
        "asia/baghdad" to "بغداد — العراق",
        "asia/jerusalem" to "القدس — فلسطين",
        "asia/gaza" to "غزة — فلسطين",
        "asia/hebron" to "الخليل — فلسطين",
        "africa/cairo" to "القاهرة — مصر",
        "africa/khartoum" to "الخرطوم — السودان",
        "africa/tripoli" to "طرابلس — ليبيا",
        "africa/tunis" to "تونس",
        "africa/algiers" to "الجزائر",
        "africa/casablanca" to "الدار البيضاء — المغرب",
        "africa/mogadishu" to "مقديشو — الصومال",
        "africa/djibouti" to "جيبوتي",
        "africa/nouakchott" to "نواكشوط — موريتانيا",
        "europe/istanbul" to "إسطنبول — تركيا",
        "asia/istanbul" to "إسطنبول — تركيا",
        "europe/london" to "لندن — بريطانيا",
        "europe/paris" to "باريس — فرنسا",
        "europe/berlin" to "برلين — ألمانيا",
        "europe/madrid" to "مدريد — إسبانيا",
        "europe/rome" to "روما — إيطاليا",
        "europe/amsterdam" to "أمستردام — هولندا",
        "europe/vienna" to "فيينا — النمسا",
        "europe/zurich" to "زيورخ — سويسرا",
        "europe/brussels" to "بروكسل — بلجيكا",
        "europe/athens" to "أثينا — اليونان",
        "europe/moscow" to "موسكو — روسيا",
        "asia/karachi" to "كراتشي — باكستان",
        "asia/kolkata" to "كولكاتا — الهند",
        "asia/mumbai" to "مومباي — الهند",
        "asia/dhaka" to "دكا — بنغلاديش",
        "asia/tehran" to "طهران — إيران",
        "asia/kabul" to "كابول — أفغانستان",
        "asia/jakarta" to "جاكرتا — إندونيسيا",
        "asia/kuala_lumpur" to "كوالالمبور — ماليزيا",
        "asia/singapore" to "سنغافورة",
        "asia/bangkok" to "بانكوك — تايلاند",
        "asia/manila" to "مانيلا — الفلبين",
        "asia/shanghai" to "شنغهاي — الصين",
        "asia/hong_kong" to "هونغ كونغ",
        "asia/tokyo" to "طوكيو — اليابان",
        "asia/seoul" to "سيول — كوريا الجنوبية",
        "america/new_york" to "نيويورك — أمريكا",
        "america/chicago" to "شيكاغو — أمريكا",
        "america/denver" to "دنفر — أمريكا",
        "america/los_angeles" to "لوس أنجلوس — أمريكا",
        "america/toronto" to "تورونتو — كندا",
        "america/vancouver" to "فانكوفر — كندا",
        "australia/sydney" to "سيدني — أستراليا",
        "pacific/auckland" to "أوكلاند — نيوزيلندا",
        "utc" to "التوقيت العالمي الموحّد (UTC)",
        "etc/utc" to "التوقيت العالمي الموحّد (UTC)",
        "gmt" to "توقيت غرينتش (GMT)",
        "etc/gmt" to "توقيت غرينتش (GMT)",
    )

    private val arabicRegions: Map<String, String> = mapOf(
        "asia" to "آسيا",
        "africa" to "أفريقيا",
        "europe" to "أوروبا",
        "america" to "أمريكا",
        "australia" to "أستراليا",
        "pacific" to "المحيط الهادئ",
        "atlantic" to "المحيط الأطلسي",
        "indian" to "المحيط الهندي",
        "etc" to "توقيت عام",
    )

    fun defaultTimezones(): List<TimezoneOption> = listOf(
        TimezoneOption("Asia/Riyadh", "Asia/Riyadh", "+03:00"),
        TimezoneOption("Asia/Aden", "Asia/Aden", "+03:00"),
        TimezoneOption("Asia/Dubai", "Asia/Dubai", "+04:00"),
        TimezoneOption("Asia/Kuwait", "Asia/Kuwait", "+03:00"),
        TimezoneOption("Asia/Qatar", "Asia/Qatar", "+03:00"),
        TimezoneOption("Asia/Bahrain", "Asia/Bahrain", "+03:00"),
        TimezoneOption("Asia/Muscat", "Asia/Muscat", "+04:00"),
        TimezoneOption("Asia/Amman", "Asia/Amman", "+03:00"),
        TimezoneOption("Asia/Baghdad", "Asia/Baghdad", "+03:00"),
        TimezoneOption("Africa/Cairo", "Africa/Cairo", "+02:00"),
        TimezoneOption("Africa/Khartoum", "Africa/Khartoum", "+02:00"),
        TimezoneOption("Europe/Istanbul", "Europe/Istanbul", "+03:00"),
        TimezoneOption("Europe/London", "Europe/London", "+00:00"),
        TimezoneOption("UTC", "UTC", "+00:00"),
    )

    fun localizedName(ianaIdOrName: String, isArabic: Boolean): String {
        val raw = ianaIdOrName.trim()
        if (raw.isBlank()) return if (isArabic) "الرياض — السعودية" else "Asia/Riyadh"
        val normalized = raw.lowercase()
            .removePrefix("tz-")
            .let { if (it == "riyadh") "asia/riyadh" else if (it == "aden") "asia/aden" else if (it == "dubai") "asia/dubai" else if (it == "cairo") "africa/cairo" else it }

        if (isArabic) {
            if (raw.any { it in '\u0600'..'\u06FF' }) return raw
            arabicLabels[normalized]?.let { return it }
            if (normalized.contains("/")) {
                val parts = normalized.split("/")
                val region = arabicRegions[parts.first()] ?: parts.first()
                val city = parts.last().replace('_', ' ').replaceFirstChar { it.uppercase() }
                return "$city — $region"
            }
            return raw.replace('_', ' ')
        }
        return raw.replace('_', ' ')
    }

    fun localizedDisplay(timezone: TimezoneOption, isArabic: Boolean): String {
        val code = timezone.ianaCode()
        val label = if (isArabic && timezone.name.any { it in '\u0600'..'\u06FF' }) {
            timezone.name
        } else {
            localizedName(code, isArabic)
        }
        val offset = timezone.offsetNow.trim()
        return if (offset.isNotBlank() && !label.contains(offset)) {
            "$label (UTC$offset)"
        } else {
            label
        }
    }

    fun localizedDisplayById(
        rawTimezone: String,
        availableOptions: List<TimezoneOption>,
        isArabic: Boolean,
    ): String {
        val trimmed = rawTimezone.trim()
        val matched = availableOptions.firstOrNull {
            it.id.equals(trimmed, ignoreCase = true) ||
                it.name.equals(trimmed, ignoreCase = true) ||
                it.ianaCode().equals(trimmed, ignoreCase = true)
        }
        return if (matched != null) {
            localizedDisplay(matched, isArabic)
        } else {
            val defaultMatch = defaultTimezones().firstOrNull {
                it.ianaCode().equals(trimmed, ignoreCase = true)
            }
            if (defaultMatch != null) {
                localizedDisplay(defaultMatch, isArabic)
            } else {
                localizedName(trimmed, isArabic)
            }
        }
    }
}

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

data class CmsContactBranch(
    val id: String,
    val name: String,
    val city: String = "",
    val address: String = "",
    val phone: String = "",
    val email: String = "",
    val workingHours: String = "",
    val mapUrl: String? = null,
)

data class CmsMenuItem(
    val id: String,
    val title: String,
    val slug: String = "",
    val url: String? = null,
    val placement: String = "main",
    val sortOrder: Int = 0,
)

data class LanguageContextInfo(
    val currentLanguage: String = "ar",
    val direction: String = "rtl",
    val supportedLanguages: List<String> = listOf("ar", "en"),
)

data class TripDisplaySettings(
    val showCompanyRating: Boolean = true,
    val showAmenities: Boolean = true,
    val showAvailableSeats: Boolean = true,
    val showPriceChange: Boolean = true,
    val showStationNames: Boolean = false,
)
