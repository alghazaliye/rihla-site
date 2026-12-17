package com.example

import com.example.core.network.ApiError
import com.example.core.network.ApiErrorMapper
import com.example.core.network.ApiResult
import com.example.core.network.ErrorReportQueueManager
import com.example.core.network.RetrofitProvider
import com.example.core.network.RihlaAuthCsrfInterceptor
import com.example.core.network.RihlaCookieJar
import com.example.core.security.SessionStorage
import com.example.core.validation.Validators
import com.example.data.remote.RihlaApiService
import com.example.data.remote.dto.CustomerExtensionParser
import com.example.data.repository.LoginOutcome
import com.example.data.repository.RihlaRepository
import com.example.data.repository.RihlaRepositoryImpl
import com.example.domain.model.AndroidAppSettings
import com.example.domain.model.AppLanguage
import com.example.domain.model.AppStatusInfo
import com.example.domain.model.AppUpdateType
import com.example.domain.model.AppVersionInfo
import com.example.domain.model.BookingRecord
import com.example.domain.model.BookingStatus
import com.example.domain.model.CityOption
import com.example.domain.model.CountryOption
import com.example.domain.model.CanonicalPassengerField
import com.example.domain.model.OtpChallenge
import com.example.domain.model.OtpChannel
import com.example.domain.model.OtpPurpose
import com.example.domain.model.PassengerFieldDef
import com.example.domain.model.PassengerFieldSchema
import com.example.domain.model.PassengerFieldType
import com.example.domain.model.PassengerForm
import com.example.domain.model.PassengerGender
import com.example.domain.model.PaymentChannelOption
import com.example.domain.model.RegistrationSettings
import com.example.domain.model.SavedPassengerUpsert
import com.example.domain.model.SeatMap
import com.example.domain.model.ThemeMode
import com.example.domain.model.TicketRecord
import com.example.domain.model.TripDetail
import com.example.domain.model.TripSummary
import com.example.domain.model.UserProfile
import com.example.domain.model.UserTimezoneInfo
import androidx.compose.ui.graphics.luminance
import com.example.ui.theme.rihlaSemanticColorsForTheme
import com.example.ui.viewmodel.RihlaAppViewModel
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.test.StandardTestDispatcher
import kotlinx.coroutines.test.advanceUntilIdle
import kotlinx.coroutines.test.resetMain
import kotlinx.coroutines.test.runTest
import kotlinx.coroutines.test.setMain
import okhttp3.Interceptor
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Protocol
import okhttp3.Response
import okhttp3.ResponseBody.Companion.toResponseBody
import okio.Buffer
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import retrofit2.Retrofit
import retrofit2.converter.moshi.MoshiConverterFactory

@OptIn(ExperimentalCoroutinesApi::class)
class CustomerApiExtensionsTest {

    private val testDispatcher = StandardTestDispatcher()

    @Before
    fun setup() {
        Dispatchers.setMain(testDispatcher)
    }

    @After
    fun tearDown() {
        Dispatchers.resetMain()
    }

    private data class RecordedCall(
        val method: String,
        val route: String?,
        val queryParams: Map<String, String?>,
        val authorization: String?,
        val csrfHeader: String?,
        val deviceIdHeader: String?,
        val bodyText: String,
    )

    private class InMemorySessionStorage : SessionStorage {
        private val lang = MutableStateFlow(AppLanguage.ARABIC)
        private val theme = MutableStateFlow(ThemeMode.DARK)
        private val tz = MutableStateFlow("Asia/Riyadh")
        private val onboarding = MutableStateFlow(false)

        var bearerToken: String? = "bearer-test-token"
        var csrfToken: String? = "csrf-test-token"
        var cookieHeader: String? = null
        var trustToken: String? = "trust-xyz"
        var trustExpiresAt: String? = null
        var deviceId: String = "android-dev-123"

        override val languageFlow: Flow<AppLanguage> = lang
        override suspend fun getLanguage(): AppLanguage = lang.value
        override suspend fun setLanguage(language: AppLanguage) { lang.value = language }

        override val themeModeFlow: Flow<ThemeMode> = theme
        override suspend fun setThemeMode(mode: ThemeMode) { theme.value = mode }

        override val timezoneFlow: Flow<String> = tz
        override suspend fun getTimezone(): String = tz.value
        override suspend fun setTimezone(timezone: String) { tz.value = timezone }

        override val onboardingSeenFlow: Flow<Boolean> = onboarding
        override suspend fun isOnboardingSeen(): Boolean = onboarding.value
        override suspend fun setOnboardingSeen(seen: Boolean) { onboarding.value = seen }

        override suspend fun saveBearerToken(token: String?) { bearerToken = token }
        override suspend fun getBearerToken(): String? = bearerToken

        override suspend fun saveCsrfToken(token: String?) { csrfToken = token }
        override suspend fun getCsrfToken(): String? = csrfToken

        override suspend fun saveCookieHeader(cookieHeader: String?) { this.cookieHeader = cookieHeader }
        override suspend fun getCookieHeader(): String? = cookieHeader

        override suspend fun saveTrustToken(token: String?) { trustToken = token }
        override suspend fun getTrustToken(): String? = trustToken

        override suspend fun saveTrustExpiresAt(expiresAt: String?) { trustExpiresAt = expiresAt }
        override suspend fun getTrustExpiresAt(): String? = trustExpiresAt

        override suspend fun getDeviceIdentifier(): String = deviceId

        override suspend fun clearSession() {
            bearerToken = null
            csrfToken = null
            cookieHeader = null
        }
    }

    private fun buildWireRepo(
        storage: InMemorySessionStorage = InMemorySessionStorage(),
        handler: (RecordedCall) -> Pair<Int, String>,
    ): Pair<RihlaRepositoryImpl, MutableList<RecordedCall>> {
        val calls = mutableListOf<RecordedCall>()
        val cookieJar = RihlaCookieJar(storage)

        val mockInterceptor = Interceptor { chain ->
            val req = chain.request()
            val buf = Buffer()
            req.body?.writeTo(buf)
            val params = req.url.queryParameterNames.associateWith { name -> req.url.queryParameter(name) }
            val rec = RecordedCall(
                method = req.method,
                route = req.url.queryParameter("route"),
                queryParams = params,
                authorization = req.header("Authorization"),
                csrfHeader = req.header("X-CSRF-Token"),
                deviceIdHeader = req.header("X-Device-ID"),
                bodyText = buf.readUtf8(),
            )
            calls.add(rec)
            val (code, json) = handler(rec)
            Response.Builder()
                .request(req)
                .protocol(Protocol.HTTP_1_1)
                .code(code)
                .message(if (code in 200..299) "OK" else "ERR")
                .body(json.toResponseBody("application/json".toMediaType()))
                .build()
        }

        val client = OkHttpClient.Builder()
            .cookieJar(cookieJar)
            .addInterceptor(
                RihlaAuthCsrfInterceptor(
                    sessionStorage = storage,
                    baseUrlProvider = { "http://100.88.166.4:8081/rihla-site/api/v1/index.php" },
                    normalizedBaseProvider = { "http://100.88.166.4:8081/rihla-site/api/v1/" },
                ),
            )
            .addInterceptor(mockInterceptor)
            .build()

        val api = Retrofit.Builder()
            .baseUrl("http://100.88.166.4:8081/rihla-site/api/v1/")
            .client(client)
            .addConverterFactory(MoshiConverterFactory.create(RetrofitProvider.createMoshi()))
            .build()
            .create(RihlaApiService::class.java)

        val repo = RihlaRepositoryImpl(
            api = api,
            sessionStorage = storage,
            cookieJar = cookieJar,
            isConfiguredProvider = { true },
        )
        return repo to calls
    }

    @Test
    fun `api error mapper extracts nested details fields and error codes`() {
        val raw = """
            {
              "success": false,
              "code": "VALIDATION_FAILED",
              "message": "يرجى مراجعة الحقول المطلوبة",
              "details": {
                "fields": {
                  "passport_number": "صيغة رقم الجواز غير صحيحة",
                  "visa_number": "رقم التأشيرة مطلوب"
                }
              }
            }
        """.trimIndent()
        val mapped = ApiErrorMapper.fromHttp(422, raw)
        assertTrue(mapped is ApiError.ValidationError)
        val validation = mapped as ApiError.ValidationError
        assertEquals("VALIDATION_FAILED", validation.serverCode)
        assertEquals("صيغة رقم الجواز غير صحيحة", validation.fieldErrors["passport_number"])
        assertEquals("رقم التأشيرة مطلوب", validation.fieldErrors["visa_number"])
    }

    @Test
    fun `customer extension parsers handle sections 12 to 16 and php empty array fallback`() {
        val status = CustomerExtensionParser.parseAppStatus(
            """{"data":{"maintenance_mode":true,"maintenance_message":"صيانة","app_name":"رِحلة","trusted_device_policy":{"trusted_devices_enabled":true,"trust_days":45,"require_otp_new_device":true}}}""",
        )
        assertTrue(status.maintenanceMode)
        assertEquals("صيانة", status.maintenanceMessage)
        assertTrue(status.trustedDevicePolicy.trustedDevicesEnabled)
        assertEquals(45, status.trustedDevicePolicy.trustDays)

        val version = CustomerExtensionParser.parseAppVersion(
            """{"data":{"version":{"update_type":"forced","latest_version":"2.1.0","force_update":true,"update_url":"https://rihla.example/app"}}}""",
        )
        assertTrue(version.isForced)
        assertEquals("2.1.0", version.latestVersion)

        // PHP empty associative array [] for rules/details should not crash
        val emptyFields = CustomerExtensionParser.parsePassengerFields("""{"data":[]}""")
        assertTrue(emptyFields.isEmpty())

        val fields = CustomerExtensionParser.parsePassengerFields(
            """{"data":{"items":[{"id":"f1","field_key":"sponsor_code","name_ar":"رمز الكفيل","field_type":"text","is_required":true,"show_on_app":true,"min_length":4}]}}""",
        )
        assertEquals(1, fields.size)
        assertEquals("sponsor_code", fields.first().fieldKey)
        assertTrue(fields.first().isRequired)

        val savedList = CustomerExtensionParser.parseSavedPassengers(
            """{"data":{"items":[{"id":"sp1","full_name_ar":"أحمد علي","gender":"male","phone":"+967771234567","passport_number":"SECRET123","passport_number_masked":"A***89","nationality_code":"YE","has_passport_image":true}]}}""",
        )
        assertEquals(1, savedList.size)
        assertEquals("A***89", savedList.first().passportNumberMasked)
        assertTrue(savedList.first().hasPassportImage)
    }

    @Test
    fun `validators validate passport rules, attachments, and dynamic fields`() {
        val rulesJson = """
            {"data":{"rules":{"general":{"min_length":5,"max_length":15},"by_country":[{"country_code":"SA","is_enabled":true,"min_length":8,"max_length":9,"regex":"^[A-Z][0-9]{7,8}$","error_message_ar":"صيغة جواز سعودي غير صحيحة"}]}}}
        """.trimIndent()
        val rules = CustomerExtensionParser.parsePassportRules(rulesJson)

        assertNotNull(Validators.validatePassportWithRules("1234", "SA", rules, isArabic = true))
        assertNull(Validators.validatePassportWithRules("A1234567", "SA", rules, isArabic = true))
        assertNull(Validators.validatePassportWithRules("", "SA", rules, isArabic = true, allowEmptyIfMasked = true))

        assertNull(Validators.validatePassportDocumentAttachment("application/pdf", 1024L, isArabic = true))
        assertNotNull(Validators.validatePassportDocumentAttachment("application/x-msdownload", 1024L, isArabic = true))
        assertNotNull(Validators.validatePassportDocumentAttachment("image/jpeg", 0L, isArabic = true))

        val numField = PassengerFieldDef(
            id = "f-age",
            fieldKey = "companions",
            nameAr = "المرافقون",
            fieldType = PassengerFieldType.NUMBER,
            isRequired = true,
            minValue = 1.0,
            maxValue = 5.0,
        )
        assertNotNull(Validators.validateDynamicPassengerField(numField, "", isArabic = true))
        assertNotNull(Validators.validateDynamicPassengerField(numField, "9", isArabic = true))
        assertNull(Validators.validateDynamicPassengerField(numField, "2", isArabic = true))
    }

    @Test
    fun `error report sanitizer strips secrets and pii tokens`() {
        val report = ErrorReportQueueManager.buildSanitizedReport(
            message = "Checkout failed",
            screen = "review_payment",
            operation = "submitBooking",
            errorCode = "HTTP_500",
            details = mapOf(
                "password" to "mySecretPass",
                "Authorization" to "Bearer 12345",
                "passport_number" to "P998877",
                "csrf_token" to "abc",
                "trip_id" to "trip-10",
            ),
        )
        assertFalse(report.details.containsKey("password"))
        assertFalse(report.details.containsKey("Authorization"))
        assertFalse(report.details.containsKey("passport_number"))
        assertFalse(report.details.containsKey("csrf_token"))
        assertEquals("trip-10", report.details["trip_id"])
    }

    @Test
    fun `wire contract covers lifecycle, settings, saved passengers, passport upload, devices, timezone, and filtered tickets`() = runTest {
        val (repo, calls) = buildWireRepo { req ->
            when (req.route) {
                "app/status" -> 200 to """{"success":true,"data":{"maintenance_mode":false,"app_name":"رِحلة"}}"""
                "app/version" -> 200 to """{"success":true,"data":{"version":{"update_type":"optional","latest_version":"1.2.0","update_url":"https://rihla.example/dl"}}}"""
                "settings/android-app" -> 200 to """{"success":true,"data":{"settings":{"app_name":"رِحلة","connect_timeout_seconds":15,"response_timeout_seconds":25}}}"""
                "settings/passenger-fields" -> 200 to """{"success":true,"data":{"items":[{"id":"1","field_key":"residence_no","name_ar":"رقم الإقامة","field_type":"text","is_required":false}]}}"""
                "me/passengers" -> if (req.method == "POST") {
                    201 to """{"success":true,"data":{"passenger":{"id":"sp-new","full_name_ar":"خالد","gender":"male","phone":"771122334","passport_number_masked":"P***89"}}}"""
                } else {
                    200 to """{"success":true,"data":{"items":[{"id":"sp-1","full_name_ar":"سارة","gender":"female","phone":"771122334","passport_number_masked":"P***12"}]}}"""
                }
                "documents/passport" -> 200 to """{"success":true,"data":{"document":{"path":"uploads/passports/doc.pdf","mime_type":"application/pdf","size":4}}}"""
                "me/devices/trust" -> 200 to """{"success":true,"data":{"device":{"device_identifier":"android-dev-123","trust_token":"tok-1"}}}"""
                "me/devices" -> 200 to """{"success":true,"data":{"items":[{"id":"dev1","device_identifier":"android-dev-123","device_name":"Pixel","is_trusted":true}]}}"""
                "me/timezone" -> 200 to """{"success":true,"data":{"timezone":"Asia/Aden","source":"account"}}"""
                "tickets" -> 200 to """{"success":true,"data":{"items":[{"id":"tk-1","ticket_number":"T-100","booking_id":"b-1","qr_payload":"QR-1","passenger_name":"سارة","seat_number":"1","route_summary":"عدن - صنعاء","departure_time":"08:00","issued_at":"2026-12-01","status":"active"}]}}"""
                else -> 200 to """{"success":true,"data":{"items":[]}}"""
            }
        }

        assertTrue(repo.getAppStatus() is ApiResult.Success)
        val ver = repo.checkAppVersion("1.0.0")
        assertTrue(ver is ApiResult.Success && ver.data.updateType == AppUpdateType.OPTIONAL)
        assertTrue(repo.getAndroidAppSettings() is ApiResult.Success)
        assertTrue(repo.getPassengerFields(nationalityCode = "YE", visaTypeId = "v1") is ApiResult.Success)

        val createdPassenger = repo.createSavedPassenger(
            SavedPassengerUpsert(
                fullNameAr = "خالد",
                gender = PassengerGender.MALE,
                phoneCountryCode = "+967",
                phone = "771122334",
                passportNumber = "P1234589",
            ),
        )
        assertTrue(createdPassenger is ApiResult.Success)
        assertEquals("P***89", (createdPassenger as ApiResult.Success).data.passportNumberMasked)

        val docRes = repo.uploadPassportDocument(byteArrayOf(1, 2, 3, 4), "doc.pdf", "application/pdf", passengerId = "sp-new")
        assertTrue(docRes is ApiResult.Success)
        assertEquals("uploads/passports/doc.pdf", (docRes as ApiResult.Success).data.path)

        assertTrue(repo.trustCurrentDevice() is ApiResult.Success)
        assertTrue(repo.getMyDevices() is ApiResult.Success)
        assertTrue(repo.updateMyTimezone("Asia/Aden") is ApiResult.Success)

        val filteredTickets = repo.getTicketsFiltered(
            status = "active",
            bookingDateFrom = "2026-12-01",
            bookingDateTo = "2026-12-31",
            travelDateFrom = "2026-12-10",
            travelDateTo = "2026-12-20",
        )
        assertTrue(filteredTickets is ApiResult.Success)
        val ticketsCall = calls.last { it.route == "tickets" }
        assertEquals("active", ticketsCall.queryParams["ticket_status"])
        assertEquals("2026-12-01", ticketsCall.queryParams["booking_date_from"])
        assertEquals("2026-12-31", ticketsCall.queryParams["booking_date_to"])
        assertEquals("2026-12-10", ticketsCall.queryParams["travel_date_from"])
        assertEquals("2026-12-20", ticketsCall.queryParams["travel_date_to"])
        assertEquals("android-dev-123", ticketsCall.deviceIdHeader)
    }

    @Test
    fun `app viewmodel handles maintenance, force update, optional dismiss, onboarding, and timezone`() = runTest {
        val repo = AppLifecycleFakeRepo()
        repo.appStatus = AppStatusInfo(maintenanceMode = true, maintenanceMessage = "تحديث الخادم", appName = "رِحلة")
        repo.appVersion = AppVersionInfo(updateType = AppUpdateType.OPTIONAL, latestVersion = "2.0.0")
        repo.appSettings = AndroidAppSettings(appName = "رِحلة")

        val vm = RihlaAppViewModel(repo)
        advanceUntilIdle()

        assertTrue(vm.appStatus.value.maintenanceMode)
        assertEquals("تحديث الخادم", vm.appStatus.value.maintenanceMessage)
        assertTrue(vm.appVersion.value.isOptional)

        vm.dismissOptionalUpdate()
        assertTrue(vm.optionalUpdateDismissed.value)

        vm.markOnboardingSeen()
        advanceUntilIdle()
        assertTrue(repo.onboardingSeenValue)

        vm.updateTimezone("Asia/Aden", isArabic = true)
        advanceUntilIdle()
        assertEquals("Asia/Aden", vm.currentTimezone.value)
        assertNotNull(vm.timezoneMessage.value)
    }

    @Test
    fun `semantic palette switches trip card and form surfaces cleanly between dark and light themes`() {
        val light = rihlaSemanticColorsForTheme(darkTheme = false)
        val dark = rihlaSemanticColorsForTheme(darkTheme = true)

        assertFalse(light.isDarkPalette)
        assertTrue(dark.isDarkPalette)
        assertTrue(light.tripCardSurface.luminance() > 0.8f)
        assertTrue(dark.tripCardSurface.luminance() < 0.2f)
        assertTrue(light.tripCardTextPrimary.luminance() < 0.2f)
        assertTrue(dark.tripCardTextPrimary.luminance() > 0.8f)
        assertTrue(light.seatCanvasBg.luminance() > 0.8f)
        assertTrue(light.formFieldBg.luminance() > 0.8f)
    }

    @Test
    fun `server password policies optional numeric normal medium and complex ignore stale min lengths and generate requirements`() {
        val optionalFromSite = CustomerExtensionParser.parseSiteSettingsPasswordPolicy(
            """{"data":{"settings":{"password_policy":"optional","password_min_length":10}}}""",
        )
        assertNotNull(optionalFromSite)
        assertEquals("optional", optionalFromSite!!.passwordPolicyCode)
        assertEquals(0, optionalFromSite.effectiveMinLength())
        assertTrue(optionalFromSite.isPolicyLoadedFromServer)
        assertNull(Validators.validatePasswordWithPolicy("1", optionalFromSite, isArabic = true))
        assertNull(Validators.validatePasswordWithPolicy("abc", optionalFromSite, isArabic = true))
        assertNull(Validators.validatePasswordWithPolicy("س", optionalFromSite, isArabic = true))
        assertNotNull(Validators.validatePasswordWithPolicy("", optionalFromSite, isArabic = true))
        val optionalReqs = optionalFromSite.passwordPolicyRequirements("1", isArabic = true)
        assertEquals(1, optionalReqs.size)
        assertTrue(optionalReqs.first().isMet)

        val numericFromReg = CustomerExtensionParser.parseRegistrationSettings(
            """{"data":{"settings":{"password_policy":"numeric","password_min_length":10}}}""",
        )
        assertEquals("numeric", numericFromReg.passwordPolicyCode)
        assertEquals(0, numericFromReg.effectiveMinLength())
        assertNull(Validators.validatePasswordWithPolicy("12", numericFromReg, isArabic = true))
        assertNotNull(Validators.validatePasswordWithPolicy("12a", numericFromReg, isArabic = true))

        val normalPolicy = CustomerExtensionParser.parseRegistrationSettings(
            """{"data":{"settings":{"password_policy":{"code":"normal","min_length":6}}}}""",
        )
        assertEquals(6, normalPolicy.effectiveMinLength())
        assertNotNull(Validators.validatePasswordWithPolicy("12345", normalPolicy, isArabic = true))
        assertNull(Validators.validatePasswordWithPolicy("123456", normalPolicy, isArabic = true))

        val mediumPolicy = RegistrationSettings(passwordPolicyCode = "medium", passwordMinLength = 8, isPolicyLoadedFromServer = true)
        assertNotNull(Validators.validatePasswordWithPolicy("12345678", mediumPolicy, isArabic = true))
        assertNull(Validators.validatePasswordWithPolicy("abcd1234", mediumPolicy, isArabic = true))

        val complexPolicy = RegistrationSettings(passwordPolicyCode = "complex", passwordMinLength = 10, isPolicyLoadedFromServer = true)
        assertNotNull(Validators.validatePasswordWithPolicy("abcd123456", complexPolicy, isArabic = true))
        assertNull(Validators.validatePasswordWithPolicy("Abcd1234!@", complexPolicy, isArabic = true))
    }

    @Test
    fun `passenger field schema filters out duplicate canonical fields and saved passenger strips metadata keys`() {
        val parsedFields = CustomerExtensionParser.parsePassengerFields(
            """
            {
              "data": {
                "items": [
                  {"id":"1","field_key":"full_name_ar","name_ar":"الاسم الكامل","is_active":true,"show_on_app":true,"is_required":true,"sort_order":1},
                  {"id":"2","field_key":"full_name","name_ar":"الاسم مكرر","is_active":true,"show_on_app":true,"is_required":false,"sort_order":2},
                  {"id":"3","field_key":"phone","name_ar":"الهاتف","is_active":true,"show_on_app":true,"is_required":false,"sort_order":3},
                  {"id":"4","field_key":"passport_number","name_ar":"رقم الجواز","is_active":false,"show_on_app":true,"is_required":false,"sort_order":4},
                  {"id":"5","field_key":"nationality","name_ar":"الجنسية","is_active":true,"show_on_app":true,"is_required":true,"sort_order":5},
                  {"id":"6","field_key":"visa_type","name_ar":"التأشيرة","is_active":true,"show_on_app":true,"is_required":false,"sort_order":6},
                  {"id":"7","field_key":"passport_image","name_ar":"صورة الجواز","is_active":true,"show_on_app":false,"is_required":false,"sort_order":7},
                  {"id":"8","field_key":"consent_save","name_ar":"حفظ","is_active":true,"show_on_app":true,"is_required":false,"sort_order":8},
                  {"id":"9","field_key":"sponsor_code","name_ar":"رمز الكفيل","is_active":true,"show_on_app":true,"is_required":true,"sort_order":9}
                ]
              }
            }
            """.trimIndent(),
        )

        val customOnly = PassengerFieldSchema.customAppFields(parsedFields)
        assertEquals(listOf("sponsor_code"), customOnly.map { it.fieldKey })
        assertTrue(PassengerFieldSchema.isCanonicalVisible(parsedFields, CanonicalPassengerField.FULL_NAME_AR))
        assertFalse(PassengerFieldSchema.isCanonicalVisible(parsedFields, CanonicalPassengerField.PASSPORT_NUMBER))
        assertFalse(PassengerFieldSchema.isCanonicalVisible(parsedFields, CanonicalPassengerField.PASSPORT_IMAGE))
        assertFalse(PassengerFieldSchema.isCanonicalRequired(parsedFields, CanonicalPassengerField.PHONE, defaultRequired = true))

        val saved = CustomerExtensionParser.parseSavedPassengers(
            """
            {
              "data": {
                "items": [
                  {
                    "id": "sp-99",
                    "full_name_ar": "خالد سعيد",
                    "gender": "male",
                    "phone": "771234567",
                    "nationality": "YE",
                    "visa_type": "visit",
                    "updated_at": "2026-12-10",
                    "sponsor_code": "SP-100",
                    "dynamic_fields": {
                      "nationality": "YE",
                      "visa_type": "visit",
                      "sponsor_code": "SP-100"
                    }
                  }
                ]
              }
            }
            """.trimIndent(),
        )
        assertEquals(1, saved.size)
        assertEquals(mapOf("sponsor_code" to "SP-100"), saved.first().dynamicFields)
    }

    private class AppLifecycleFakeRepo : RihlaRepository {
        private val lang = MutableStateFlow(AppLanguage.ARABIC)
        override val languageFlow: Flow<AppLanguage> = lang
        private val theme = MutableStateFlow(ThemeMode.DARK)
        override val themeModeFlow: Flow<ThemeMode> = theme
        private val tz = MutableStateFlow("Asia/Riyadh")
        override val timezoneFlow: Flow<String> = tz
        private val onboarding = MutableStateFlow(false)
        override val onboardingSeenFlow: Flow<Boolean> = onboarding

        var onboardingSeenValue = false
        var appStatus = AppStatusInfo()
        var appVersion = AppVersionInfo()
        var appSettings = AndroidAppSettings()

        override suspend fun setLanguage(language: AppLanguage) { lang.value = language }
        override suspend fun setThemeMode(mode: ThemeMode) { theme.value = mode }
        override suspend fun setOnboardingSeen(seen: Boolean) {
            onboardingSeenValue = seen
            onboarding.value = seen
        }

        override suspend fun checkHealth(): ApiResult<Boolean> = ApiResult.Success(true)
        override suspend fun getCurrentUser(): ApiResult<UserProfile> = ApiResult.Success(
            UserProfile("u1", "مستخدم", email = "u@rihla.test"),
        )
        override suspend fun getAppStatus(): ApiResult<AppStatusInfo> = ApiResult.Success(appStatus)
        override suspend fun checkAppVersion(currentVersion: String): ApiResult<AppVersionInfo> = ApiResult.Success(appVersion)
        override suspend fun getAndroidAppSettings(): ApiResult<AndroidAppSettings> = ApiResult.Success(appSettings)
        override suspend fun updateMyTimezone(timezone: String): ApiResult<UserTimezoneInfo> {
            tz.value = timezone
            return ApiResult.Success(UserTimezoneInfo(timezone = timezone))
        }

        override suspend fun login(identifier: String, password: String): ApiResult<LoginOutcome> = ApiResult.Error(ApiError.Unknown())
        override suspend fun register(fullName: String, phoneCountryCode: String, phone: String, countryId: String, cityId: String, email: String, password: String): ApiResult<LoginOutcome> = ApiResult.Error(ApiError.Unknown())
        override suspend fun getOtpChannels(): ApiResult<List<OtpChannel>> = ApiResult.Success(emptyList())
        override suspend fun requestOtp(identifier: String, purpose: OtpPurpose, channel: String?): ApiResult<OtpChallenge> = ApiResult.Error(ApiError.Unknown())
        override suspend fun resendOtp(challengeId: String, channel: String): ApiResult<OtpChallenge> = ApiResult.Error(ApiError.Unknown())
        override suspend fun verifyOtp(challengeId: String, code: String, purpose: OtpPurpose): ApiResult<UserProfile?> = ApiResult.Error(ApiError.Unknown())
        override suspend fun requestPasswordRecovery(identifier: String): ApiResult<OtpChallenge> = ApiResult.Error(ApiError.Unknown())
        override suspend fun resetPassword(challengeId: String, newPassword: String): ApiResult<Unit> = ApiResult.Success(Unit)
        override suspend fun updateProfile(fullName: String, email: String, phoneCountryCode: String, phone: String, newPassword: String?): ApiResult<UserProfile> = ApiResult.Error(ApiError.Unknown())
        override suspend fun uploadProfileImage(bytes: ByteArray, fileName: String, mimeType: String): ApiResult<UserProfile> = ApiResult.Error(ApiError.Unknown())
        override suspend fun logout() {}
        override suspend fun getCountries(): ApiResult<List<CountryOption>> = ApiResult.Success(emptyList())
        override suspend fun getCities(countryId: String?): ApiResult<List<CityOption>> = ApiResult.Success(emptyList())
        override suspend fun getUpcomingTrips(limit: Int): ApiResult<List<TripSummary>> = ApiResult.Success(emptyList())
        override suspend fun searchTrips(originCityId: String, destinationCityId: String, date: String, passengers: Int): ApiResult<List<TripSummary>> = ApiResult.Success(emptyList())
        override suspend fun getTripDetail(tripId: String): ApiResult<TripDetail> = ApiResult.Error(ApiError.NotFound())
        override suspend fun getSeatMap(tripId: String, segmentId: String?): ApiResult<SeatMap> = ApiResult.Error(ApiError.NotFound())
        override suspend fun getPaymentChannels(): ApiResult<List<PaymentChannelOption>> = ApiResult.Success(emptyList())
        override suspend fun createBooking(tripId: String, segmentId: String?, seatIds: List<String>, passengers: List<PassengerForm>, paymentChannelCode: String?, bankAccountId: String?, transferReference: String?): ApiResult<BookingRecord> = ApiResult.Error(ApiError.Unknown())
        override suspend fun getBookings(): ApiResult<List<BookingRecord>> = ApiResult.Success(emptyList())
        override suspend fun getBookingDetail(bookingId: String): ApiResult<BookingRecord> = ApiResult.Error(ApiError.NotFound())
        override suspend fun cancelBooking(bookingId: String, reason: String?): ApiResult<BookingRecord> = ApiResult.Error(ApiError.Unknown())
        override suspend fun submitPaymentProof(bookingId: String, paymentChannelCode: String?, bankAccountId: String?, transferReference: String?, receiptBytes: ByteArray?, receiptFileName: String?, receiptMimeType: String?): ApiResult<BookingRecord> = ApiResult.Error(ApiError.Unknown())
        override suspend fun getTickets(): ApiResult<List<TicketRecord>> = ApiResult.Success(emptyList())
        override suspend fun getTicketDetail(ticketId: String): ApiResult<TicketRecord> = ApiResult.Error(ApiError.NotFound())
        override suspend fun getNotifications(): ApiResult<List<com.example.domain.model.AppNotification>> = ApiResult.Success(emptyList())
        override suspend fun markNotificationRead(notificationId: String): ApiResult<Unit> = ApiResult.Success(Unit)
    }
}
