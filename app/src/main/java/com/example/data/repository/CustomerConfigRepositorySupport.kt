package com.example.data.repository

import android.os.Build
import com.example.core.config.NetworkConfig
import com.example.core.network.ApiError
import com.example.core.network.ApiErrorMapper
import com.example.core.network.ApiResult
import com.example.core.network.QueuedErrorReport
import com.example.core.network.RihlaCookieJar
import com.example.core.security.SessionStorage
import com.example.core.validation.Validators
import com.example.data.remote.RihlaApiService
import com.example.data.remote.dto.CustomerExtensionParser
import com.example.data.remote.dto.DeviceStatusRequestDto
import com.example.data.remote.dto.DeviceTrustRequestDto
import com.example.data.remote.dto.ErrorReportRequestDto
import com.example.data.remote.dto.TimezoneUpdateRequestDto
import com.example.domain.model.AndroidAppSettings
import com.example.domain.model.AppSectionItem
import com.example.domain.model.AppStatusInfo
import com.example.domain.model.AppVersionInfo
import com.example.domain.model.CmsContactBranch
import com.example.domain.model.CmsMenuItem
import com.example.domain.model.ErrorReportResult
import com.example.domain.model.HomeBannerElement
import com.example.domain.model.LanguageContextInfo
import com.example.domain.model.PassengerFieldDef
import com.example.domain.model.PassengerFieldSchema
import com.example.domain.model.PassportDocument
import com.example.domain.model.PassportRulesConfig
import com.example.domain.model.RegistrationSettings
import com.example.domain.model.SavedPassenger
import com.example.domain.model.SavedPassengerUpsert
import com.example.domain.model.TicketTemplate
import com.example.domain.model.TimezoneOption
import com.example.domain.model.TripDisplaySettings
import com.example.domain.model.TrustedDeviceItem
import com.example.domain.model.TrustedDeviceStatus
import com.example.domain.model.TrustedDeviceTrustResult
import com.example.domain.model.UserTimezoneInfo
import com.example.domain.model.VisaTypeOption
import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import okhttp3.MediaType.Companion.toMediaTypeOrNull
import okhttp3.MultipartBody
import okhttp3.RequestBody.Companion.toRequestBody
import okhttp3.ResponseBody
import retrofit2.Response

internal class CustomerConfigRepositorySupport(
    private val api: RihlaApiService,
    private val sessionStorage: SessionStorage,
    private val cookieJar: RihlaCookieJar,
    private val isConfiguredProvider: () -> Boolean,
    private val onCriticalError: ((operation: String, error: ApiError) -> Unit)? = null,
) {
    suspend fun getAppStatus(): ApiResult<AppStatusInfo> = safeRawCall(
        call = { api.getAppStatus() },
        transform = { CustomerExtensionParser.parseAppStatus(it) },
    )

    suspend fun checkAppVersion(currentVersion: String): ApiResult<AppVersionInfo> = safeRawCall(
        call = { api.getAppVersion(currentVersion) },
        transform = { CustomerExtensionParser.parseAppVersion(it) },
    )

    suspend fun submitErrorReport(report: QueuedErrorReport): ApiResult<ErrorReportResult> = safeRawCall(
        operation = "submit_error_report",
        reportErrors = false,
        call = {
            api.submitErrorReport(
                ErrorReportRequestDto(
                    message = report.message,
                    details = report.details.takeIf { it.isNotEmpty() },
                    occurredAt = report.occurredAt,
                    deviceType = report.deviceType,
                    deviceModel = report.deviceModel.takeIf { it.isNotBlank() },
                    osVersion = report.osVersion.takeIf { it.isNotBlank() },
                    appVersion = report.appVersion.takeIf { it.isNotBlank() },
                    screen = report.screen,
                    operation = report.operation,
                    errorCode = report.errorCode,
                ),
            )
        },
        transform = { CustomerExtensionParser.parseErrorReportResult(it) },
    )

    suspend fun getAndroidAppSettings(): ApiResult<AndroidAppSettings> = safeRawCall(
        call = { api.getAndroidAppSettings() },
        transform = { raw ->
            CustomerExtensionParser.parseAndroidAppSettings(raw).also { settings ->
                NetworkConfig.applyServerTimeouts(
                    connectSec = settings.connectTimeoutSeconds,
                    responseSec = settings.responseTimeoutSeconds,
                )
            }
        },
    )

    suspend fun getAndroidAppSections(): ApiResult<List<AppSectionItem>> = safeRawCall(
        call = { api.getAndroidAppSections() },
        transform = { CustomerExtensionParser.parseAppSections(it) },
    )

    suspend fun getAndroidAppHomeElements(): ApiResult<List<HomeBannerElement>> = safeRawCall(
        call = { api.getAndroidAppHome() },
        transform = { CustomerExtensionParser.parseHomeElements(it) },
    )

    suspend fun syncAndroidConfig(
        sinceRevision: Long,
        currentVersion: String,
        buildNumber: Int,
    ): ApiResult<com.example.domain.model.RemoteSyncBundle> = safeRawCall(
        call = { api.getAndroidAppSync(sinceRevision, currentVersion, buildNumber) },
        transform = { raw ->
            val bundle = CustomerExtensionParser.parseSyncBundle(raw)
            if (!bundle.upToDate) {
                sessionStorage.saveCachedRemoteConfigJson(raw)
                sessionStorage.saveCachedConfigRevision(bundle.configRevision)
                bundle.settings?.let { settings ->
                    NetworkConfig.applyServerTimeouts(
                        connectSec = settings.connectTimeoutSeconds,
                        responseSec = settings.responseTimeoutSeconds,
                    )
                    NetworkConfig.applySyncPolicy(
                        retryMax = settings.retryMaxAttempts,
                        syncIntervalMin = settings.syncIntervalMinutes,
                    )
                    if (settings.trustedApiHosts.isNotEmpty()) {
                        NetworkConfig.updateTrustedHosts(settings.trustedApiHosts)
                        sessionStorage.saveTrustedApiHosts(settings.trustedApiHosts.joinToString(","))
                    }
                    settings.apiUrlFallback?.takeIf { it.isNotBlank() }?.let { fb ->
                        NetworkConfig.validateDynamicCandidate(fb)?.let { validFb ->
                            sessionStorage.saveFallbackApiBaseUrl(validFb)
                        }
                    }
                }
            }
            sessionStorage.saveLastSyncAtMs(System.currentTimeMillis())
            bundle
        },
    )

    suspend fun loadCachedRemoteConfig(): com.example.domain.model.RemoteSyncBundle? {
        val raw = sessionStorage.getCachedRemoteConfigJson() ?: return null
        return runCatching { CustomerExtensionParser.parseSyncBundle(raw) }.getOrNull()
    }

    suspend fun getLastSyncAtMs(): Long = sessionStorage.getLastSyncAtMs()

    suspend fun getCachedConfigRevision(): Long = sessionStorage.getCachedConfigRevision()

    suspend fun hydrateDynamicConnection() {
        val active = sessionStorage.getActiveApiBaseUrl()
        val lastGood = sessionStorage.getLastKnownGoodApiBaseUrl()
        val fallback = sessionStorage.getFallbackApiBaseUrl()
        val hosts = sessionStorage.getTrustedApiHosts()
            ?.split(',')
            ?.map { it.trim() }
            ?.filter { it.isNotBlank() }
        NetworkConfig.hydrateDynamicConnection(
            activeUrl = active,
            lastGoodUrl = lastGood,
            fallbackUrl = fallback,
            hosts = hosts,
        )
    }

    suspend fun markCurrentBaseUrlHealthy() {
        val current = NetworkConfig.rawBaseUrl
        NetworkConfig.markCurrentAsLastKnownGood(current)
        sessionStorage.saveLastKnownGoodApiBaseUrl(current)
        sessionStorage.saveActiveApiBaseUrl(current)
    }

    suspend fun rollbackApiBaseUrl(): String {
        val safe = NetworkConfig.rollbackToSafeBaseUrl()
        sessionStorage.saveActiveApiBaseUrl(safe)
        return safe
    }

    suspend fun probeAndAdoptCandidateBaseUrl(candidateUrl: String?): Boolean {
        val validated = NetworkConfig.validateDynamicCandidate(candidateUrl) ?: return false
        if (validated.equals(NetworkConfig.rawBaseUrl, ignoreCase = true)) {
            markCurrentBaseUrlHealthy()
            return true
        }
        val probeOk = runCatching {
            val base = NetworkConfig.normalizedBaseUrlForRetrofit(validated)
            val healthUrl = "${base}index.php?route=health"
            val client = okhttp3.OkHttpClient.Builder()
                .connectTimeout(10, java.util.concurrent.TimeUnit.SECONDS)
                .readTimeout(10, java.util.concurrent.TimeUnit.SECONDS)
                .followRedirects(false)
                .followSslRedirects(false)
                .build()
            val req = okhttp3.Request.Builder()
                .url(healthUrl)
                .get()
                .header("Accept", "application/json")
                .build()
            kotlinx.coroutines.withContext(kotlinx.coroutines.Dispatchers.IO) {
                client.newCall(req).execute().use { resp ->
                    val bodyText = resp.body?.string().orEmpty()
                    val isJsonSuccess = Regex(""""success"\s*:\s*true""").containsMatchIn(bodyText)
                    val isHtmlChallenge = bodyText.contains("<html", ignoreCase = true)
                    resp.isSuccessful && isJsonSuccess && !isHtmlChallenge
                }
            }
        }.getOrDefault(false)
        if (probeOk && NetworkConfig.adoptValidatedBaseUrl(validated)) {
            NetworkConfig.markCurrentAsLastKnownGood(validated)
            sessionStorage.saveActiveApiBaseUrl(validated)
            sessionStorage.saveLastKnownGoodApiBaseUrl(validated)
            return true
        }
        return false
    }

    suspend fun getRegistrationSettings(): ApiResult<RegistrationSettings> = coroutineScope {
        val regDeferred = async {
            safeRawCall(
                call = { api.getRegistrationSettings() },
                transform = { CustomerExtensionParser.parseRegistrationSettings(it) },
            )
        }
        val sitePolicyDeferred = async {
            safeRawCall(
                call = { api.getSiteSettings() },
                transform = { CustomerExtensionParser.parseSiteSettingsPasswordPolicy(it) },
            )
        }

        val regResult = regDeferred.await()
        val sitePolicyResult = sitePolicyDeferred.await()

        val reg = (regResult as? ApiResult.Success)?.data
        val sitePolicy = (sitePolicyResult as? ApiResult.Success)?.data

        when {
            reg != null && sitePolicy != null -> {
                val useRegPolicy = reg.passwordPolicyCode.isNotBlank()
                val mergedPolicyCode = if (useRegPolicy) reg.passwordPolicyCode else sitePolicy.passwordPolicyCode
                val mergedMinLen = when {
                    useRegPolicy -> reg.passwordMinLength
                    sitePolicy.passwordPolicyCode.isNotBlank() -> sitePolicy.passwordMinLength
                    else -> reg.passwordMinLength
                }
                val mergedPolicyLoaded = useRegPolicy || sitePolicy.isPolicyLoadedFromServer || reg.isPolicyLoadedFromServer
                ApiResult.Success(
                    reg.copy(
                        passwordMinLength = mergedMinLen,
                        passwordPolicyCode = mergedPolicyCode,
                        passwordPolicyLabel = reg.passwordPolicyLabel.ifBlank { sitePolicy.passwordPolicyLabel },
                        passwordPolicyDescription = reg.passwordPolicyDescription.ifBlank { sitePolicy.passwordPolicyDescription },
                        isPolicyLoadedFromServer = mergedPolicyLoaded,
                    ),
                )
            }
            reg != null -> ApiResult.Success(reg)
            sitePolicy != null -> ApiResult.Success(sitePolicy)
            regResult is ApiResult.Error -> regResult
            sitePolicyResult is ApiResult.Error -> sitePolicyResult
            else -> ApiResult.Success(RegistrationSettings())
        }
    }

    suspend fun getPassengerFields(
        nationalityCode: String?,
        visaTypeId: String?,
        channel: String,
    ): ApiResult<List<PassengerFieldDef>> = safeRawCall(
        call = {
            api.getPassengerFields(
                nationalityCode = nationalityCode?.trim()?.takeIf { it.isNotEmpty() },
                visaTypeId = visaTypeId?.trim()?.takeIf { it.isNotEmpty() },
                channel = channel,
            )
        },
        transform = { CustomerExtensionParser.parsePassengerFields(it) },
    )

    suspend fun getVisaTypes(): ApiResult<List<VisaTypeOption>> = safeRawCall(
        call = { api.getVisaTypes() },
        transform = { CustomerExtensionParser.parseVisaTypes(it) },
    )

    suspend fun getPassportRules(): ApiResult<PassportRulesConfig> = safeRawCall(
        call = { api.getPassportRules() },
        transform = { CustomerExtensionParser.parsePassportRules(it) },
    )

    suspend fun getTicketTemplate(channel: String): ApiResult<TicketTemplate> = safeRawCall(
        call = { api.getTicketTemplate(channel) },
        transform = { CustomerExtensionParser.parseTicketTemplate(it) },
    )

    suspend fun getTimezones(): ApiResult<List<TimezoneOption>> = safeRawCall(
        call = { api.getTimezones() },
        transform = { CustomerExtensionParser.parseTimezones(it) },
    )

    suspend fun getLanguageContext(): ApiResult<LanguageContextInfo> = safeRawCall(
        call = { api.getLanguageContext() },
        transform = { CustomerExtensionParser.parseLanguageContext(it) },
    )

    suspend fun getCmsMenus(): ApiResult<List<CmsMenuItem>> = safeRawCall(
        call = { api.getCmsMenus() },
        transform = { CustomerExtensionParser.parseCmsMenus(it) },
    )

    suspend fun getCmsContactBranches(): ApiResult<List<CmsContactBranch>> = safeRawCall(
        call = { api.getCmsContactBranches() },
        transform = { CustomerExtensionParser.parseCmsContactBranches(it) },
    )

    suspend fun getTripDisplaySettings(): ApiResult<TripDisplaySettings> = safeRawCall(
        call = { api.getTripDisplayPublic() },
        transform = { CustomerExtensionParser.parseTripDisplaySettings(it) },
    )

    suspend fun getMyTimezone(): ApiResult<UserTimezoneInfo> = safeRawCall(
        call = { api.getMyTimezone() },
        transform = { raw ->
            CustomerExtensionParser.parseUserTimezone(raw).also { info ->
                sessionStorage.setTimezone(info.timezone)
            }
        },
    )

    suspend fun updateMyTimezone(timezone: String): ApiResult<UserTimezoneInfo> = safeRawCall(
        call = { api.updateMyTimezone(TimezoneUpdateRequestDto(timezone.trim())) },
        transform = { raw ->
            CustomerExtensionParser.parseUserTimezone(raw).also { info ->
                sessionStorage.setTimezone(info.timezone)
            }
        },
    )

    suspend fun getSavedPassengers(): ApiResult<List<SavedPassenger>> = safeRawCall(
        call = { api.getSavedPassengers() },
        transform = { CustomerExtensionParser.parseSavedPassengers(it) },
    )

    suspend fun getSavedPassenger(passengerId: String): ApiResult<SavedPassenger> = safeRawCall(
        call = { api.getSavedPassenger(passengerId) },
        transform = { raw ->
            CustomerExtensionParser.parseSavedPassengerEnvelope(raw)
                ?: throw ApiHttpException(ApiError.NotFound("المسافر غير موجود."))
        },
    )

    suspend fun createSavedPassenger(input: SavedPassengerUpsert): ApiResult<SavedPassenger> = safeRawCall(
        call = { api.createSavedPassenger(buildPassengerBody(input)) },
        transform = { raw ->
            CustomerExtensionParser.parseSavedPassengerEnvelope(raw)
                ?: throw ApiHttpException(ApiError.ServerError(500, "تعذر قراءة بيانات المسافر المحفوظ."))
        },
    )

    suspend fun updateSavedPassenger(
        passengerId: String,
        input: SavedPassengerUpsert,
    ): ApiResult<SavedPassenger> = safeRawCall(
        call = { api.updateSavedPassenger(passengerId, buildPassengerBody(input)) },
        transform = { raw ->
            CustomerExtensionParser.parseSavedPassengerEnvelope(raw)
                ?: throw ApiHttpException(ApiError.ServerError(500, "تعذر تحديث بيانات المسافر."))
        },
    )

    suspend fun deleteSavedPassenger(passengerId: String): ApiResult<Unit> {
        if (!isConfiguredProvider()) return ApiResult.Error(ApiError.UnconfiguredBackend())
        return try {
            val res = api.deleteSavedPassenger(passengerId)
            if (!res.isSuccessful) {
                val err = ApiErrorMapper.fromHttp(res.code(), res.errorBody()?.string())
                if (err is ApiError.SessionExpired) {
                    cookieJar.clear()
                    sessionStorage.clearSession()
                }
                ApiResult.Error(err)
            } else {
                ApiResult.Success(Unit)
            }
        } catch (t: Throwable) {
            ApiResult.Error(ApiErrorMapper.fromException(t))
        }
    }

    suspend fun uploadPassportDocument(
        bytes: ByteArray,
        fileName: String,
        mimeType: String,
        passengerId: String?,
        bookingId: String?,
    ): ApiResult<PassportDocument> = safeRawCall(
        call = {
            val mediaType = mimeType.toMediaTypeOrNull() ?: "image/jpeg".toMediaTypeOrNull()
            val part = MultipartBody.Part.createFormData(
                "file",
                fileName.ifBlank { "passport.jpg" },
                bytes.toRequestBody(mediaType),
            )
            val textMedia = "text/plain".toMediaTypeOrNull()
            val passengerPart = passengerId?.trim()?.takeIf { it.isNotEmpty() }?.toRequestBody(textMedia)
            val bookingPart = bookingId?.trim()?.takeIf { it.isNotEmpty() }?.toRequestBody(textMedia)
            api.uploadPassportDocument(
                file = part,
                passengerId = passengerPart,
                bookingId = bookingPart,
            )
        },
        transform = { CustomerExtensionParser.parsePassportDocument(it) },
    )

    suspend fun getMyDevices(): ApiResult<List<TrustedDeviceItem>> = safeRawCall(
        call = { api.getMyDevices() },
        transform = { CustomerExtensionParser.parseTrustedDevices(it) },
    )

    suspend fun checkDeviceStatus(): ApiResult<TrustedDeviceStatus> = safeRawCall(
        call = {
            val devId = sessionStorage.getDeviceIdentifier()
            api.getDeviceStatus(DeviceStatusRequestDto(deviceIdentifier = devId))
        },
        transform = { CustomerExtensionParser.parseDeviceStatus(it) },
    )

    suspend fun trustCurrentDevice(): ApiResult<TrustedDeviceTrustResult> = safeRawCall(
        call = {
            val devId = sessionStorage.getDeviceIdentifier()
            val modelName = "${Build.MANUFACTURER.orEmpty()} ${Build.MODEL.orEmpty()}".trim().ifBlank { "Android Device" }
            api.trustDevice(
                DeviceTrustRequestDto(
                    deviceIdentifier = devId,
                    deviceName = modelName.take(120),
                    deviceType = "mobile",
                    platform = "android",
                    operatingSystem = "Android ${Build.VERSION.RELEASE.orEmpty()}".trim(),
                    browser = "Rihla-Android",
                ),
            )
        },
        transform = { raw ->
            CustomerExtensionParser.parseDeviceTrustResult(raw).also { res ->
                if (res.trustToken.isNotBlank()) {
                    sessionStorage.saveTrustToken(res.trustToken)
                }
                sessionStorage.saveTrustExpiresAt(res.trustExpiresAt)
            }
        },
    )

    suspend fun untrustDevice(deviceIdentifier: String): ApiResult<Unit> {
        if (!isConfiguredProvider()) return ApiResult.Error(ApiError.UnconfiguredBackend())
        return try {
            val res = api.untrustDevice(DeviceStatusRequestDto(deviceIdentifier = deviceIdentifier))
            if (!res.isSuccessful) {
                val err = ApiErrorMapper.fromHttp(res.code(), res.errorBody()?.string())
                if (err is ApiError.SessionExpired) {
                    cookieJar.clear()
                    sessionStorage.clearSession()
                }
                ApiResult.Error(err)
            } else {
                if (deviceIdentifier == sessionStorage.getDeviceIdentifier()) {
                    sessionStorage.saveTrustToken(null)
                    sessionStorage.saveTrustExpiresAt(null)
                }
                ApiResult.Success(Unit)
            }
        } catch (t: Throwable) {
            ApiResult.Error(ApiErrorMapper.fromException(t))
        }
    }

    private fun buildPassengerBody(input: SavedPassengerUpsert): Map<String, Any?> {
        val map = linkedMapOf<String, Any?>(
            "full_name_ar" to input.fullNameAr.trim(),
            "gender" to input.gender.apiValue,
            "phone_country_code" to input.phoneCountryCode.trim(),
            "phone" to input.phone.trim(),
            "birth_date" to Validators.normalizeAsciiDate(input.birthDate).takeIf { it.isNotEmpty() },
            "birth_place" to input.birthPlace.trim().takeIf { it.isNotEmpty() },
            "passport_issue_date" to Validators.normalizeAsciiDate(input.passportIssueDate).takeIf { it.isNotEmpty() },
            "passport_issue_place" to input.passportIssuePlace.trim().takeIf { it.isNotEmpty() },
            "nationality" to input.nationalityCode.trim().takeIf { it.isNotEmpty() },
            "visa_type" to input.visaTypeId.trim().takeIf { it.isNotEmpty() },
            "visa_number" to input.visaNumber.trim().takeIf { it.isNotEmpty() },
            "passport_image" to input.passportImagePath?.trim()?.takeIf { it.isNotEmpty() },
            "consent_save" to if (input.consentSave) 1 else 0,
        )
        input.passportNumber?.trim()?.takeIf { it.isNotEmpty() }?.let {
            map["passport_number"] = it
        }
        input.dynamicFields.forEach { (key, value) ->
            val trimmedKey = key.trim()
            if (trimmedKey.isNotEmpty() &&
                !PassengerFieldSchema.isCanonicalKey(trimmedKey) &&
                !map.containsKey(trimmedKey) &&
                value.isNotBlank()
            ) {
                map[trimmedKey] = value.trim()
            }
        }
        return map
    }

    private suspend inline fun <T> safeRawCall(
        operation: String = "config_request",
        reportErrors: Boolean = true,
        crossinline call: suspend () -> Response<ResponseBody>,
        crossinline transform: suspend (String) -> T,
    ): ApiResult<T> {
        if (!isConfiguredProvider()) return ApiResult.Error(ApiError.UnconfiguredBackend())
        return try {
            val response = call()
            if (!response.isSuccessful) {
                throw ApiHttpException(ApiErrorMapper.fromHttp(response.code(), response.errorBody()?.string()))
            }
            val raw = response.body()?.string().orEmpty()
            ApiResult.Success(transform(raw))
        } catch (ex: ApiHttpException) {
            if (ex.error is ApiError.SessionExpired) {
                cookieJar.clear()
                sessionStorage.clearSession()
            }
            if (reportErrors && ex.error is ApiError.ServerError) {
                onCriticalError?.invoke(operation, ex.error)
            }
            ApiResult.Error(ex.error)
        } catch (t: Throwable) {
            val mapped = ApiErrorMapper.fromException(t)
            if (reportErrors && mapped is ApiError.Unknown) {
                onCriticalError?.invoke(operation, mapped)
            }
            ApiResult.Error(mapped)
        }
    }

    private class ApiHttpException(val error: ApiError) : Exception(error.userMessage)
}
