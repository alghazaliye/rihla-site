package com.example

import androidx.compose.ui.unit.LayoutDirection
import com.example.core.config.NetworkConfig
import com.example.core.network.ApiError
import com.example.core.network.ApiResult
import com.example.core.network.RihlaAuthCsrfInterceptor
import com.example.data.remote.dto.CustomerExtensionParser
import com.example.data.repository.LoginOutcome
import com.example.data.repository.RihlaRepository
import com.example.domain.model.AndroidAppSettings
import com.example.domain.model.AppLanguage
import com.example.domain.model.AppNotification
import com.example.domain.model.AppSectionItem
import com.example.domain.model.AppStatusInfo
import com.example.domain.model.AppVersionInfo
import com.example.domain.model.BookingRecord
import com.example.domain.model.BookingStatus
import com.example.domain.model.CityOption
import com.example.domain.model.CountryOption
import com.example.domain.model.HomeBannerElement
import com.example.domain.model.HomeElementType
import com.example.domain.model.OtpChallenge
import com.example.domain.model.OtpChannel
import com.example.domain.model.OtpPurpose
import com.example.domain.model.PassengerForm
import com.example.domain.model.PaymentChannelOption
import com.example.domain.model.RemoteSyncBundle
import com.example.domain.model.RemoteSyncStatus
import com.example.domain.model.SeatMap
import com.example.domain.model.ThemeMode
import com.example.domain.model.TicketRecord
import com.example.domain.model.TripDetail
import com.example.domain.model.TripDisplaySettings
import com.example.domain.model.TripSummary
import com.example.domain.model.UserProfile
import com.example.ui.theme.resolveEffectiveDarkTheme
import com.example.ui.theme.resolveEffectiveLayoutDirection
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
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test

@OptIn(ExperimentalCoroutinesApi::class)
class RemoteControlAndSyncTest {

    private val testDispatcher = StandardTestDispatcher()

    @Before
    fun setUp() {
        Dispatchers.setMain(testDispatcher)
        NetworkConfig.resetDynamicStateForTests()
    }

    @After
    fun tearDown() {
        NetworkConfig.resetDynamicStateForTests()
        Dispatchers.resetMain()
    }

    // --- 1. NetworkConfig two-tier dynamic URL & policy tests ---

    @Test
    fun `dynamic URL validator blocks http, legacy hosts, private IPs, and untrusted domains`() {
        assertNull(NetworkConfig.validateDynamicCandidate("http://hayyansaffer.mihosting.site/api/v1/"))
        assertNull(NetworkConfig.validateDynamicCandidate("https://100.88.166.4/api/v1/"))
        assertNull(NetworkConfig.validateDynamicCandidate("https://rihla.kesug.com/api/v1/"))
        assertNull(NetworkConfig.validateDynamicCandidate("https://localhost/api/v1/"))
        assertNull(NetworkConfig.validateDynamicCandidate("https://10.0.2.2/api/v1/"))
        assertNull(NetworkConfig.validateDynamicCandidate("https://192.168.1.10/api/v1/"))
        assertNull(NetworkConfig.validateDynamicCandidate("https://172.16.0.5/api/v1/"))
        assertNull(NetworkConfig.validateDynamicCandidate("https://evil.example.org/api/v1/"))

        assertEquals(
            "https://hayyansaffer.mihosting.site/api/v1/",
            NetworkConfig.validateDynamicCandidate("https://hayyansaffer.mihosting.site/api/v1"),
        )
    }

    @Test
    fun `trusted host allowlist always preserves production host and allows valid backup host`() {
        NetworkConfig.updateTrustedHosts(listOf("backup.hayyansaffer.site", "127.0.0.1", "localhost"))
        assertTrue(NetworkConfig.currentTrustedHosts().contains(NetworkConfig.DEFAULT_PRODUCTION_HOST))
        assertTrue(NetworkConfig.currentTrustedHosts().contains("backup.hayyansaffer.site"))
        assertFalse(NetworkConfig.currentTrustedHosts().contains("127.0.0.1"))
        assertFalse(NetworkConfig.currentTrustedHosts().contains("localhost"))

        assertTrue(NetworkConfig.adoptValidatedBaseUrl("https://backup.hayyansaffer.site/api/v1/"))
        assertEquals("backup.hayyansaffer.site", NetworkConfig.activeHost())
        assertEquals("https://backup.hayyansaffer.site/api/v1/", NetworkConfig.rawBaseUrl)

        val rolledBack = NetworkConfig.rollbackToSafeBaseUrl()
        assertEquals(NetworkConfig.DEFAULT_PRODUCTION_BASE_URL, rolledBack)
        assertEquals(NetworkConfig.DEFAULT_PRODUCTION_HOST, NetworkConfig.activeHost())
    }

    @Test
    fun `hydrateDynamicConnection and rollback follow lastGood then fallback then bootstrap`() {
        NetworkConfig.hydrateDynamicConnection(
            activeUrl = "https://canary.hayyansaffer.site/api/v1/",
            lastGoodUrl = "https://stable.hayyansaffer.site/api/v1/",
            fallbackUrl = "https://fallback.hayyansaffer.site/api/v1/",
            hosts = listOf("canary.hayyansaffer.site", "stable.hayyansaffer.site", "fallback.hayyansaffer.site"),
        )
        assertEquals("canary.hayyansaffer.site", NetworkConfig.activeHost())

        assertEquals("https://stable.hayyansaffer.site/api/v1/", NetworkConfig.rollbackToSafeBaseUrl())
        assertEquals("https://fallback.hayyansaffer.site/api/v1/", NetworkConfig.rollbackToSafeBaseUrl())
    }

    @Test
    fun `applyServerTimeouts respects 5 to 29 seconds without forcing 30s floor`() {
        NetworkConfig.applyServerTimeouts(connectSec = 8, responseSec = 15)
        assertEquals(8L, NetworkConfig.connectTimeoutSeconds)
        assertEquals(15L, NetworkConfig.responseTimeoutSeconds)

        // Out of bounds ignored
        NetworkConfig.applyServerTimeouts(connectSec = 2, responseSec = 999)
        assertEquals(8L, NetworkConfig.connectTimeoutSeconds)
        assertEquals(15L, NetworkConfig.responseTimeoutSeconds)

        NetworkConfig.applySyncPolicy(retryMax = 9, syncIntervalMin = 0)
        assertEquals(3, NetworkConfig.retryMaxAttempts)
        assertEquals(1, NetworkConfig.syncIntervalMinutes)
    }

    // --- 2. Safe bounded transient retry rules ---

    @Test
    fun `isSafeForTransientGetRetry allows idempotent reads and blocks payments and writes`() {
        assertTrue(RihlaAuthCsrfInterceptor.isSafeForTransientGetRetry("GET", "health"))
        assertTrue(RihlaAuthCsrfInterceptor.isSafeForTransientGetRetry("GET", "settings/android-app/sync"))
        assertTrue(RihlaAuthCsrfInterceptor.isSafeForTransientGetRetry("HEAD", "trips"))
        assertFalse(RihlaAuthCsrfInterceptor.isSafeForTransientGetRetry("GET", "payments/attempts/1"))
        assertFalse(RihlaAuthCsrfInterceptor.isSafeForTransientGetRetry("POST", "bookings"))
        assertFalse(RihlaAuthCsrfInterceptor.isSafeForTransientGetRetry("PUT", "me/timezone"))
        assertFalse(RihlaAuthCsrfInterceptor.isSafeForTransientGetRetry("PATCH", "me"))
        assertFalse(RihlaAuthCsrfInterceptor.isSafeForTransientGetRetry("DELETE", "bookings/1"))
    }

    // --- 3. Parser tests for revisioned sync bundle & extended models ---

    @Test
    fun `parseSyncBundle decodes full payload with extended settings and disabled release`() {
        val json = """
            {
              "success": true,
              "data": {
                "config_revision": 42,
                "up_to_date": false,
                "sync_interval_minutes": 10,
                "server_time_utc": "2026-12-27T12:00:00Z",
                "maintenance_mode": false,
                "maintenance_message": "",
                "settings": {
                  "config_revision": 42,
                  "app_name": "هيا نسافر",
                  "app_description": "منصة حجز الرحلات",
                  "dark_mode_policy": "force_light",
                  "font_family": "cairo",
                  "force_direction": "rtl",
                  "price_show_fees": true,
                  "price_show_discounts": false,
                  "price_show_taxes": true,
                  "api_url_production": "https://hayyansaffer.mihosting.site/api/v1/",
                  "api_url_fallback": "https://backup.hayyansaffer.site/api/v1/",
                  "trusted_api_hosts": ["hayyansaffer.mihosting.site", "backup.hayyansaffer.site"],
                  "connect_timeout_seconds": 12,
                  "response_timeout_seconds": 18,
                  "retry_max_attempts": 2,
                  "sync_interval_minutes": 10
                },
                "version": {
                  "update_type": "forced",
                  "latest_version": "2.0",
                  "latest_build_number": 10,
                  "min_supported_version": "1.5",
                  "min_build_number": 5,
                  "apk_sha256": "abc123",
                  "apk_signer_sha256": "def456",
                  "release_notes": "تحسينات الأداء",
                  "is_disabled": true
                },
                "sections": [
                  { "id": 1, "section_key": "home", "title_ar": "الرئيسية", "is_visible": true, "sort_order": 1 }
                ],
                "home_elements": [
                  { "id": 5, "element_type": "banner", "title_ar": "عرض شتوي", "is_visible": true, "sort_order": 1 }
                ],
                "trip_display": {
                  "show_company_rating": true,
                  "show_amenities": false,
                  "show_available_seats": true,
                  "show_price_change": false,
                  "show_station_names": true
                }
              }
            }
        """.trimIndent()

        val bundle = CustomerExtensionParser.parseSyncBundle(json)
        assertEquals(42L, bundle.configRevision)
        assertFalse(bundle.upToDate)
        assertEquals(10, bundle.syncIntervalMinutes)
        assertNotNull(bundle.settings)
        assertEquals("force_light", bundle.settings?.darkModePolicy)
        assertEquals("rtl", bundle.settings?.forceDirection)
        assertTrue(bundle.settings?.priceShowFees == true)
        assertFalse(bundle.settings?.priceShowDiscounts == true)
        assertTrue(bundle.settings?.priceShowTaxes == true)
        assertEquals(12, bundle.settings?.connectTimeoutSeconds)
        assertEquals(18, bundle.settings?.responseTimeoutSeconds)
        assertEquals(2, bundle.settings?.retryMaxAttempts)
        assertEquals(listOf("hayyansaffer.mihosting.site", "backup.hayyansaffer.site"), bundle.settings?.trustedApiHosts)

        assertNotNull(bundle.version)
        assertEquals(10, bundle.version?.latestBuildNumber)
        assertEquals(5, bundle.version?.minBuildNumber)
        assertEquals("abc123", bundle.version?.apkSha256)
        assertEquals("def456", bundle.version?.apkSignerSha256)
        assertTrue(bundle.version?.isDisabled == true)
        // Disabled releases must NOT force-update users
        assertFalse(bundle.version?.isForced == true)

        assertEquals(1, bundle.sections?.size)
        assertEquals(1, bundle.homeElements?.size)
        assertTrue(bundle.tripDisplay?.showStationNames == true)
        assertFalse(bundle.tripDisplay?.showAmenities == true)
    }

    @Test
    fun `parseSyncBundle handles lightweight up_to_date response`() {
        val json = """
            {
              "success": true,
              "data": {
                "config_revision": 42,
                "up_to_date": true,
                "sync_interval_minutes": 15
              }
            }
        """.trimIndent()
        val bundle = CustomerExtensionParser.parseSyncBundle(json)
        assertEquals(42L, bundle.configRevision)
        assertTrue(bundle.upToDate)
        assertNull(bundle.settings)
    }

    // --- 4. Theme policy helpers ---

    @Test
    fun `resolveEffectiveDarkTheme and layout direction honor server overrides`() {
        assertTrue(resolveEffectiveDarkTheme(ThemeMode.LIGHT, systemIsDark = false, AndroidAppSettings(darkModePolicy = "force_dark")))
        assertFalse(resolveEffectiveDarkTheme(ThemeMode.DARK, systemIsDark = true, AndroidAppSettings(darkModePolicy = "force_light")))
        assertTrue(resolveEffectiveDarkTheme(ThemeMode.LIGHT, systemIsDark = true, AndroidAppSettings(darkModePolicy = "system")))
        assertFalse(resolveEffectiveDarkTheme(ThemeMode.LIGHT, systemIsDark = true, AndroidAppSettings(darkModePolicy = "user_choice")))

        assertEquals(LayoutDirection.Rtl, resolveEffectiveLayoutDirection(AppLanguage.ENGLISH, AndroidAppSettings(forceDirection = "rtl")))
        assertEquals(LayoutDirection.Ltr, resolveEffectiveLayoutDirection(AppLanguage.ARABIC, AndroidAppSettings(forceDirection = "ltr")))
        assertEquals(LayoutDirection.Rtl, resolveEffectiveLayoutDirection(AppLanguage.ARABIC, AndroidAppSettings(forceDirection = "auto")))
    }

    // --- 5. RihlaAppViewModel offline cache, rollback & legacy fallback ---

    @Test
    fun `bootstrap loads cached config offline when health check fails`() = runTest {
        val repo = FakeSyncRepository().apply {
            cachedBundle = RemoteSyncBundle(
                configRevision = 7L,
                maintenanceMode = true,
                maintenanceMessage = "صيانة مجدولة",
                settings = AndroidAppSettings(configRevision = 7L, appName = "هيا نسافر"),
                sections = listOf(AppSectionItem("1", "home", "الرئيسية", "Home", sortOrder = 1)),
                homeElements = listOf(HomeBannerElement("2", HomeElementType.BANNER, titleAr = "بانر مخبأ", isVisible = true)),
            )
            cachedRevision = 7L
            healthResults.add(ApiResult.Error(ApiError.NetworkUnavailable("offline")))
        }
        val vm = RihlaAppViewModel(repo)
        advanceUntilIdle()

        assertEquals(RemoteSyncStatus.CACHED_OFFLINE, vm.syncStatus.value)
        assertEquals(7L, vm.configRevision.value)
        assertTrue(vm.appStatus.value.maintenanceMode)
        assertEquals("صيانة مجدولة", vm.appStatus.value.maintenanceMessage)
        assertEquals(1, vm.appSections.value.size)
        assertEquals(1, vm.homeElements.value.size)
        assertNotNull(vm.splashError.value)
    }

    @Test
    fun `bootstrap rolls back failing dynamic URL and syncs successfully on retry`() = runTest {
        NetworkConfig.updateTrustedHosts(listOf("bad.hayyansaffer.site"))
        NetworkConfig.adoptValidatedBaseUrl("https://bad.hayyansaffer.site/api/v1/")

        val repo = FakeSyncRepository().apply {
            healthResults.add(ApiResult.Error(ApiError.NetworkUnavailable("bad host")))
            healthResults.add(ApiResult.Success(true))
            syncResult = ApiResult.Success(
                RemoteSyncBundle(
                    configRevision = 19L,
                    settings = AndroidAppSettings(configRevision = 19L, appName = "هيا نسافر"),
                    tripDisplay = TripDisplaySettings(showStationNames = true),
                ),
            )
        }
        val vm = RihlaAppViewModel(repo)
        advanceUntilIdle()

        assertEquals(1, repo.rollbackCalls)
        assertEquals(1, repo.markHealthyCalls)
        assertEquals(NetworkConfig.DEFAULT_PRODUCTION_HOST, vm.activeApiHost.value)
        assertEquals(RemoteSyncStatus.SYNCED, vm.syncStatus.value)
        assertEquals(19L, vm.configRevision.value)
        assertTrue(vm.tripDisplaySettings.value.showStationNames)
        assertNull(vm.splashError.value)
    }

    @Test
    fun `fetchRemoteConfig falls back to legacy endpoints when sync endpoint unavailable`() = runTest {
        val repo = FakeSyncRepository().apply {
            healthResults.add(ApiResult.Success(true))
            syncResult = ApiResult.Error(ApiError.UnsupportedEndpoint("404"))
            legacyStatus = AppStatusInfo(configRevision = 5L, maintenanceMode = false)
            legacySettings = AndroidAppSettings(appName = "من القديم")
        }
        val vm = RihlaAppViewModel(repo)
        advanceUntilIdle()

        assertEquals(1, repo.legacySettingsCalls)
        assertEquals("من القديم", vm.appSettings.value.appName)
        assertEquals(RemoteSyncStatus.SYNCED, vm.syncStatus.value)
    }

    @Test
    fun `parseTripDisplaySettings honors show_price_change_badge from PHP backend`() {
        val json = """
            {"success":true,"data":{"settings":{"show_price_change_badge":0,"show_available_seats":0}}}
        """.trimIndent()
        val td = CustomerExtensionParser.parseTripDisplaySettings(json)
        assertFalse(td.showPriceChange)
        assertFalse(td.showAvailableSeats)
    }

    @Test
    fun `hydrateDynamicConnection and rollback never adopt untrusted or legacy or http hosts`() {
        NetworkConfig.hydrateDynamicConnection(
            activeUrl = "http://hayyansaffer.mihosting.site/api/v1/",
            lastGoodUrl = "https://100.88.166.4/api/v1/",
            fallbackUrl = "https://evil.attacker.example/api/v1/",
            hosts = listOf("127.0.0.1", "rihla.kesug.com"),
        )
        assertEquals(NetworkConfig.DEFAULT_PRODUCTION_BASE_URL, NetworkConfig.rawBaseUrl)
        assertEquals(NetworkConfig.DEFAULT_PRODUCTION_BASE_URL, NetworkConfig.getLastKnownGoodBaseUrl())
        assertNull(NetworkConfig.getFallbackBaseUrl())
        assertEquals(NetworkConfig.DEFAULT_PRODUCTION_BASE_URL, NetworkConfig.rollbackToSafeBaseUrl())
    }

    @Test
    fun `refreshRemoteConfigIfStale deduplicates rapid back-to-back calls`() = runTest {
        val repo = FakeSyncRepository().apply {
            healthResults.add(ApiResult.Success(true))
            syncResult = ApiResult.Success(
                RemoteSyncBundle(configRevision = 12L, settings = AndroidAppSettings(configRevision = 12L)),
            )
        }
        val vm = RihlaAppViewModel(repo)
        advanceUntilIdle()
        val callsAfterBootstrap = repo.syncCalls

        vm.refreshRemoteConfigIfStale()
        vm.refreshRemoteConfigIfStale()
        advanceUntilIdle()
        assertEquals(callsAfterBootstrap, repo.syncCalls)
    }

    @Test
    fun `offline cached session recovers and syncs newer revision when reconnected`() = runTest {
        val repo = FakeSyncRepository().apply {
            cachedBundle = RemoteSyncBundle(
                configRevision = 3L,
                settings = AndroidAppSettings(configRevision = 3L, appName = "قديم"),
            )
            cachedRevision = 3L
            healthResults.add(ApiResult.Error(ApiError.NetworkUnavailable("offline")))
        }
        val vm = RihlaAppViewModel(repo)
        advanceUntilIdle()
        assertEquals(RemoteSyncStatus.CACHED_OFFLINE, vm.syncStatus.value)
        assertEquals("قديم", vm.appSettings.value.appName)

        // Simulate network returning and server publishing revision 4
        repo.healthResults.add(ApiResult.Success(true))
        repo.syncResult = ApiResult.Success(
            RemoteSyncBundle(
                configRevision = 4L,
                settings = AndroidAppSettings(configRevision = 4L, appName = "محدّث"),
            ),
        )
        vm.bootstrapSession()
        advanceUntilIdle()
        assertEquals(RemoteSyncStatus.SYNCED, vm.syncStatus.value)
        assertEquals(4L, vm.configRevision.value)
        assertEquals("محدّث", vm.appSettings.value.appName)
        assertNull(vm.splashError.value)
    }

    @Test
    fun `visual layouts clear on explicit empty list, survive offline failure, and flag cache provenance`() = runTest {
        val homeLayout = com.example.domain.model.VisualLayoutScreen(
            id = "10",
            screenKey = "home",
            versionNumber = 2,
            elements = listOf(
                com.example.domain.model.VisualLayoutElement(
                    id = "el_welcome",
                    type = "announcement",
                    sortOrder = 0,
                    isVisible = true,
                    props = com.example.domain.model.VisualLayoutProps(titleAr = "مرحبًا بك في هيا نسافر"),
                ),
            ),
        )
        val repo = FakeSyncRepository().apply {
            cachedBundle = RemoteSyncBundle(
                configRevision = 5L,
                publishedLayouts = listOf(homeLayout),
                hasLayoutsField = true,
            )
            cachedRevision = 5L
            healthResults.add(ApiResult.Error(ApiError.NetworkUnavailable("offline")))
        }

        // 1) Offline failure preserves last valid cached layout & marks provenance as cached
        val vm = RihlaAppViewModel(repo)
        advanceUntilIdle()
        assertEquals(RemoteSyncStatus.CACHED_OFFLINE, vm.syncStatus.value)
        assertEquals(true, vm.visualLayoutsFromCache.value)
        assertEquals("مرحبًا بك في هيا نسافر", vm.visualLayouts.value["home"]?.elements?.firstOrNull()?.props?.titleAr)

        // 2) Reconnect with older server omitting "layouts" key does NOT falsely wipe layout
        repo.healthResults.add(ApiResult.Success(true))
        repo.syncResult = ApiResult.Success(
            RemoteSyncBundle(
                configRevision = 6L,
                publishedLayouts = emptyList(),
                hasLayoutsField = false,
            ),
        )
        vm.bootstrapSession()
        advanceUntilIdle()
        assertEquals(RemoteSyncStatus.SYNCED, vm.syncStatus.value)
        assertEquals(1, vm.visualLayouts.value.size)

        // 3) Server explicitly returns "layouts": [] -> stale layout MUST be cleared
        repo.healthResults.add(ApiResult.Success(true))
        repo.syncResult = ApiResult.Success(
            RemoteSyncBundle(
                configRevision = 7L,
                publishedLayouts = emptyList(),
                hasLayoutsField = true,
            ),
        )
        vm.bootstrapSession()
        advanceUntilIdle()
        assertEquals(RemoteSyncStatus.SYNCED, vm.syncStatus.value)
        assertEquals(false, vm.visualLayoutsFromCache.value)
        assertTrue(vm.visualLayouts.value.isEmpty())

        // 4) Server publishes new layout -> delivered and marked non-cached
        repo.healthResults.add(ApiResult.Success(true))
        repo.syncResult = ApiResult.Success(
            RemoteSyncBundle(
                configRevision = 8L,
                publishedLayouts = listOf(homeLayout.copy(versionNumber = 3)),
                hasLayoutsField = true,
            ),
        )
        vm.bootstrapSession()
        advanceUntilIdle()
        assertEquals(3, vm.visualLayouts.value["home"]?.versionNumber)
        assertEquals(false, vm.visualLayoutsFromCache.value)
    }

    private class FakeSyncRepository : RihlaRepository {
        override val languageFlow: Flow<AppLanguage> = MutableStateFlow(AppLanguage.ARABIC)
        override val themeModeFlow: Flow<ThemeMode> = MutableStateFlow(ThemeMode.DARK)

        var cachedBundle: RemoteSyncBundle? = null
        var cachedRevision: Long = 0L
        var lastSyncAt: Long = 0L
        val healthResults = ArrayDeque<ApiResult<Boolean>>()
        var syncResult: ApiResult<RemoteSyncBundle> = ApiResult.Error(ApiError.UnsupportedEndpoint("none"))
        var legacyStatus: AppStatusInfo = AppStatusInfo()
        var legacySettings: AndroidAppSettings = AndroidAppSettings()
        var rollbackCalls = 0
        var markHealthyCalls = 0
        var legacySettingsCalls = 0
        var syncCalls = 0

        override suspend fun setLanguage(language: AppLanguage) {}
        override suspend fun setThemeMode(mode: ThemeMode) {}

        override suspend fun checkHealth(): ApiResult<Boolean> =
            if (healthResults.isNotEmpty()) healthResults.removeFirst() else ApiResult.Success(true)

        override suspend fun loadCachedRemoteConfig(): RemoteSyncBundle? = cachedBundle
        override suspend fun getCachedConfigRevision(): Long = cachedRevision
        override suspend fun getLastSyncAtMs(): Long = lastSyncAt

        override suspend fun syncAndroidConfig(
            sinceRevision: Long,
            currentVersion: String,
            buildNumber: Int,
        ): ApiResult<RemoteSyncBundle> {
            syncCalls++
            val res = syncResult
            if (res is ApiResult.Success && !res.data.upToDate) {
                cachedRevision = res.data.configRevision
                lastSyncAt = 1_700_000_000_000L
            }
            return res
        }

        override suspend fun rollbackApiBaseUrl(): String {
            rollbackCalls++
            return NetworkConfig.rollbackToSafeBaseUrl()
        }

        override suspend fun markCurrentBaseUrlHealthy() {
            markHealthyCalls++
            NetworkConfig.markCurrentAsLastKnownGood()
        }

        override suspend fun getAppStatus(): ApiResult<AppStatusInfo> = ApiResult.Success(legacyStatus)
        override suspend fun getAndroidAppSettings(): ApiResult<AndroidAppSettings> {
            legacySettingsCalls++
            return ApiResult.Success(legacySettings)
        }
        override suspend fun checkAppVersion(currentVersion: String): ApiResult<AppVersionInfo> =
            ApiResult.Success(AppVersionInfo())

        // Unused interface methods
        override suspend fun getCurrentUser(): ApiResult<UserProfile> =
            ApiResult.Error(ApiError.SessionExpired())
        override suspend fun login(identifier: String, password: String): ApiResult<LoginOutcome> =
            ApiResult.Error(ApiError.SessionExpired())
        override suspend fun register(
            fullName: String,
            phoneCountryCode: String,
            phone: String,
            countryId: String,
            cityId: String,
            email: String,
            password: String,
        ): ApiResult<LoginOutcome> = ApiResult.Error(ApiError.UnsupportedEndpoint(""))
        override suspend fun getOtpChannels(): ApiResult<List<OtpChannel>> = ApiResult.Success(emptyList())
        override suspend fun requestOtp(identifier: String, purpose: OtpPurpose, channel: String?): ApiResult<OtpChallenge> =
            ApiResult.Error(ApiError.UnsupportedEndpoint(""))
        override suspend fun resendOtp(challengeId: String, channel: String): ApiResult<OtpChallenge> =
            ApiResult.Error(ApiError.UnsupportedEndpoint(""))
        override suspend fun verifyOtp(challengeId: String, code: String, purpose: OtpPurpose): ApiResult<UserProfile?> =
            ApiResult.Error(ApiError.UnsupportedEndpoint(""))
        override suspend fun requestPasswordRecovery(identifier: String): ApiResult<OtpChallenge> =
            ApiResult.Error(ApiError.UnsupportedEndpoint(""))
        override suspend fun resetPassword(challengeId: String, newPassword: String): ApiResult<Unit> =
            ApiResult.Error(ApiError.UnsupportedEndpoint(""))
        override suspend fun updateProfile(
            fullName: String,
            email: String,
            phoneCountryCode: String,
            phone: String,
            newPassword: String?,
        ): ApiResult<UserProfile> = ApiResult.Error(ApiError.UnsupportedEndpoint(""))
        override suspend fun uploadProfileImage(bytes: ByteArray, fileName: String, mimeType: String): ApiResult<UserProfile> =
            ApiResult.Error(ApiError.UnsupportedEndpoint(""))
        override suspend fun logout() {}
        override suspend fun getCountries(): ApiResult<List<CountryOption>> = ApiResult.Success(emptyList())
        override suspend fun getCities(countryId: String?): ApiResult<List<CityOption>> = ApiResult.Success(emptyList())
        override suspend fun getUpcomingTrips(limit: Int): ApiResult<List<TripSummary>> = ApiResult.Success(emptyList())
        override suspend fun searchTrips(
            originCityId: String,
            destinationCityId: String,
            date: String,
            passengers: Int,
        ): ApiResult<List<TripSummary>> = ApiResult.Success(emptyList())
        override suspend fun getTripDetail(tripId: String): ApiResult<TripDetail> =
            ApiResult.Error(ApiError.NotFound(""))
        override suspend fun getSeatMap(tripId: String, segmentId: String?): ApiResult<SeatMap> =
            ApiResult.Error(ApiError.NotFound(""))
        override suspend fun getPaymentChannels(): ApiResult<List<PaymentChannelOption>> = ApiResult.Success(emptyList())
        override suspend fun createBooking(
            tripId: String,
            segmentId: String?,
            seatIds: List<String>,
            passengers: List<PassengerForm>,
            paymentChannelCode: String?,
            bankAccountId: String?,
            transferReference: String?,
        ): ApiResult<BookingRecord> = ApiResult.Error(ApiError.UnsupportedEndpoint(""))
        override suspend fun getBookings(): ApiResult<List<BookingRecord>> = ApiResult.Success(emptyList())
        override suspend fun getBookingDetail(bookingId: String): ApiResult<BookingRecord> =
            ApiResult.Error(ApiError.NotFound(""))
        override suspend fun cancelBooking(bookingId: String, reason: String?): ApiResult<BookingRecord> =
            ApiResult.Error(ApiError.UnsupportedEndpoint(""))
        override suspend fun submitPaymentProof(
            bookingId: String,
            paymentChannelCode: String?,
            bankAccountId: String?,
            transferReference: String?,
            receiptBytes: ByteArray?,
            receiptFileName: String?,
            receiptMimeType: String?,
        ): ApiResult<BookingRecord> = ApiResult.Error(ApiError.UnsupportedEndpoint(""))
        override suspend fun getTickets(): ApiResult<List<TicketRecord>> = ApiResult.Success(emptyList())
        override suspend fun getTicketDetail(ticketId: String): ApiResult<TicketRecord> =
            ApiResult.Error(ApiError.NotFound(""))
        override suspend fun getNotifications(): ApiResult<List<AppNotification>> = ApiResult.Success(emptyList())
        override suspend fun markNotificationRead(notificationId: String): ApiResult<Unit> = ApiResult.Success(Unit)
    }
}
