package com.example

import com.example.core.config.NetworkConfig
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
import com.example.domain.model.AppSectionDestination
import com.example.domain.model.AppSectionItem
import com.example.domain.model.AppSectionVisibilityHelper
import com.example.domain.model.AppStatusInfo
import com.example.domain.model.AppUpdateType
import com.example.domain.model.AppVersionInfo
import com.example.domain.model.BookingRecord
import com.example.domain.model.BookingStatus
import com.example.domain.model.CanonicalPassengerField
import com.example.domain.model.CityOption
import com.example.domain.model.CountryOption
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
import com.example.domain.model.VisaTypeOption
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
                    baseUrlProvider = { "https://hayyansaffer.mihosting.site/api/v1/" },
                    normalizedBaseProvider = { "https://hayyansaffer.mihosting.site/api/v1/" },
                ),
            )
            .addInterceptor(mockInterceptor)
            .build()

        val api = Retrofit.Builder()
            .baseUrl("https://hayyansaffer.mihosting.site/api/v1/")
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
    fun `password policy parser and validator honor server policy modes`() {
        val flatNumericSettings = CustomerExtensionParser.parseRegistrationSettings(
            """{"data":{"settings":{"password_policy":"numeric","password_min_length":4}}}""",
        )
        assertEquals("numeric", flatNumericSettings.effectivePolicyCode())
        assertEquals(0, flatNumericSettings.effectiveMinLength())
        assertNull(Validators.validatePasswordWithPolicy("1", flatNumericSettings, isArabic = true))
        assertNotNull(Validators.validatePasswordWithPolicy("12ab", flatNumericSettings, isArabic = true))

        val explicitNumericSettings = CustomerExtensionParser.parseRegistrationSettings(
            """{"data":{"settings":{"password_policy":{"code":"numeric","min_length":4}}}}""",
        )
        assertEquals("numeric", explicitNumericSettings.effectivePolicyCode())
        assertEquals(4, explicitNumericSettings.effectiveMinLength())
        assertNull(Validators.validatePasswordWithPolicy("1234", explicitNumericSettings, isArabic = true))
        assertNotNull(Validators.validatePasswordWithPolicy("12ab", explicitNumericSettings, isArabic = true))
        assertNotNull(Validators.validatePasswordWithPolicy("123", explicitNumericSettings, isArabic = true))

        val optionalSettings = RegistrationSettings(
            passwordPolicyCode = "optional",
            passwordMinLength = 0,
            isPolicyLoadedFromServer = true,
        )
        assertNull(Validators.validatePasswordWithPolicy("a", optionalSettings, isArabic = true))
        assertNotNull(Validators.validatePasswordWithPolicy("", optionalSettings, isArabic = true))

        val normalSettings = RegistrationSettings(
            passwordPolicyCode = "normal",
            passwordMinLength = 6,
            isPolicyLoadedFromServer = true,
        )
        assertNull(Validators.validatePasswordWithPolicy("abcdef", normalSettings, isArabic = true))
        assertNotNull(Validators.validatePasswordWithPolicy("abcde", normalSettings, isArabic = true))

        val mediumSettings = RegistrationSettings(
            passwordPolicyCode = "medium",
            passwordMinLength = 8,
            isPolicyLoadedFromServer = true,
        )
        assertNotNull(Validators.validatePasswordWithPolicy("abcdefgh", mediumSettings, isArabic = true))
        assertNull(Validators.validatePasswordWithPolicy("abcdef12", mediumSettings, isArabic = true))

        val complexSettings = RegistrationSettings(
            passwordPolicyCode = "complex",
            passwordMinLength = 8,
            isPolicyLoadedFromServer = true,
        )
        assertNotNull(Validators.validatePasswordWithPolicy("Abcdef12", complexSettings, isArabic = true))
        assertNull(Validators.validatePasswordWithPolicy("Abcdef1!", complexSettings, isArabic = true))
    }

    @Test
    fun `passenger schema deduplicates canonical fields and validates only active fields`() {
        val configured = listOf(
            PassengerFieldDef(id = "1", fieldKey = "full_name_ar", nameAr = "الاسم", isActive = true, showOnApp = true, isRequired = true, sortOrder = 2),
            PassengerFieldDef(id = "2", fieldKey = "passenger_name", column = "full_name_ar", nameAr = "اسم مكرر", isActive = true, showOnApp = true, isRequired = true, sortOrder = 1),
            PassengerFieldDef(id = "3", fieldKey = "birth_place", nameAr = "مكان الميلاد", isActive = false, showOnApp = true, isRequired = true, sortOrder = 3),
            PassengerFieldDef(id = "4", fieldKey = "visa_type_id", nameAr = "نوع التأشيرة", isActive = true, showOnApp = true, isRequired = false, sortOrder = 4),
            PassengerFieldDef(id = "5", fieldKey = "passport_image", nameAr = "صورة الجواز", isActive = true, showOnApp = true, isRequired = true, sortOrder = 5),
            PassengerFieldDef(id = "6", fieldKey = "consent_save", nameAr = "حفظ", isActive = true, showOnApp = true, isRequired = true, sortOrder = 6),
        )

        val active = PassengerFieldSchema.activeAppFields(configured)
        assertEquals(4, active.size)
        assertEquals(1, active.count { PassengerFieldSchema.resolveCanonical(it) == CanonicalPassengerField.FULL_NAME_AR })
        assertTrue(PassengerFieldSchema.isExplicitlyDisabled(configured, CanonicalPassengerField.BIRTH_PLACE))

        val visas = listOf(VisaTypeOption(id = "v-work", nameAr = "عمل", requiresVisaNumber = true))
        val invalidForm = PassengerForm(
            seatId = "s1",
            seatNumber = "1",
            fullNameAr = "محمد أحمد",
            visaTypeId = "v-work",
            visaNumber = "",
            passportImagePath = null,
            consentSave = false,
        )
        val errors = Validators.validatePassengerWithServerFields(
            form = invalidForm,
            activeFields = active,
            allConfiguredFields = configured,
            passportRules = null,
            visaTypes = visas,
            isArabic = true,
        )
        assertNull(errors.fullNameAr)
        assertNull(errors.birthPlace)
        assertNotNull(errors.dynamicErrors["visa_number"])
        assertNotNull(errors.dynamicErrors["passport_image"])
        assertNotNull(errors.dynamicErrors["consent_save"])

        val validForm = invalidForm.copy(
            visaNumber = "V-9988",
            passportImagePath = "uploads/passports/p.jpg",
            consentSave = true,
        )
        val validErrors = Validators.validatePassengerWithServerFields(
            form = validForm,
            activeFields = active,
            allConfiguredFields = configured,
            passportRules = null,
            visaTypes = visas,
            isArabic = true,
        )
        assertFalse(validErrors.hasErrors)
    }

    @Test
    fun `app section helper enforces visibility flags and routes all default section 24_4 keys`() {
        val sections = listOf(
            AppSectionItem(id = "1", sectionKey = "home", titleAr = "الرئيسية", titleEn = "Home", isVisible = true, showOnHome = false, showInNav = true, sortOrder = 1),
            AppSectionItem(id = "2", sectionKey = "trips", titleAr = "الرحلات", titleEn = "Trips", isVisible = true, showOnHome = true, showInNav = true, sortOrder = 2),
            AppSectionItem(id = "3", sectionKey = "bookings", titleAr = "حجوزاتي", titleEn = "Bookings", isVisible = false, showOnHome = true, showInNav = true, sortOrder = 3),
            AppSectionItem(id = "4", sectionKey = "tickets", titleAr = "تذاكري", titleEn = "Tickets", isVisible = true, showOnHome = true, showInNav = false, requiresLogin = true, sortOrder = 4),
            AppSectionItem(id = "5", sectionKey = "saved_passengers", titleAr = "المسافرون", titleEn = "Passengers", isVisible = true, showOnHome = true, showInNav = true, requiresLogin = true, sortOrder = 5),
            AppSectionItem(id = "6", sectionKey = "profile", titleAr = "حسابي", titleEn = "Profile", isVisible = true, showOnHome = false, showInNav = true, sortOrder = 6),
            AppSectionItem(id = "7", sectionKey = "support", titleAr = "الدعم", titleEn = "Support", isVisible = true, showOnHome = true, showInNav = true, sortOrder = 7),
            AppSectionItem(id = "8", sectionKey = "about", titleAr = "عن التطبيق", titleEn = "About", isVisible = true, showOnHome = true, showInNav = true, sortOrder = 8),
        )

        assertTrue(AppSectionVisibilityHelper.isVisibleInNav(sections, "home"))
        assertFalse(AppSectionVisibilityHelper.isVisibleInNav(sections, "bookings"))
        assertFalse(AppSectionVisibilityHelper.isVisibleInNav(sections, "tickets"))
        assertTrue(AppSectionVisibilityHelper.isVisibleInNav(sections, "about"))
        assertTrue(AppSectionVisibilityHelper.isVisibleInNav(emptyList(), "bookings"))

        val homeKeys = AppSectionVisibilityHelper.visibleHomeSections(sections).map { it.sectionKey }
        assertEquals(listOf("trips", "tickets", "saved_passengers", "support", "about"), homeKeys)

        assertEquals(AppSectionDestination.Home, AppSectionVisibilityHelper.resolveDestination("trips"))
        assertEquals(AppSectionDestination.Bookings, AppSectionVisibilityHelper.resolveDestination("bookings"))
        assertEquals(AppSectionDestination.Tickets, AppSectionVisibilityHelper.resolveDestination("tickets"))
        assertEquals(AppSectionDestination.SavedPassengers, AppSectionVisibilityHelper.resolveDestination("saved_passengers"))
        assertEquals(AppSectionDestination.Profile, AppSectionVisibilityHelper.resolveDestination("profile"))
        assertEquals(AppSectionDestination.Support(null), AppSectionVisibilityHelper.resolveDestination("contact"))
        assertEquals(AppSectionDestination.Support("about"), AppSectionVisibilityHelper.resolveDestination("about"))
        assertEquals(AppSectionDestination.Support("faq"), AppSectionVisibilityHelper.resolveDestination("faq"))
        assertEquals(AppSectionDestination.Support("privacy"), AppSectionVisibilityHelper.resolveDestination("privacy"))
        assertEquals(AppSectionDestination.Support("terms"), AppSectionVisibilityHelper.resolveDestination("terms"))
    }

    @Test
    fun `server branding colors apply to semantic palette`() {
        val defaultLight = rihlaSemanticColorsForTheme(darkTheme = false)
        val brandedLight = rihlaSemanticColorsForTheme(
            darkTheme = false,
            serverSettings = AndroidAppSettings(
                primaryColorHex = "#10B981",
                secondaryColorHex = "#F59E0B",
            ),
        )
        assertFalse(brandedLight.brandBlue == defaultLight.brandBlue)
        assertFalse(brandedLight.brandTeal == defaultLight.brandTeal)
        assertEquals(brandedLight.brandBlue, brandedLight.tripCardElectricBlue)
        assertEquals(brandedLight.brandTeal, brandedLight.tripCardCyanAccent)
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

    @Test
    fun `admin section helper resolves server labels and sort order`() {
        val sections = listOf(
            com.example.domain.model.AppSectionItem(
                id = "1",
                sectionKey = "bookings",
                titleAr = "رحلاتي المحجوزة",
                titleEn = "My Reservations",
                sortOrder = 5,
            ),
            com.example.domain.model.AppSectionItem(
                id = "2",
                sectionKey = "profile",
                titleAr = "حساب العميل",
                titleEn = "",
                sortOrder = 2,
            ),
        )
        assertEquals(
            "رحلاتي المحجوزة",
            com.example.domain.model.AppSectionVisibilityHelper.localizedNavLabel(sections, "الحجوزات", true, "bookings"),
        )
        assertEquals(
            "My Reservations",
            com.example.domain.model.AppSectionVisibilityHelper.localizedNavLabel(sections, "Bookings", false, "bookings"),
        )
        assertEquals(
            "حساب العميل",
            com.example.domain.model.AppSectionVisibilityHelper.localizedNavLabel(sections, "Account", false, "profile"),
        )
        assertEquals(
            "Default",
            com.example.domain.model.AppSectionVisibilityHelper.localizedNavLabel(sections, "Default", false, "unknown"),
        )
        assertEquals(5, com.example.domain.model.AppSectionVisibilityHelper.navSortOrder(sections, 20, "bookings"))
        assertEquals(2, com.example.domain.model.AppSectionVisibilityHelper.navSortOrder(sections, 30, "profile"))
        assertEquals(99, com.example.domain.model.AppSectionVisibilityHelper.navSortOrder(sections, 99, "missing"))
    }

    @Test
    fun `cms branches, menus, language context, and trip display parsers handle varied shapes`() {
        val branches = CustomerExtensionParser.parseCmsContactBranches(
            """{"data":{"items":[{"id":"b1","name_ar":"فرع عدن","city_name":"عدن","address":"كريتر","phone":"+9672222","working_hours":"8-10","map_url":"https://maps.example/aden"}]}}""",
        )
        assertEquals(1, branches.size)
        assertEquals("فرع عدن", branches.first().name)
        assertEquals("عدن", branches.first().city)
        assertEquals("+9672222", branches.first().phone)

        val menus = CustomerExtensionParser.parseCmsMenus(
            """{"data":{"menus":{"header":[{"id":"m2","title_ar":"اتصل بنا","slug":"contact","sort_order":2},{"id":"m1","title_ar":"الرئيسية","url":"/","sort_order":1}]}}}""",
        )
        assertEquals(2, menus.size)
        assertEquals("الرئيسية", menus.first().title)
        assertEquals("contact", menus.last().slug)

        val langCtx = CustomerExtensionParser.parseLanguageContext(
            """{"data":{"current_language":"en","direction":"ltr","supported_languages":[{"code":"ar"},{"code":"en"}]}}""",
        )
        assertEquals("en", langCtx.currentLanguage)
        assertEquals("ltr", langCtx.direction)
        assertEquals(listOf("ar", "en"), langCtx.supportedLanguages)

        val tripDisplay = CustomerExtensionParser.parseTripDisplaySettings(
            """{"data":{"settings":{"show_company_rating":0,"show_amenities":1,"show_available_seats":true,"show_price_change":false,"show_station_names":0}}}""",
        )
        assertFalse(tripDisplay.showCompanyRating)
        assertTrue(tripDisplay.showAmenities)
        assertTrue(tripDisplay.showAvailableSeats)
        assertFalse(tripDisplay.showPriceChange)
        assertFalse(tripDisplay.showStationNames)
    }

    @Test
    fun `critical error classifier only reports 5xx and unexpected errors`() {
        assertTrue(ErrorReportQueueManager.shouldReportCriticalError(ApiError.ServerError(500)))
        assertTrue(ErrorReportQueueManager.shouldReportCriticalError(ApiError.ServerError(503)))
        assertTrue(ErrorReportQueueManager.shouldReportCriticalError(ApiError.Unknown("boom")))
        assertFalse(ErrorReportQueueManager.shouldReportCriticalError(ApiError.ServerError(400)))
        assertFalse(ErrorReportQueueManager.shouldReportCriticalError(ApiError.ValidationError(userMessage = "invalid")))
        assertFalse(ErrorReportQueueManager.shouldReportCriticalError(ApiError.SessionExpired()))
        assertFalse(ErrorReportQueueManager.shouldReportCriticalError(ApiError.NetworkUnavailable()))
    }

    @Test
    fun `refreshRemoteConfigIfStale applies updated admin branding and honors throttle`() = runTest {
        val repo = AppLifecycleFakeRepo()
        repo.appSettings = AndroidAppSettings(appName = "رِحلة", primaryColorHex = "#0EA5E9")
        val vm = RihlaAppViewModel(repo)
        advanceUntilIdle()
        assertEquals("#0EA5E9", vm.appSettings.value.primaryColorHex)

        // Update server setting; throttled call should skip
        repo.appSettings = AndroidAppSettings(appName = "رِحلة بلس", primaryColorHex = "#10B981")
        vm.refreshRemoteConfigIfStale(minIntervalMs = 60_000L)
        advanceUntilIdle()
        assertEquals("#0EA5E9", vm.appSettings.value.primaryColorHex)

        // Force refresh with 0ms interval; new admin setting must apply
        vm.refreshRemoteConfigIfStale(minIntervalMs = 0L)
        advanceUntilIdle()
        assertEquals("رِحلة بلس", vm.appSettings.value.appName)
        assertEquals("#10B981", vm.appSettings.value.primaryColorHex)
    }

    @Test
    fun `parseAndroidAppSettings parses all new public support, legal, behavior, and seat-map fields`() {
        val json = """
            {
              "success": true,
              "data": {
                "settings": {
                  "app_name": "رِحلة",
                  "support_email": "support@rihla.test",
                  "support_phone": "+967770001122",
                  "privacy_url": "/privacy",
                  "terms_url": "https://rihla.test/terms",
                  "play_store_url": "https://play.google.com/store/apps/details?id=com.example.rihla",
                  "default_language": "en",
                  "allow_guest_browsing": 0,
                  "push_notifications_enabled": false,
                  "show_support_contact": 0,
                  "seat_map_style": "spacious",
                  "seat_map_orientation": "landscape",
                  "seat_map_show_legend": false,
                  "seat_map_show_prices": 0,
                  "seat_map_show_gender": false,
                  "seat_map_show_vehicle_shell": true,
                  "seat_map_max_columns": 6,
                  "connect_timeout_seconds": 15,
                  "response_timeout_seconds": 280
                }
              }
            }
        """.trimIndent()

        val parsed = CustomerExtensionParser.parseAndroidAppSettings(json)
        assertEquals("support@rihla.test", parsed.supportEmail)
        assertEquals("+967770001122", parsed.supportPhone)
        assertTrue(parsed.privacyUrl?.endsWith("/privacy") == true)
        assertEquals("https://rihla.test/terms", parsed.termsUrl)
        assertEquals("https://play.google.com/store/apps/details?id=com.example.rihla", parsed.playStoreUrl)
        assertEquals("en", parsed.defaultLanguage)
        assertFalse(parsed.allowGuestBrowsing)
        assertFalse(parsed.pushNotificationsEnabled)
        assertFalse(parsed.showSupportContact)
        assertEquals("spacious", parsed.seatMapStyle)
        assertEquals("landscape", parsed.seatMapOrientation)
        assertFalse(parsed.seatMapShowLegend)
        assertFalse(parsed.seatMapShowPrices)
        assertFalse(parsed.seatMapShowGender)
        assertTrue(parsed.seatMapShowVehicleShell)
        assertEquals(6, parsed.seatMapMaxColumns)
        assertEquals(15, parsed.connectTimeoutSeconds)
        assertEquals(280, parsed.responseTimeoutSeconds)
    }

    @Test
    fun `parseAndroidAppSettings uses spec defaults and clamps timeout and max columns`() {
        val parsed = CustomerExtensionParser.parseAndroidAppSettings(
            """{"data":{"settings":{"seat_map_max_columns":99,"response_timeout_seconds":999}}}""",
        )
        assertEquals("ar", parsed.defaultLanguage)
        assertTrue(parsed.allowGuestBrowsing)
        assertTrue(parsed.pushNotificationsEnabled)
        assertTrue(parsed.showSupportContact)
        assertEquals("compact", parsed.seatMapStyle)
        assertEquals("portrait", parsed.seatMapOrientation)
        assertTrue(parsed.seatMapShowLegend)
        assertTrue(parsed.seatMapShowPrices)
        assertTrue(parsed.seatMapShowGender)
        assertFalse(parsed.seatMapShowVehicleShell)
        assertEquals(6, parsed.seatMapMaxColumns)
        assertEquals(300, parsed.responseTimeoutSeconds)
        assertEquals("mobile_compact", parsed.seatMapTemplate)
        assertTrue(parsed.seatNumberingVisible)
        assertEquals("western", parsed.seatNumberingFormat)
        assertEquals("", parsed.seatNumberingPrefix)
        assertEquals(1, parsed.seatNumberingStart)
        assertEquals("row_major", parsed.seatNumberingOrder)
        assertFalse(parsed.seatNumberingShowRowLabel)

        val customNumbering = CustomerExtensionParser.parseAndroidAppSettings(
            """
            {"data":{"settings":{
              "seat_map_template":"web_like",
              "seat_map_style":"grid",
              "seat_numbering_visible":0,
              "seat_numbering_format":"arabic",
              "seat_numbering_prefix":"VIP-",
              "seat_numbering_start":10,
              "seat_numbering_order":"column_major",
              "seat_numbering_show_row_label":true
            }}}
            """.trimIndent(),
        )
        assertEquals("web_like", customNumbering.seatMapTemplate)
        assertEquals("grid", customNumbering.seatMapStyle)
        assertFalse(customNumbering.seatNumberingVisible)
        assertEquals("arabic", customNumbering.seatNumberingFormat)
        assertEquals("VIP-", customNumbering.seatNumberingPrefix)
        assertEquals(10, customNumbering.seatNumberingStart)
        assertEquals("column_major", customNumbering.seatNumberingOrder)
        assertTrue(customNumbering.seatNumberingShowRowLabel)

        NetworkConfig.applyServerTimeouts(connectSec = 15, responseSec = 250)
        assertEquals(15L, NetworkConfig.connectTimeoutSeconds)
        assertEquals(250L, NetworkConfig.responseTimeoutSeconds)
        NetworkConfig.applyServerTimeouts(connectSec = 15, responseSec = 400)
        assertEquals(250L, NetworkConfig.responseTimeoutSeconds)
        NetworkConfig.applyServerTimeouts(connectSec = 30, responseSec = 30)
    }

    @Test
    fun `buildSeatNumberLabels formats row_major, column_major, prefix, row label, and arabic digits`() {
        val s1 = com.example.domain.model.BusSeat(id = "s1", seatNumber = "1", displayNumber = "1", row = 1, column = 1, status = com.example.domain.model.SeatStatus.AVAILABLE, type = com.example.domain.model.SeatType.STANDARD)
        val s2 = com.example.domain.model.BusSeat(id = "s2", seatNumber = "2", displayNumber = "2", row = 1, column = 2, status = com.example.domain.model.SeatStatus.AVAILABLE, type = com.example.domain.model.SeatType.STANDARD)
        val s3 = com.example.domain.model.BusSeat(id = "s3", seatNumber = "3", displayNumber = "3", row = 2, column = 1, status = com.example.domain.model.SeatStatus.AVAILABLE, type = com.example.domain.model.SeatType.STANDARD)
        val s4 = com.example.domain.model.BusSeat(id = "s4", seatNumber = "4", displayNumber = "4", row = 2, column = 2, status = com.example.domain.model.SeatStatus.AVAILABLE, type = com.example.domain.model.SeatType.STANDARD)
        val rows = listOf(
            listOf(com.example.core.validation.CoachSlot.Seat(s1), com.example.core.validation.CoachSlot.Seat(s2)),
            listOf(com.example.core.validation.CoachSlot.Seat(s3), com.example.core.validation.CoachSlot.Seat(s4)),
        )

        val rowMajor = com.example.ui.components.buildSeatNumberLabels(
            coachRows = rows,
            format = "western",
            prefix = "A-",
            startNumber = 5,
            order = "row_major",
            showRowLabel = false,
            isArabic = false,
        )
        assertEquals("A-5", rowMajor["s1"])
        assertEquals("A-6", rowMajor["s2"])
        assertEquals("A-7", rowMajor["s3"])
        assertEquals("A-8", rowMajor["s4"])

        val colMajorArabic = com.example.ui.components.buildSeatNumberLabels(
            coachRows = rows,
            format = "arabic",
            prefix = "",
            startNumber = 1,
            order = "column_major",
            showRowLabel = true,
            isArabic = true,
        )
        assertEquals("ص١-١", colMajorArabic["s1"])
        assertEquals("ص٢-٢", colMajorArabic["s3"])
        assertEquals("ص١-٣", colMajorArabic["s2"])
        assertEquals("ص٢-٤", colMajorArabic["s4"])
    }

    @Test
    fun `resolveLinkUrl and parseHomeElements allow only relative slash paths and http https`() {
        val base = "https://hayyansaffer.mihosting.site/api/v1/"
        assertEquals(
            "https://hayyansaffer.mihosting.site/offers",
            NetworkConfig.resolveLinkUrl("/offers", baseOverride = base),
        )
        assertEquals(
            "https://example.com/promo",
            NetworkConfig.resolveLinkUrl("https://example.com/promo", baseOverride = base),
        )
        assertNull(NetworkConfig.resolveLinkUrl("javascript:alert(1)", baseOverride = base))
        assertNull(NetworkConfig.resolveLinkUrl("file:///etc/passwd", baseOverride = base))
        assertNull(NetworkConfig.resolveLinkUrl("//evil.example/x", baseOverride = base))
        assertNull(NetworkConfig.resolveLinkUrl("offers/relative", baseOverride = base))

        val elements = CustomerExtensionParser.parseHomeElements(
            """
            {"data":{"items":[
              {"id":"1","element_type":"banner","title_ar":"عرض","link_url":"/offers","image_path":"uploads/banner.jpg"},
              {"id":"2","element_type":"quick_link","title_ar":"غير آمن","link_url":"javascript:void(0)"}
            ]}}
            """.trimIndent(),
        )
        assertEquals(2, elements.size)
        assertEquals("/offers", elements[0].linkUrl)
        assertNull(elements[1].linkUrl)
    }

    @Test
    fun `booking and payment status formatters always show Arabic labels instead of raw enums`() {
        assertEquals("قيد الانتظار", com.example.domain.model.BookingStatus.PENDING.localizedLabel(true))
        assertEquals("مؤكد", com.example.domain.model.BookingStatus.CONFIRMED.localizedLabel(true))
        assertEquals("مكتمل", com.example.domain.model.BookingStatus.COMPLETED.localizedLabel(true))
        assertEquals("مرفوض", com.example.domain.model.BookingStatus.REJECTED.localizedLabel(true))
        assertEquals("ملغي", com.example.domain.model.BookingStatus.CANCELLED.localizedLabel(true))
        assertEquals("منتهي الصلاحية", com.example.domain.model.BookingStatus.EXPIRED.localizedLabel(true))
        assertEquals("Pending", com.example.domain.model.BookingStatus.PENDING.localizedLabel(false))

        val pendingRecord = com.example.domain.model.BookingRecord(
            id = "1",
            bookingNumber = "BK-1",
            status = com.example.domain.model.BookingStatus.PENDING,
            statusLabel = "pending",
            routeSummary = "صنعاء ← عدن",
            travelDate = "2026-12-20",
            departureTime = "08:00",
            carrierName = "رِحلة",
            totalAmount = 100.0,
            currencyCode = "ر.ي",
            seatNumbers = listOf("1"),
            passengerNames = listOf("أحمد"),
        )
        assertEquals("قيد الانتظار", pendingRecord.displayStatusLabel(true))
        assertEquals("Pending", pendingRecord.displayStatusLabel(false))

        val customArabicRecord = pendingRecord.copy(statusLabel = "بانتظار مراجعة الإيصال")
        assertEquals("بانتظار مراجعة الإيصال", customArabicRecord.displayStatusLabel(true))
        assertEquals("Pending", customArabicRecord.displayStatusLabel(false))

        assertEquals("مدفوع", com.example.domain.model.BookingFormatters.paymentStatusLabel("paid", true))
        assertEquals("بانتظار الدفع", com.example.domain.model.BookingFormatters.paymentStatusLabel("pending", true))
        assertEquals("مسترد", com.example.domain.model.BookingFormatters.paymentStatusLabel("refunded", true))
        assertEquals("تحويل بنكي", com.example.domain.model.BookingFormatters.paymentChannelLabel("bank_transfer", true))
        assertEquals("بوابة الدفع الإلكتروني", com.example.domain.model.BookingFormatters.paymentChannelLabel("gateway", true))
        assertEquals("فعّالة", com.example.domain.model.BookingFormatters.ticketStatusLabel("active", true))
        assertEquals("طلب تعديل", com.example.domain.model.BookingFormatters.bookingRequestTypeLabel("modification", true))
        assertEquals("قيد المراجعة", com.example.domain.model.BookingFormatters.bookingRequestStatusLabel("under_review", true))
    }

    @Test
    fun `timezone formatter displays Arabic labels and resolves IANA codes properly`() {
        val riyadh = com.example.domain.model.TimezoneOption("tz-riyadh", "Asia/Riyadh", "+03:00")
        assertEquals("Asia/Riyadh", riyadh.ianaCode())
        assertEquals("الرياض — السعودية", com.example.domain.model.TimezoneFormatter.localizedName("Asia/Riyadh", true))
        assertEquals("الرياض — السعودية (UTC+03:00)", com.example.domain.model.TimezoneFormatter.localizedDisplay(riyadh, true))
        assertEquals(
            "عدن / صنعاء — اليمن (UTC+03:00)",
            com.example.domain.model.TimezoneFormatter.localizedDisplayById(
                "Asia/Aden",
                com.example.domain.model.TimezoneFormatter.defaultTimezones(),
                isArabic = true,
            ),
        )
        assertEquals(
            "التوقيت العالمي الموحّد (UTC)",
            com.example.domain.model.TimezoneFormatter.localizedName("UTC", true),
        )
    }

    @Test
    fun `pending profile photo stages preview state cleanly with content equality`() {
        val p1 = com.example.ui.viewmodel.PendingProfilePhoto(byteArrayOf(1, 2, 3), "a.jpg", "image/jpeg")
        val p2 = com.example.ui.viewmodel.PendingProfilePhoto(byteArrayOf(1, 2, 3), "a.jpg", "image/jpeg")
        assertEquals(p1, p2)
        val state = com.example.ui.viewmodel.EditProfileUiState(pendingPhoto = p1)
        assertTrue(state.hasPendingPhoto)
    }
}

