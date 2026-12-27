package com.example.data.remote.dto

import com.example.core.config.NetworkConfig
import com.example.core.network.RetrofitProvider
import com.example.domain.model.AndroidAppSettings
import com.example.domain.model.AppSectionItem
import com.example.domain.model.AppStatusInfo
import com.example.domain.model.AppUpdateType
import com.example.domain.model.AppVersionInfo
import com.example.domain.model.CmsContactBranch
import com.example.domain.model.CmsMenuItem
import com.example.domain.model.ErrorReportResult
import com.example.domain.model.HomeBannerElement
import com.example.domain.model.HomeElementType
import com.example.domain.model.LanguageContextInfo
import com.example.domain.model.PassengerFieldDef
import com.example.domain.model.PassengerFieldOption
import com.example.domain.model.PassengerFieldSchema
import com.example.domain.model.PassengerFieldType
import com.example.domain.model.PassengerGender
import com.example.domain.model.PassportDocument
import com.example.domain.model.PassportRule
import com.example.domain.model.PassportRulesConfig
import com.example.domain.model.RegistrationSettings
import com.example.domain.model.RemoteSyncBundle
import com.example.domain.model.SavedPassenger
import com.example.domain.model.TicketTemplate
import com.example.domain.model.TimezoneOption
import com.example.domain.model.TripDisplaySettings
import com.example.domain.model.TrustedDeviceItem
import com.example.domain.model.TrustedDevicePolicy
import com.example.domain.model.TrustedDeviceStatus
import com.example.domain.model.TrustedDeviceTrustResult
import com.example.domain.model.UserTimezoneInfo
import com.example.domain.model.VisaTypeOption
import com.example.domain.model.VisualLayoutElement
import com.example.domain.model.VisualLayoutProps
import com.example.domain.model.VisualLayoutScreen
import com.squareup.moshi.Json
import com.squareup.moshi.JsonClass
import com.squareup.moshi.Types

@JsonClass(generateAdapter = true)
data class ErrorReportRequestDto(
    val message: String,
    val details: Map<String, String>? = null,
    @Json(name = "occurred_at") val occurredAt: String? = null,
    @Json(name = "device_type") val deviceType: String = "android",
    @Json(name = "device_model") val deviceModel: String? = null,
    @Json(name = "os_version") val osVersion: String? = null,
    @Json(name = "app_version") val appVersion: String? = null,
    val screen: String? = null,
    val operation: String? = null,
    @Json(name = "error_code") val errorCode: String? = null,
)

@JsonClass(generateAdapter = true)
data class TimezoneUpdateRequestDto(
    val timezone: String,
)

@JsonClass(generateAdapter = true)
data class DeviceStatusRequestDto(
    @Json(name = "device_identifier") val deviceIdentifier: String,
)

@JsonClass(generateAdapter = true)
data class DeviceTrustRequestDto(
    @Json(name = "device_identifier") val deviceIdentifier: String,
    @Json(name = "device_name") val deviceName: String? = null,
    @Json(name = "device_type") val deviceType: String = "mobile",
    val platform: String = "android",
    @Json(name = "operating_system") val operatingSystem: String? = null,
    val browser: String? = null,
)

/**
 * Lenient JSON parser for Sections 12–16 PHP endpoints so empty `[]` PHP objects
 * or field name variations deserialize safely without crashing Moshi adapters.
 */
object CustomerExtensionParser {
    private val moshi = RetrofitProvider.createMoshi()
    private val mapAdapter = moshi.adapter<Map<String, Any>>(
        Types.newParameterizedType(Map::class.java, String::class.java, Any::class.java),
    )

    private fun parseDataMap(rawJson: String): Map<*, *> {
        if (rawJson.isBlank()) return emptyMap<String, Any>()
        val root = runCatching { mapAdapter.fromJson(rawJson) }.getOrNull() ?: return emptyMap<String, Any>()
        return (root["data"] as? Map<*, *>) ?: root
    }

    fun parseAppStatus(rawJson: String): AppStatusInfo {
        val data = parseDataMap(rawJson)
        val policyMap = data["trusted_device_policy"] as? Map<*, *>
        return AppStatusInfo(
            configRevision = asLong(data["config_revision"], 0L),
            maintenanceMode = asBool(data["maintenance_mode"], false),
            maintenanceMessage = asStr(data["maintenance_message"]),
            appName = asStr(data["app_name"]),
            serverTimeUtc = asStr(data["server_time_utc"]),
            trustedDevicePolicy = parseTrustedDevicePolicy(policyMap),
        )
    }

    private fun parseTrustedDevicePolicy(map: Map<*, *>?): TrustedDevicePolicy {
        if (map == null) return TrustedDevicePolicy()
        return TrustedDevicePolicy(
            trustedDevicesEnabled = asBool(map["trusted_devices_enabled"], false),
            trustDays = asInt(map["trust_days"], 30),
            sessionDays = asInt(map["session_days"], 30),
            requireOtpNewDevice = asBool(map["require_otp_new_device"], false),
            reverifyOnSecurityEvent = asBool(map["reverify_on_security_event"], false),
        )
    }

    fun parseAppVersion(rawJson: String): AppVersionInfo {
        val data = parseDataMap(rawJson)
        val versionMap = (data["version"] as? Map<*, *>) ?: data
        return parseAppVersionMap(versionMap)
    }

    private fun parseAppVersionMap(versionMap: Map<*, *>): AppVersionInfo {
        val type = AppUpdateType.fromApi(asStr(versionMap["update_type"]))
        val isDisabled = asBool(versionMap["is_disabled"], false)
        val forceFlag = !isDisabled && (asBool(versionMap["force_update"], false) || type == AppUpdateType.FORCED)
        return AppVersionInfo(
            updateType = if (forceFlag) AppUpdateType.FORCED else type,
            latestVersion = asStr(versionMap["latest_version"]),
            latestBuildNumber = asInt(versionMap["latest_build_number"], 0),
            minSupportedVersion = asStr(versionMap["min_supported_version"]),
            minBuildNumber = asInt(versionMap["min_build_number"], 0),
            updateMessage = asStr(versionMap["update_message"]),
            updateUrl = NetworkConfig.resolveLinkUrl(asNullableStr(versionMap["update_url"])),
            apkSha256 = asStr(versionMap["apk_sha256"]),
            apkSignerSha256 = asStr(versionMap["apk_signer_sha256"]),
            releaseNotes = asStr(versionMap["release_notes"]),
            publishedAt = asNullableStr(versionMap["published_at"]),
            isDisabled = isDisabled,
            forceUpdate = forceFlag,
        )
    }

    fun parseErrorReportResult(rawJson: String): ErrorReportResult {
        val data = parseDataMap(rawJson)
        val report = (data["report"] as? Map<*, *>) ?: data
        return ErrorReportResult(
            id = asStr(report["id"]),
            status = asStr(report["status"]).ifBlank { "new" },
            receivedAt = asStr(report["received_at"]),
        )
    }

    fun parseAndroidAppSettings(rawJson: String): AndroidAppSettings {
        val data = parseDataMap(rawJson)
        val s = (data["settings"] as? Map<*, *>) ?: data
        return parseAndroidAppSettingsMap(s)
    }

    private fun parseAndroidAppSettingsMap(s: Map<*, *>): AndroidAppSettings {
        val defaultLang = asStr(s["default_language"]).trim().lowercase().ifBlank { "ar" }
        val seatStyle = asStr(s["seat_map_style"]).trim().lowercase().ifBlank { "compact" }
        val seatTemplate = asStr(s["seat_map_template"]).trim().lowercase().ifBlank { "mobile_compact" }
        val seatOrientation = asStr(s["seat_map_orientation"]).trim().lowercase().ifBlank { "portrait" }
        val numberingFormat = asStr(s["seat_numbering_format"]).trim().lowercase().ifBlank { "western" }
        val numberingOrder = asStr(s["seat_numbering_order"]).trim().lowercase().ifBlank { "row_major" }
        val trustedHosts = when (val rawHosts = s["trusted_api_hosts"]) {
            is List<*> -> rawHosts.mapNotNull { asNullableStr(it)?.lowercase() }.distinct()
            is String -> rawHosts.split(',', ' ', '\n').map { it.trim().lowercase() }.filter { it.isNotBlank() }.distinct()
            else -> emptyList()
        }
        return AndroidAppSettings(
            configRevision = asLong(s["config_revision"], 0L),
            lastConfigUpdatedAt = asStr(s["last_config_updated_at"]),
            appName = asStr(s["app_name"]),
            appDescription = asStr(s["app_description"]),
            logoUrl = NetworkConfig.resolveMediaUrl(asNullableStr(s["logo_path"])),
            splashLogoUrl = NetworkConfig.resolveMediaUrl(
                asNullableStr(s["splash_logo_path"]) ?: asNullableStr(s["logo_path"]),
            ),
            splashImageUrl = NetworkConfig.resolveMediaUrl(asNullableStr(s["splash_image_path"])),
            primaryColorHex = asNullableStr(s["primary_color"]),
            secondaryColorHex = asNullableStr(s["secondary_color"]),
            backgroundColorHex = asNullableStr(s["background_color"]),
            darkModePolicy = asStr(s["dark_mode_policy"]).trim().lowercase().ifBlank { "user_choice" },
            fontFamily = asStr(s["font_family"]).trim().lowercase().ifBlank { "default" },
            forceDirection = asStr(s["force_direction"]).trim().lowercase().ifBlank { "auto" },
            introText = asStr(s["intro_text"]),
            supportEmail = asStr(s["support_email"]).trim(),
            supportPhone = asStr(s["support_phone"]).trim(),
            privacyUrl = NetworkConfig.resolveLinkUrl(asNullableStr(s["privacy_url"])),
            termsUrl = NetworkConfig.resolveLinkUrl(asNullableStr(s["terms_url"])),
            playStoreUrl = NetworkConfig.resolveLinkUrl(asNullableStr(s["play_store_url"])),
            defaultLanguage = defaultLang,
            allowGuestBrowsing = asBool(s["allow_guest_browsing"], true),
            pushNotificationsEnabled = asBool(s["push_notifications_enabled"], true),
            showSupportContact = asBool(s["show_support_contact"], true),
            priceShowFees = asBool(s["price_show_fees"], true),
            priceShowDiscounts = asBool(s["price_show_discounts"], true),
            priceShowTaxes = asBool(s["price_show_taxes"], false),
            seatMapStyle = seatStyle,
            seatMapTemplate = seatTemplate,
            seatMapOrientation = seatOrientation,
            seatMapShowLegend = asBool(s["seat_map_show_legend"], true),
            seatMapShowPrices = asBool(s["seat_map_show_prices"], true),
            seatMapShowGender = asBool(s["seat_map_show_gender"], true),
            seatMapShowVehicleShell = asBool(s["seat_map_show_vehicle_shell"], false),
            seatMapMaxColumns = asInt(s["seat_map_max_columns"], 4).coerceIn(2, 6),
            seatNumberingVisible = asBool(s["seat_numbering_visible"], true),
            seatNumberingFormat = numberingFormat,
            seatNumberingPrefix = asStr(s["seat_numbering_prefix"]).trim(),
            seatNumberingStart = asInt(s["seat_numbering_start"], 1).coerceIn(1, 999),
            seatNumberingOrder = numberingOrder,
            seatNumberingShowRowLabel = asBool(s["seat_numbering_show_row_label"], false),
            activeEnv = asStr(s["active_env"]).trim().lowercase().ifBlank { "production" },
            apiUrlProduction = asNullableStr(s["api_url_production"]),
            apiUrlStaging = asNullableStr(s["api_url_staging"]),
            apiUrlFallback = asNullableStr(s["api_url_fallback"]),
            trustedApiHosts = trustedHosts,
            apiVersion = asStr(s["api_version"]),
            connectTimeoutSeconds = asInt(s["connect_timeout_seconds"], 20).coerceIn(5, 120),
            responseTimeoutSeconds = asInt(s["response_timeout_seconds"], 30).coerceIn(5, 300),
            retryMaxAttempts = asInt(s["retry_max_attempts"], 1).coerceIn(0, 3),
            syncIntervalMinutes = asInt(s["sync_interval_minutes"], 15).coerceIn(1, 1440),
            maintenanceMode = asBool(s["maintenance_mode"], false),
            maintenanceMessage = asStr(s["maintenance_message"]),
        )
    }

    fun parseSyncBundle(rawJson: String): RemoteSyncBundle {
        val data = parseDataMap(rawJson)
        val settingsMap = data["settings"] as? Map<*, *>
        val versionMap = data["version"] as? Map<*, *>
        val sectionsList = data["sections"] as? List<*>
        val homeList = data["home_elements"] as? List<*>
        val tripDisplayMap = data["trip_display"] as? Map<*, *>
        val trustedPolicyMap = data["trusted_device_policy"] as? Map<*, *>
        val parsedSettings = settingsMap?.let(::parseAndroidAppSettingsMap)
        return RemoteSyncBundle(
            configRevision = asLong(data["config_revision"], parsedSettings?.configRevision ?: 0L),
            upToDate = asBool(data["up_to_date"], false),
            syncIntervalMinutes = asInt(data["sync_interval_minutes"], parsedSettings?.syncIntervalMinutes ?: 15).coerceIn(1, 1440),
            serverTimeUtc = asStr(data["server_time_utc"]),
            lastConfigUpdatedAt = asStr(data["last_config_updated_at"]).ifBlank { parsedSettings?.lastConfigUpdatedAt.orEmpty() },
            maintenanceMode = asBool(data["maintenance_mode"], parsedSettings?.maintenanceMode ?: false),
            maintenanceMessage = asStr(data["maintenance_message"]).ifBlank { parsedSettings?.maintenanceMessage.orEmpty() },
            settings = parsedSettings,
            version = versionMap?.let(::parseAppVersionMap),
            sections = sectionsList?.filterIsInstance<Map<*, *>>()?.let { list ->
                parseAppSectionsFromList(list)
            },
            homeElements = homeList?.filterIsInstance<Map<*, *>>()?.let { list ->
                parseHomeElementsFromList(list)
            },
            tripDisplay = tripDisplayMap?.let { s ->
                TripDisplaySettings(
                    showCompanyRating = asBool(s["show_company_rating"] ?: s["show_rating"], true),
                    showAmenities = asBool(s["show_amenities"] ?: s["show_bus_features"], true),
                    showAvailableSeats = asBool(s["show_available_seats"], true),
                    showPriceChange = asBool(s["show_price_change"] ?: s["show_previous_price"] ?: s["show_price_change_badge"], true),
                    showStationNames = asBool(s["show_station_names"] ?: s["show_stations"], false),
                )
            },
            trustedDevicePolicy = trustedPolicyMap?.let(::parseTrustedDevicePolicy),
            publishedLayouts = (data["layouts"] as? List<*>)
                ?.filterIsInstance<Map<*, *>>()
                ?.let(::parsePublishedLayoutsFromList)
                .orEmpty(),
            hasLayoutsField = data.containsKey("layouts") && data["layouts"] is List<*>,
            rawJson = rawJson,
        )
    }

    fun parsePublishedLayouts(rawJson: String): List<VisualLayoutScreen> {
        val data = parseDataMap(rawJson)
        val items = data["items"] as? List<*> ?: return emptyList()
        return parsePublishedLayoutsFromList(items.filterIsInstance<Map<*, *>>())
    }

    private fun parsePublishedLayoutsFromList(items: List<Map<*, *>>): List<VisualLayoutScreen> {
        val safeActions = setOf(
            "none", "home", "trips", "search", "bookings", "tickets",
            "saved_passengers", "profile", "settings", "notifications",
            "security", "support", "about", "faq", "privacy", "terms",
            "external_url",
        )
        return items.mapNotNull { row ->
            val screenKey = asStr(row["screen_key"]).trim().lowercase()
            if (screenKey.isBlank()) return@mapNotNull null
            val rawEls = row["elements"] as? List<*> ?: emptyList<Any>()
            val elements = rawEls.filterIsInstance<Map<*, *>>().mapIndexedNotNull { idx, el ->
                val type = asStr(el["type"]).trim().lowercase()
                if (type.isBlank()) return@mapIndexedNotNull null
                val propsMap = el["props"] as? Map<*, *> ?: emptyMap<String, Any>()
                val rawAction = asStr(propsMap["action"]).ifBlank { "none" }.trim().lowercase()
                val action = if (rawAction in safeActions) rawAction else "none"
                val rawActionUrl = asNullableStr(propsMap["action_url"])?.trim()
                val safeActionUrl = if (action == "external_url" && rawActionUrl?.startsWith("https://", ignoreCase = true) == true) {
                    rawActionUrl
                } else null
                VisualLayoutElement(
                    id = asStr(el["id"]).ifBlank { "el_$idx" },
                    type = type,
                    sortOrder = asInt(el["sort_order"], idx),
                    isVisible = asBool(el["is_visible"], true),
                    props = VisualLayoutProps(
                        titleAr = asStr(propsMap["title_ar"]),
                        titleEn = asStr(propsMap["title_en"]),
                        bodyAr = asStr(propsMap["body_ar"]),
                        bodyEn = asStr(propsMap["body_en"]),
                        fontSize = asInt(propsMap["font_size"], 15).coerceIn(11, 36),
                        fontWeight = asStr(propsMap["font_weight"]).ifBlank { "medium" },
                        align = asStr(propsMap["align"]).ifBlank { "start" },
                        textColorHex = asStr(propsMap["text_color"]).ifBlank { "#0F172A" },
                        bgColorHex = asStr(propsMap["bg_color"]).ifBlank { "#FFFFFF" },
                        borderColorHex = asStr(propsMap["border_color"]).ifBlank { "#E2E8F0" },
                        borderWidthDp = asInt(propsMap["border_width"], 0).coerceIn(0, 6),
                        cornerRadiusDp = asInt(propsMap["corner_radius"], 16).coerceIn(0, 40),
                        paddingDp = asInt(propsMap["padding_dp"], 14).coerceIn(0, 48),
                        marginBottomDp = asInt(propsMap["margin_bottom_dp"], 10).coerceIn(0, 48),
                        widthPercent = asInt(propsMap["width_percent"], 100).coerceIn(25, 100),
                        heightDp = asInt(propsMap["height_dp"], 0).coerceIn(0, 420),
                        imageUrl = NetworkConfig.resolveMediaUrl(asNullableStr(propsMap["image_url"])),
                        imageFit = asStr(propsMap["image_fit"]).ifBlank { "cover" },
                        altText = asStr(propsMap["alt_text"]),
                        icon = asStr(propsMap["icon"]).ifBlank { "info" },
                        buttonShape = asStr(propsMap["button_shape"]).ifBlank { "rounded" },
                        action = action,
                        actionUrl = safeActionUrl,
                        dataSource = asStr(propsMap["data_source"]).ifBlank { "static" },
                    ),
                )
            }.sortedBy { it.sortOrder }

            VisualLayoutScreen(
                id = asStr(row["id"]),
                screenKey = screenKey,
                versionNumber = asInt(row["version_number"], 1),
                minAppVersion = asStr(row["min_app_version"]).ifBlank { "1.0" },
                schemaVersion = asInt(row["schema_version"], 1),
                elements = elements,
            )
        }
    }

    private fun parseAppSectionsFromList(items: List<Map<*, *>>): List<AppSectionItem> =
        items.mapNotNull { m ->
            val key = asStr(m["section_key"]).ifBlank { asStr(m["key"]) }
            val titleAr = asStr(m["title_ar"]).ifBlank { asStr(m["title"]) }
            val titleEn = asStr(m["title_en"]).ifBlank { titleAr }
            if (key.isBlank() && titleAr.isBlank()) return@mapNotNull null
            AppSectionItem(
                id = asStr(m["id"]).ifBlank { key },
                sectionKey = key,
                titleAr = titleAr,
                titleEn = titleEn,
                descriptionAr = asStr(m["description_ar"]),
                descriptionEn = asStr(m["description_en"]),
                icon = asStr(m["icon"]),
                imageUrl = NetworkConfig.resolveMediaUrl(asNullableStr(m["image_path"])),
                isVisible = asBool(m["is_visible"], true),
                showOnHome = asBool(m["show_on_home"], true),
                showInNav = asBool(m["show_in_nav"], true),
                requiresLogin = asBool(m["requires_login"], false),
                sortOrder = asInt(m["sort_order"], 0),
            )
        }.sortedBy { it.sortOrder }

    private fun parseHomeElementsFromList(items: List<Map<*, *>>): List<HomeBannerElement> =
        items.mapIndexedNotNull { idx, m ->
            val titleAr = asStr(m["title_ar"]).ifBlank { asStr(m["title"]) }
            val titleEn = asStr(m["title_en"]).ifBlank { titleAr }
            val bodyAr = asStr(m["body_ar"]).ifBlank { asStr(m["body"]) }
            val bodyEn = asStr(m["body_en"]).ifBlank { bodyAr }
            val imageUrl = NetworkConfig.resolveMediaUrl(asNullableStr(m["image_path"]) ?: asNullableStr(m["image_url"]))
            if (titleAr.isBlank() && bodyAr.isBlank() && imageUrl == null) return@mapIndexedNotNull null
            val rawLink = asNullableStr(m["link_url"])?.trim()
            val safeLink = rawLink?.takeIf { link ->
                (link.startsWith("/") && !link.startsWith("//")) ||
                    link.startsWith("http://", ignoreCase = true) ||
                    link.startsWith("https://", ignoreCase = true)
            }
            HomeBannerElement(
                id = asStr(m["id"]).ifBlank { "home-el-$idx" },
                elementType = HomeElementType.fromApi(asStr(m["element_type"])),
                titleAr = titleAr,
                titleEn = titleEn,
                bodyAr = bodyAr,
                bodyEn = bodyEn,
                imageUrl = imageUrl,
                linkUrl = safeLink,
                linkTarget = asNullableStr(m["link_target"]),
                isVisible = asBool(m["is_visible"], true),
                sortOrder = asInt(m["sort_order"], idx),
            )
        }.sortedBy { it.sortOrder }

    fun parseAppSections(rawJson: String): List<AppSectionItem> {
        val data = parseDataMap(rawJson)
        val items = asMapList(data["items"] ?: data["sections"])
        return items.mapNotNull { m ->
            val key = asStr(m["section_key"]).ifBlank { asStr(m["key"]) }
            val titleAr = asStr(m["title_ar"]).ifBlank { asStr(m["title"]) }
            val titleEn = asStr(m["title_en"]).ifBlank { titleAr }
            if (key.isBlank() && titleAr.isBlank()) return@mapNotNull null
            AppSectionItem(
                id = asStr(m["id"]).ifBlank { key },
                sectionKey = key,
                titleAr = titleAr,
                titleEn = titleEn,
                descriptionAr = asStr(m["description_ar"]),
                descriptionEn = asStr(m["description_en"]),
                icon = asStr(m["icon"]),
                imageUrl = NetworkConfig.resolveMediaUrl(asNullableStr(m["image_path"])),
                isVisible = asBool(m["is_visible"], true),
                showOnHome = asBool(m["show_on_home"], true),
                showInNav = asBool(m["show_in_nav"], true),
                requiresLogin = asBool(m["requires_login"], false),
                sortOrder = asInt(m["sort_order"], 0),
            )
        }.sortedBy { it.sortOrder }
    }

    fun parseHomeElements(rawJson: String): List<HomeBannerElement> {
        val data = parseDataMap(rawJson)
        val items = asMapList(data["items"] ?: data["elements"])
        return items.mapIndexedNotNull { idx, m ->
            val titleAr = asStr(m["title_ar"]).ifBlank { asStr(m["title"]) }
            val titleEn = asStr(m["title_en"]).ifBlank { titleAr }
            val bodyAr = asStr(m["body_ar"]).ifBlank { asStr(m["body"]) }
            val bodyEn = asStr(m["body_en"]).ifBlank { bodyAr }
            val imageUrl = NetworkConfig.resolveMediaUrl(asNullableStr(m["image_path"]) ?: asNullableStr(m["image_url"]))
            if (titleAr.isBlank() && bodyAr.isBlank() && imageUrl == null) return@mapIndexedNotNull null
            val rawLink = asNullableStr(m["link_url"])?.trim()
            val safeLink = rawLink?.takeIf { link ->
                (link.startsWith("/") && !link.startsWith("//")) ||
                    link.startsWith("http://", ignoreCase = true) ||
                    link.startsWith("https://", ignoreCase = true)
            }
            HomeBannerElement(
                id = asStr(m["id"]).ifBlank { "home-el-$idx" },
                elementType = HomeElementType.fromApi(asStr(m["element_type"])),
                titleAr = titleAr,
                titleEn = titleEn,
                bodyAr = bodyAr,
                bodyEn = bodyEn,
                imageUrl = imageUrl,
                linkUrl = safeLink,
                linkTarget = asNullableStr(m["link_target"]),
                isVisible = asBool(m["is_visible"], true),
                sortOrder = asInt(m["sort_order"], idx),
            )
        }.sortedBy { it.sortOrder }
    }

    fun parseRegistrationSettings(rawJson: String): RegistrationSettings {
        val data = parseDataMap(rawJson)
        val s = (data["settings"] as? Map<*, *>) ?: data
        val policyMap = (s["password_policy"] as? Map<*, *>) ?: (data["password_policy"] as? Map<*, *>)
        val policyCode = asStr(policyMap?.get("code"))
            .ifBlank { asStr(s["password_policy_code"]) }
            .ifBlank { if (policyMap == null) asStr(s["password_policy"]) else "" }
            .lowercase()
        val policyLabel = asStr(policyMap?.get("label")).ifBlank { asStr(s["password_policy_label"]) }
        val policyDesc = asStr(policyMap?.get("description")).ifBlank { asStr(s["password_policy_description"]) }
        val explicitPolicyMin = asNullableInt(policyMap?.get("min_length"))
        val rawMin = explicitPolicyMin ?: asNullableInt(s["password_min_length"])
        // PasswordPolicy.php ignores stale password_min_length for optional & numeric unless policy object itself specifies > 0
        val resolvedMin = when {
            policyCode == "optional" -> 0
            policyCode == "numeric" -> (explicitPolicyMin ?: 0).coerceIn(0, 64)
            else -> (rawMin ?: defaultMinLengthForPolicy(policyCode)).coerceIn(0, 64)
        }
        val policyPresent = policyCode.isNotBlank() || rawMin != null || policyLabel.isNotBlank() || policyDesc.isNotBlank()
        return RegistrationSettings(
            emailVisible = asBool(s["email_visible"], true),
            emailRequired = asBool(s["email_required"], true),
            phoneVisible = asBool(s["phone_visible"], true),
            phoneRequired = asBool(s["phone_required"], true),
            fullNameRequired = asBool(s["full_name_required"], true),
            usernameEnabled = asBool(s["username_enabled"], false),
            passwordMinLength = resolvedMin,
            passwordPolicyCode = policyCode,
            passwordPolicyLabel = policyLabel,
            passwordPolicyDescription = policyDesc,
            isPolicyLoadedFromServer = policyPresent,
        )
    }

    fun parseSiteSettingsPasswordPolicy(rawJson: String): RegistrationSettings? {
        val data = parseDataMap(rawJson)
        if (data.isEmpty()) return null
        val s = (data["settings"] as? Map<*, *>) ?: data
        val policyMap = (s["password_policy"] as? Map<*, *>) ?: (data["password_policy"] as? Map<*, *>)
        val policyCode = asStr(policyMap?.get("code"))
            .ifBlank { asStr(s["password_policy_code"]) }
            .ifBlank { if (policyMap == null) asStr(s["password_policy"]) else "" }
            .lowercase()
        val explicitPolicyMin = asNullableInt(policyMap?.get("min_length"))
        val rawMin = explicitPolicyMin ?: asNullableInt(s["password_min_length"])
        if (policyCode.isBlank() && rawMin == null) return null
        val resolvedMin = when {
            policyCode == "optional" -> 0
            policyCode == "numeric" -> (explicitPolicyMin ?: 0).coerceIn(0, 64)
            else -> (rawMin ?: defaultMinLengthForPolicy(policyCode)).coerceIn(0, 64)
        }
        return RegistrationSettings(
            passwordMinLength = resolvedMin,
            passwordPolicyCode = policyCode,
            passwordPolicyLabel = asStr(policyMap?.get("label")).ifBlank { asStr(s["password_policy_label"]) },
            passwordPolicyDescription = asStr(policyMap?.get("description")).ifBlank { asStr(s["password_policy_description"]) },
            isPolicyLoadedFromServer = true,
        )
    }

    private fun defaultMinLengthForPolicy(policyCode: String): Int = when (policyCode.trim().lowercase()) {
        "normal" -> 8
        "medium" -> 10
        "complex" -> 12
        "numeric", "optional" -> 0
        else -> 0
    }

    fun parsePassengerFields(rawJson: String): List<PassengerFieldDef> {
        val data = parseDataMap(rawJson)
        val items = asMapList(data["items"] ?: data["fields"])
        return items.mapNotNull { m ->
            val key = asStr(m["field_key"]).ifBlank { asStr(m["key"]) }
            if (key.isBlank()) return@mapNotNull null
            val rawOptions = m["options"] as? List<*>
            val parsedOptions = rawOptions.orEmpty().mapNotNull { opt ->
                when (opt) {
                    is String -> PassengerFieldOption(value = opt, labelAr = opt, labelEn = opt)
                    is Map<*, *> -> {
                        val value = asStr(opt["value"]).ifBlank { asStr(opt["id"]).ifBlank { asStr(opt["code"]) } }
                        val labelAr = asStr(opt["label_ar"]).ifBlank { asStr(opt["label"]).ifBlank { asStr(opt["name_ar"]).ifBlank { value } } }
                        val labelEn = asStr(opt["label_en"]).ifBlank { asStr(opt["name_en"]).ifBlank { labelAr } }
                        if (value.isBlank() && labelAr.isBlank()) null
                        else PassengerFieldOption(value = value.ifBlank { labelAr }, labelAr = labelAr, labelEn = labelEn)
                    }
                    else -> null
                }
            }
            PassengerFieldDef(
                id = asStr(m["id"]).ifBlank { key },
                fieldKey = key,
                nameAr = asStr(m["name_ar"]).ifBlank { asStr(m["label_ar"]).ifBlank { key } },
                nameEn = asStr(m["name_en"]).ifBlank { asStr(m["label_en"]).ifBlank { key } },
                descriptionAr = asStr(m["description_ar"]),
                descriptionEn = asStr(m["description_en"]),
                fieldType = PassengerFieldType.fromApi(asStr(m["field_type"])),
                isActive = asBool(m["is_active"], true),
                isRequired = asBool(m["is_required"], false),
                minLength = asNullableInt(m["min_length"]),
                maxLength = asNullableInt(m["max_length"]),
                minValue = asNullableDouble(m["min_value"]),
                maxValue = asNullableDouble(m["max_value"]),
                inputPattern = asNullableStr(m["input_pattern"]),
                errorMessageAr = asStr(m["error_message_ar"]),
                errorMessageEn = asStr(m["error_message_en"]),
                defaultValue = asStr(m["default_value"]),
                allowedChars = asNullableStr(m["allowed_chars"]),
                allowedLanguages = asNullableStr(m["allowed_languages"]),
                showOnSite = asBool(m["show_on_site"], true),
                showOnApp = asBool(m["show_on_app"], true),
                dependsOnNationality = asNullableStr(m["depends_on_nationality"]),
                dependsOnVisaTypeId = asNullableStr(m["depends_on_visa_type_id"]),
                sortOrder = asInt(m["sort_order"], 0),
                options = parsedOptions,
                column = asNullableStr(m["column"]),
            )
        }.let { PassengerFieldSchema.deduplicateAll(it) }
    }

    fun parseVisaTypes(rawJson: String): List<VisaTypeOption> {
        val data = parseDataMap(rawJson)
        return asMapList(data["items"]).mapNotNull { m ->
            val id = asStr(m["id"])
            val nameAr = asStr(m["name_ar"]).ifBlank { asStr(m["name"]) }
            if (id.isBlank() && nameAr.isBlank()) return@mapNotNull null
            VisaTypeOption(
                id = id.ifBlank { asStr(m["code"]) },
                code = asStr(m["code"]),
                nameAr = nameAr,
                nameEn = asStr(m["name_en"]),
                requiresVisaNumber = asBool(m["requires_visa_number"], false),
                isResident = asBool(m["is_resident"], false),
            )
        }
    }

    fun parsePassportRules(rawJson: String): PassportRulesConfig {
        val data = parseDataMap(rawJson)
        val rulesMap = (data["rules"] as? Map<*, *>) ?: data
        val generalMap = rulesMap["general"] as? Map<*, *>
        val byCountryList = asMapList(rulesMap["by_country"])
        return PassportRulesConfig(
            general = parseSinglePassportRule(generalMap, defaultCountryCode = ""),
            byCountry = byCountryList.map { parseSinglePassportRule(it, defaultCountryCode = "") },
        )
    }

    private fun parseSinglePassportRule(m: Map<*, *>?, defaultCountryCode: String): PassportRule {
        if (m == null) return PassportRule(countryCode = defaultCountryCode)
        return PassportRule(
            countryCode = asStr(m["country_code"]).ifBlank { defaultCountryCode },
            isEnabled = asBool(m["is_enabled"], true),
            minLength = asInt(m["min_length"], 5).coerceAtLeast(1),
            maxLength = asInt(m["max_length"], 20).coerceAtLeast(5),
            allowedChars = asNullableStr(m["allowed_chars"]),
            regex = asNullableStr(m["regex"]),
            errorMessageAr = asStr(m["error_message_ar"]),
            errorMessageEn = asStr(m["error_message_en"]),
        )
    }

    fun parseTicketTemplate(rawJson: String): TicketTemplate {
        val data = parseDataMap(rawJson)
        val t = (data["template"] as? Map<*, *>) ?: data
        val rawFields = (t["visible_fields"] as? List<*>) ?: (t["fields"] as? List<*>)
        val visibleFields = rawFields.orEmpty().mapNotNull { item ->
            when (item) {
                is String -> item.trim().takeIf { it.isNotEmpty() }
                is Map<*, *> -> asNullableStr(item["key"]) ?: asNullableStr(item["field_key"])
                else -> null
            }
        }
        return TicketTemplate(
            titleAr = asStr(t["title_ar"]).ifBlank { asStr(t["title"]) },
            titleEn = asStr(t["title_en"]),
            subtitleAr = asStr(t["subtitle_ar"]),
            headerText = asStr(t["header_text"]),
            footerText = asStr(t["footer_text"]),
            showQr = asBool(t["show_qr"], true),
            showPassengerName = asBool(t["show_passenger_name"], true),
            showSeatNumber = asBool(t["show_seat_number"], true),
            showCompanyName = asBool(t["show_company_name"], true),
            showBookingNumber = asBool(t["show_booking_number"], true),
            showPrice = asBool(t["show_price"], true),
            showPaymentStatus = asBool(t["show_payment_status"], true),
            visibleFields = visibleFields,
        )
    }

    fun parseTimezones(rawJson: String): List<TimezoneOption> {
        val data = parseDataMap(rawJson)
        return asMapList(data["items"]).mapNotNull { m ->
            val name = asStr(m["name"]).ifBlank { asStr(m["timezone"]) }
            if (name.isBlank()) return@mapNotNull null
            TimezoneOption(
                id = asStr(m["id"]).ifBlank { name },
                name = name,
                offsetNow = asStr(m["offset_now"]),
            )
        }
    }

    fun parseUserTimezone(rawJson: String): UserTimezoneInfo {
        val data = parseDataMap(rawJson)
        return UserTimezoneInfo(
            timezone = asStr(data["timezone"]).ifBlank { "Asia/Riyadh" },
            source = asStr(data["source"]).ifBlank { "account" },
            utcNow = asStr(data["utc_now"]),
        )
    }

    fun parseSavedPassengers(rawJson: String): List<SavedPassenger> {
        val data = parseDataMap(rawJson)
        return asMapList(data["items"])
            .mapNotNull { parseSavedPassengerMap(it) }
            .distinctBy { it.id.ifBlank { "${it.fullNameAr}:${it.phone}:${it.passportNumberMasked}" } }
    }

    fun parseSavedPassengerEnvelope(rawJson: String): SavedPassenger? {
        val data = parseDataMap(rawJson)
        val pMap = (data["passenger"] as? Map<*, *>) ?: data
        return parseSavedPassengerMap(pMap)
    }

    private fun parseSavedPassengerMap(m: Map<*, *>): SavedPassenger? {
        val id = asStr(m["id"])
        val fullNameAr = asStr(m["full_name_ar"])
        if (id.isBlank() && fullNameAr.isBlank()) return null

        val gender = when (asStr(m["gender"]).lowercase()) {
            "male" -> PassengerGender.MALE
            "female" -> PassengerGender.FEMALE
            else -> null
        }

        val knownKeys = setOf(
            "id", "customer_id", "nationality_country_id", "nationality_name", "nationality_code",
            "nationality", "full_name_ar", "full_name", "name_ar", "name", "passenger_name",
            "gender", "sex", "phone_country_code", "country_code", "dial_code",
            "phone", "mobile", "phone_number", "passenger_phone",
            "birth_date", "dob", "date_of_birth", "birth_place", "place_of_birth", "birth_city",
            "passport_issue_date", "issue_date", "passport_issue_place", "issue_place",
            "visa_type_id", "visa_type_name", "visa_type",
            "visa_number", "visa_no", "passport_number_masked", "has_passport_image",
            "passport_image_path", "passport_image", "passport_doc", "passport_file",
            "consent_save", "save_passenger", "is_saved", "is_active",
            "passport_number", "passport_no", "passport",
            "created_at", "updated_at", "deleted_at", "is_default", "customer_name",
        )
        fun isCanonicalOrMetadataKey(key: String): Boolean {
            val lower = key.trim().lowercase()
            return lower in knownKeys || PassengerFieldSchema.isCanonicalKey(lower)
        }
        val extraFields = linkedMapOf<String, String>()
        val rawCustom = m["dynamic_fields"] as? Map<*, *> ?: m["custom_fields"] as? Map<*, *>
        rawCustom?.forEach { (k, v) ->
            val keyStr = k?.toString()?.trim().orEmpty()
            val valStr = asNullableStr(v)
            if (keyStr.isNotEmpty() && !isCanonicalOrMetadataKey(keyStr) && !valStr.isNullOrBlank()) {
                extraFields[keyStr] = valStr
            }
        }
        m.forEach { (k, v) ->
            val keyStr = k?.toString()?.trim().orEmpty()
            if (keyStr.isNotEmpty() && !isCanonicalOrMetadataKey(keyStr) && v !is Map<*, *> && v !is List<*>) {
                val valStr = asNullableStr(v)
                if (!valStr.isNullOrBlank()) {
                    extraFields[keyStr] = valStr
                }
            }
        }

        val hasImg = asBool(m["has_passport_image"], false)
        val imgUrl = if (hasImg) {
            NetworkConfig.resolveMediaUrl(asNullableStr(m["passport_image_path"]))
        } else {
            null
        }
        return SavedPassenger(
            id = id,
            customerId = asStr(m["customer_id"]),
            nationalityCountryId = asNullableStr(m["nationality_country_id"]),
            nationalityName = asStr(m["nationality_name"]),
            nationalityCode = asStr(m["nationality_code"]),
            fullNameAr = fullNameAr,
            gender = gender,
            phoneCountryCode = asStr(m["phone_country_code"]).ifBlank { "+967" },
            phone = asStr(m["phone"]),
            birthDate = asStr(m["birth_date"]),
            birthPlace = asStr(m["birth_place"]),
            passportIssueDate = asStr(m["passport_issue_date"]),
            passportIssuePlace = asStr(m["passport_issue_place"]),
            visaTypeId = asNullableStr(m["visa_type_id"]),
            visaTypeName = asStr(m["visa_type_name"]),
            visaNumber = asStr(m["visa_number"]),
            passportNumberMasked = asStr(m["passport_number_masked"]),
            hasPassportImage = hasImg,
            passportImageUrl = imgUrl,
            consentSave = asBool(m["consent_save"], true),
            isSaved = asBool(m["is_saved"], true),
            isActive = asBool(m["is_active"], true),
            dynamicFields = extraFields,
        )
    }

    fun parsePassportDocument(rawJson: String): PassportDocument {
        val data = parseDataMap(rawJson)
        val doc = (data["document"] as? Map<*, *>) ?: data
        return PassportDocument(
            path = asStr(doc["path"]),
            mimeType = asStr(doc["mime_type"]),
            sizeBytes = asLong(doc["size"], 0L),
        )
    }

    fun parseDeviceStatus(rawJson: String): TrustedDeviceStatus {
        val data = parseDataMap(rawJson)
        val s = (data["status"] as? Map<*, *>) ?: data
        return TrustedDeviceStatus(
            deviceIdentifier = asStr(s["device_identifier"]),
            known = asBool(s["known"], false),
            trusted = asBool(s["trusted"], false),
            blocked = asBool(s["blocked"], false),
            trustExpiresAt = asNullableStr(s["trust_expires_at"]),
            requiresOtp = asBool(s["requires_otp"], false),
            policy = parseTrustedDevicePolicy(s["policy"] as? Map<*, *>),
        )
    }

    fun parseDeviceTrustResult(rawJson: String): TrustedDeviceTrustResult {
        val data = parseDataMap(rawJson)
        val d = (data["device"] as? Map<*, *>) ?: data
        return TrustedDeviceTrustResult(
            deviceIdentifier = asStr(d["device_identifier"]),
            trustToken = asStr(d["trust_token"]),
            trustExpiresAt = asNullableStr(d["trust_expires_at"]),
        )
    }

    fun parseTrustedDevices(rawJson: String): List<TrustedDeviceItem> {
        val data = parseDataMap(rawJson)
        return asMapList(data["items"]).mapNotNull { m ->
            val deviceId = asStr(m["device_identifier"])
            val id = asStr(m["id"]).ifBlank { deviceId }
            if (id.isBlank()) return@mapNotNull null
            TrustedDeviceItem(
                id = id,
                deviceIdentifier = deviceId,
                deviceName = asStr(m["device_name"]).ifBlank { asStr(m["platform"]).ifBlank { "Android Device" } },
                deviceType = asStr(m["device_type"]),
                platform = asStr(m["platform"]),
                operatingSystem = asStr(m["operating_system"]),
                browser = asStr(m["browser"]),
                lastIpAddress = asStr(m["last_ip_address"]),
                isTrusted = asBool(m["is_trusted"], false),
                trustedAt = asNullableStr(m["trusted_at"]),
                trustExpiresAt = asNullableStr(m["trust_expires_at"]),
                unlimitedTrust = asBool(m["unlimited_trust"], false),
                blocked = asBool(m["blocked"], false),
                lastOtpVerifiedAt = asNullableStr(m["last_otp_verified_at"]),
                lastSeenAt = asNullableStr(m["last_seen_at"]),
                createdAt = asNullableStr(m["created_at"]),
                expired = asBool(m["expired"], false),
            )
        }
    }

    fun parseCmsContactBranches(rawJson: String): List<CmsContactBranch> {
        val data = parseDataMap(rawJson)
        val items = asMapList(data["items"] ?: data["branches"])
        return items.mapIndexedNotNull { idx, m ->
            val name = asStr(m["name_ar"]).ifBlank { asStr(m["name"]) }.ifBlank { asStr(m["title_ar"]) }.ifBlank { asStr(m["title"]) }
            if (name.isBlank()) return@mapIndexedNotNull null
            CmsContactBranch(
                id = asStr(m["id"]).ifBlank { "branch-$idx" },
                name = name,
                city = asStr(m["city_name"]).ifBlank { asStr(m["city"]) },
                address = asStr(m["address_ar"]).ifBlank { asStr(m["address"]) },
                phone = asStr(m["phone"]).ifBlank { asStr(m["whatsapp"]) },
                email = asStr(m["email"]),
                workingHours = asStr(m["working_hours_ar"]).ifBlank { asStr(m["working_hours"]) },
                mapUrl = asNullableStr(m["map_url"]) ?: asNullableStr(m["location_url"]),
            )
        }
    }

    fun parseCmsMenus(rawJson: String): List<CmsMenuItem> {
        val data = parseDataMap(rawJson)
        val rawMenus = data["menus"] ?: data["items"]
        val flatList = when (rawMenus) {
            is List<*> -> rawMenus.filterIsInstance<Map<*, *>>()
            is Map<*, *> -> rawMenus.values.flatMap { value ->
                (value as? List<*>)?.filterIsInstance<Map<*, *>>().orEmpty()
            }
            else -> emptyList()
        }
        return flatList.mapIndexedNotNull { idx, m ->
            val title = asStr(m["title_ar"]).ifBlank { asStr(m["label_ar"]) }.ifBlank { asStr(m["title"]) }.ifBlank { asStr(m["label"]) }
            if (title.isBlank()) return@mapIndexedNotNull null
            CmsMenuItem(
                id = asStr(m["id"]).ifBlank { "menu-$idx" },
                title = title,
                slug = asStr(m["slug"]).ifBlank { asStr(m["page_slug"]) },
                url = asNullableStr(m["url"]) ?: asNullableStr(m["link_url"]),
                placement = asStr(m["placement"]).ifBlank { asStr(m["location"]) }.ifBlank { "main" },
                sortOrder = asInt(m["sort_order"], idx),
            )
        }.sortedBy { it.sortOrder }
    }

    fun parseLanguageContext(rawJson: String): LanguageContextInfo {
        val data = parseDataMap(rawJson)
        val current = asStr(data["current_language"])
            .ifBlank { asStr(data["language"]) }
            .ifBlank { asStr(data["lang"]) }
            .ifBlank { asStr(data["locale"]) }
            .lowercase()
            .ifBlank { "ar" }
        val direction = asStr(data["direction"])
            .ifBlank { asStr(data["dir"]) }
            .lowercase()
            .ifBlank { if (current.startsWith("ar")) "rtl" else "ltr" }
        val supported = when (val list = data["languages"] ?: data["supported_languages"]) {
            is List<*> -> list.mapNotNull { entry ->
                when (entry) {
                    is String -> entry.trim().lowercase().takeIf { it.isNotBlank() }
                    is Map<*, *> -> asStr(entry["code"]).ifBlank { asStr(entry["lang"]) }.lowercase().takeIf { it.isNotBlank() }
                    else -> null
                }
            }.distinct().ifEmpty { listOf("ar", "en") }
            else -> listOf("ar", "en")
        }
        return LanguageContextInfo(
            currentLanguage = current,
            direction = direction,
            supportedLanguages = supported,
        )
    }

    fun parseTripDisplaySettings(rawJson: String): TripDisplaySettings {
        val data = parseDataMap(rawJson)
        val s = (data["settings"] as? Map<*, *>) ?: (data["display"] as? Map<*, *>) ?: data
        return TripDisplaySettings(
            showCompanyRating = asBool(s["show_company_rating"] ?: s["show_rating"], true),
            showAmenities = asBool(s["show_amenities"] ?: s["show_bus_features"], true),
            showAvailableSeats = asBool(s["show_available_seats"], true),
            showPriceChange = asBool(s["show_price_change"] ?: s["show_previous_price"] ?: s["show_price_change_badge"], true),
            showStationNames = asBool(s["show_station_names"] ?: s["show_stations"], false),
        )
    }

    private fun asMapList(raw: Any?): List<Map<*, *>> =
        (raw as? List<*>)?.filterIsInstance<Map<*, *>>().orEmpty()

    private fun asStr(raw: Any?): String = when (raw) {
        null -> ""
        is String -> raw.trim()
        is Number -> {
            val d = raw.toDouble()
            if (d % 1.0 == 0.0) raw.toLong().toString() else raw.toString()
        }
        is Boolean -> raw.toString()
        else -> ""
    }

    private fun asNullableStr(raw: Any?): String? = asStr(raw).takeIf {
        it.isNotBlank() && !it.equals("null", ignoreCase = true)
    }

    private fun asBool(raw: Any?, defaultValue: Boolean): Boolean = when (raw) {
        is Boolean -> raw
        is Number -> raw.toInt() != 0
        is String -> when (raw.trim().lowercase()) {
            "1", "true", "yes", "on" -> true
            "0", "false", "no", "off", "" -> false
            else -> defaultValue
        }
        else -> defaultValue
    }

    private fun asInt(raw: Any?, defaultValue: Int): Int = when (raw) {
        is Number -> raw.toInt()
        is String -> raw.trim().toIntOrNull() ?: raw.trim().toDoubleOrNull()?.toInt() ?: defaultValue
        else -> defaultValue
    }

    private fun asNullableInt(raw: Any?): Int? = when (raw) {
        is Number -> raw.toInt()
        is String -> raw.trim().toIntOrNull() ?: raw.trim().toDoubleOrNull()?.toInt()
        else -> null
    }

    private fun asNullableDouble(raw: Any?): Double? = when (raw) {
        is Number -> raw.toDouble()
        is String -> raw.trim().toDoubleOrNull()
        else -> null
    }

    private fun asLong(raw: Any?, defaultValue: Long): Long = when (raw) {
        is Number -> raw.toLong()
        is String -> raw.trim().toLongOrNull() ?: raw.trim().toDoubleOrNull()?.toLong() ?: defaultValue
        else -> defaultValue
    }
}
