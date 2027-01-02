import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

import '../../core/media/app_media_cache.dart';
import '../../core/network/error_report_queue.dart';
import '../../core/security/secure_session_store.dart';
import '../../data/repositories/hayya_repository.dart';
import '../../domain/models/config_models.dart';
import '../../domain/models/core_models.dart';
import '../../domain/models/visual_layout_models.dart';

enum SessionPhase { checking, guest, authenticated }

class AppController extends ChangeNotifier {
  AppController({
    required this.repository,
    required this.storage,
    ErrorReportQueue? errorQueue,
  }) : errorQueue = errorQueue ?? ErrorReportQueue(api: repository.api);

  final HayyaRepository repository;
  final SessionStorage storage;
  final ErrorReportQueue errorQueue;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  AppLanguage language = AppLanguage.arabic;
  AppThemeSetting themeSetting = AppThemeSetting.light;
  String timezone = 'Asia/Riyadh';
  bool onboardingSeen = false;
  bool isOffline = false;

  SessionPhase sessionPhase = SessionPhase.checking;
  UserProfile? currentUser;
  String? sessionNotice;

  static const String appVersionName = '1.1.0';
  static const int appBuildNumber = 2;

  AppStatusInfo appStatus = const AppStatusInfo();
  AppRemoteSettings appSettings = const AppRemoteSettings();
  AppVersionInfo appVersion = const AppVersionInfo();
  bool get isUpdateRequired => appVersion.requiresForcedUpdate(
    currentVersion: appVersionName,
    currentBuildNumber: appBuildNumber,
  );
  DeviceStatusResult? currentDeviceStatus;
  bool pushNotificationsPref = true;
  List<AppSectionItem> appSections = const [];
  List<HomeBannerItem> homeBanners = const [];
  List<AppNotification> notifications = const [];
  bool optionalUpdateDismissed = false;
  String? pendingReturnRoute;

  // --- مصمم التطبيق المرئي وإدارة صور التطبيق ---
  Map<String, VisualLayoutScreen> layouts = const {};
  SplashDisplaySettings splashPolicy = const SplashDisplaySettings();
  DateTime? lastSplashShownAt;
  bool _splashShownThisSession = false;
  int configRevision = 0;
  bool layoutsLoading = false;
  String? layoutsError;

  String? bootstrapError;

  bool get isArabic => language == AppLanguage.arabic;
  bool get isAuthenticated => sessionPhase == SessionPhase.authenticated;
  int get unreadNotifications => notifications.where((n) => !n.isRead).length;
  TrustedDevicePolicy get trustedDevicePolicy => appStatus.trustedDevicePolicy;

  /// التصميم المنشور لشاشة محددة (أو null عند عدم وجود تصميم منشور).
  VisualLayoutScreen? layoutFor(String screenKey) => layouts[screenKey];

  /// صور شاشة البداية النشطة والمجدولة مرتبةً بـ sortOrder (مع دعم حقل splash_image_path القديم).
  List<HomeBannerItem> get activeSplashItems {
    final now = DateTime.now();
    final items =
        homeBanners
            .where((b) => b.isSplash && b.hasImage && b.isScheduleActive(now))
            .toList()
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    if (items.isNotEmpty) return items;

    final legacyImg =
        splashPolicy.fallbackImagePath ?? appSettings.splashImagePath;
    if (legacyImg != null && legacyImg.trim().isNotEmpty) {
      return [
        HomeBannerItem(
          id: 'legacy_splash',
          titleAr: appSettings.appName,
          titleEn: 'HAYYA NSAFFER',
          bodyAr: appSettings.introText,
          imageUrl: legacyImg,
          category: 'splash',
          placement: 'splash_fullscreen',
          durationMs: 2800,
          scaleMode: splashPolicy.scaleMode,
          focalPoint: splashPolicy.focalPoint,
          showLogo: splashPolicy.showLogo,
          showText: splashPolicy.showText,
          showLoader: splashPolicy.showLoader,
          transitionType: splashPolicy.transitionType,
        ),
      ];
    }
    return const [];
  }

  /// هل يجب عرض شاشة البداية الديناميكية في هذا الإقلاع حسب السياسة المضبوطة من الإدارة؟
  bool get shouldPlayDynamicSplash =>
      SplashPolicyEvaluator.shouldShowDynamicSlides(
        policy: splashPolicy,
        hasActiveSlides: activeSplashItems.isNotEmpty,
        shownInCurrentSession: _splashShownThisSession,
        lastShownAt: lastSplashShownAt,
        now: DateTime.now(),
      );

  /// البنرات الرئيسية النشطة والمجدولة للواجهة الرئيسية.
  List<HomeBannerItem> get activeHeroBanners {
    final now = DateTime.now();
    return homeBanners
        .where((b) => b.isHeroBanner && b.isScheduleActive(now))
        .toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
  }

  /// إعلانات الصفحة الرئيسية النشطة والمجدولة في موضع محدد.
  List<HomeBannerItem> homeAdsFor(String placement) {
    final now = DateTime.now();
    return homeBanners
        .where(
          (b) =>
              b.isHomeAd && b.placement == placement && b.isScheduleActive(now),
        )
        .toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
  }

  /// العروض والحملات الترويجية النشطة والمجدولة.
  List<HomeBannerItem> get activeOffers {
    final now = DateTime.now();
    return homeBanners
        .where((b) => b.isOffer && b.isScheduleActive(now))
        .toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
  }

  Future<void> markSplashShown() async {
    _splashShownThisSession = true;
    final now = DateTime.now();
    lastSplashShownAt = now;
    try {
      await storage.setLastSplashShownAt(now.toIso8601String());
    } catch (_) {}
  }

  Future<void> bootstrap() async {
    bootstrapError = null;
    sessionPhase = SessionPhase.checking;

    final hasExplicitLang = await storage.hasExplicitLanguage();
    language = AppLanguage.fromCode(await storage.getLanguageCode());
    themeSetting = AppThemeSetting.fromCode(await storage.getThemeModeCode());
    timezone = await storage.getTimezone();
    onboardingSeen = await storage.isOnboardingSeen();

    // Restore cached splash/banners immediately so first launch frame has zero flicker offline
    await _restoreMediaCache();
    final lastSplashRaw = await storage.getLastSplashShownAt();
    if (lastSplashRaw != null) {
      lastSplashShownAt = DateTime.tryParse(lastSplashRaw);
    }
    notifyListeners();

    _watchConnectivity();

    // Wave 1: essential health + status + settings (small batches avoid WAF rate triggers)
    final health = await repository.checkHealth();
    if (health.isFailure) {
      bootstrapError = health.error?.message;
    }
    final statusRes = await repository.getAppStatus();
    if (statusRes.isSuccess) appStatus = statusRes.data!;
    final settingsRes = await repository.getAppSettings();
    if (settingsRes.isSuccess) {
      appSettings = settingsRes.data!;
      splashPolicy = settingsRes.data!.splashPolicy;
      repository.api.applyTimeouts(
        connectSeconds: appSettings.connectTimeoutSeconds,
        responseSeconds: appSettings.responseTimeoutSeconds,
      );
      if (!hasExplicitLang && appSettings.defaultLanguage.isNotEmpty) {
        language = AppLanguage.fromCode(appSettings.defaultLanguage);
      }
      await _persistMediaCache();
    }

    // Wave 2: version + sections + banners/media
    final versionRes = await repository.checkAppVersion(appVersionName);
    if (versionRes.isSuccess) appVersion = versionRes.data!;
    final sectionsRes = await repository.getAppSections();
    if (sectionsRes.isSuccess) appSections = sectionsRes.data!;
    final bannersRes = await repository.getHomeBanners();
    if (bannersRes.isSuccess) {
      homeBanners = bannersRes.data!;
      await _persistMediaCache();
      _prefetchPriorityMedia();
    }

    // Wave 2.5: published Visual Builder layouts & remote media (via sync bundle + since_revision)
    await loadLayouts();

    // Wave 3: session restoration + flush queued error reports
    // تُقبل جلسة الخادم سواء كانت برمز وصول (Bearer) أو بكوكي جلسة PHP؛ فالدخول
    // باستخدام Google (وبقية التدفقات) يُنشئ جلسة خادم وكوكي، وبدون هذا الفحص
    // كان التطبيق يبدو مسجَّلًا خروجه عند إعادة التشغيل.
    final existingToken = await storage.getBearerToken();
    final existingCookie = await storage.getCookieHeader();
    final hasStoredSession =
        (existingToken != null && existingToken.isNotEmpty) ||
        (existingCookie != null && existingCookie.isNotEmpty);
    if (hasStoredSession) {
      final meRes = await repository.getCurrentUser();
      if (meRes.isSuccess) {
        currentUser = meRes.data;
        sessionPhase = SessionPhase.authenticated;
        await loadNotifications();
        unawaited(checkCurrentDeviceStatus());
      } else {
        await storage.clearSession();
        currentUser = null;
        currentDeviceStatus = null;
        sessionPhase = SessionPhase.guest;
      }
    } else {
      sessionPhase = SessionPhase.guest;
    }
    if (!isOffline) {
      unawaited(errorQueue.flushPending());
    }
    notifyListeners();
  }

  void _watchConnectivity() {
    _connectivitySub?.cancel();
    _connectivitySub = Connectivity().onConnectivityChanged.listen((results) {
      final offline = results.every((r) => r == ConnectivityResult.none);
      if (offline != isOffline) {
        isOffline = offline;
        notifyListeners();
        if (!offline) {
          unawaited(errorQueue.flushPending());
        }
      }
    });
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    super.dispose();
  }

  Future<void> setLanguage(AppLanguage next) async {
    language = next;
    await storage.setLanguageCode(next.code);
    notifyListeners();
    if (isAuthenticated) {
      await repository.setServerLanguage(next.code);
    }
  }

  Future<void> setTheme(AppThemeSetting next) async {
    themeSetting = next;
    await storage.setThemeModeCode(next.code);
    notifyListeners();
  }

  Future<void> setTimezone(String tz) async {
    timezone = tz;
    await storage.setTimezone(tz);
    notifyListeners();
    if (isAuthenticated) {
      await repository.updateMyTimezone(tz);
    }
  }

  Future<void> markOnboardingSeen() async {
    onboardingSeen = true;
    await storage.setOnboardingSeen(true);
    notifyListeners();
  }

  void setPushNotificationsPref(bool enabled) {
    pushNotificationsPref = enabled;
    notifyListeners();
  }

  Future<void> checkCurrentDeviceStatus({String? deviceIdentifier}) async {
    if (!isAuthenticated) return;
    final res = await repository.getDeviceStatus(
      deviceIdentifier: deviceIdentifier,
    );
    if (res.isSuccess) {
      currentDeviceStatus = res.data;
      notifyListeners();
    }
  }

  void onAuthenticated(UserProfile user) {
    currentUser = user;
    sessionPhase = SessionPhase.authenticated;
    sessionNotice = null;
    notifyListeners();
    loadNotifications();
    unawaited(checkCurrentDeviceStatus());
  }

  void onSessionExpired(String message, {String? returnRoute}) {
    currentUser = null;
    currentDeviceStatus = null;
    sessionPhase = SessionPhase.guest;
    sessionNotice = message;
    pendingReturnRoute = returnRoute;
    notifications = const [];
    notifyListeners();
  }

  Future<void> logout() async {
    await repository.logout();
    currentUser = null;
    currentDeviceStatus = null;
    sessionPhase = SessionPhase.guest;
    notifications = const [];
    notifyListeners();
  }

  void dismissOptionalUpdate() {
    optionalUpdateDismissed = true;
    notifyListeners();
  }

  String? consumePendingReturnRoute() {
    final r = pendingReturnRoute;
    pendingReturnRoute = null;
    return r;
  }

  /// تحميل تصاميم المصمم المرئي المنشورة.
  ///
  /// - يستعيد آخر نسخة صالحة مخزّنة فورًا (للعمل دون اتصال).
  /// - يستخدم آلية المزامنة الموحّدة `settings/android-app/sync` مع `since_revision`.
  /// - عند `up_to_date = true` يُحتفظ بالنسخة المخزّنة.
  /// - عند فشل المزامنة يرجع إلى نقطة النهاية المخصّصة للتصاميم، ثم الكاش.
  /// - `force = true` يجلب الحزمة الكاملة (للتحديث اليدوي رغم عدم رفع config_revision).
  Future<void> loadLayouts({bool force = false}) async {
    await _restoreLayoutCache();
    layoutsLoading = true;
    layoutsError = null;
    notifyListeners();

    final storedRevision = await storage.getConfigRevision();
    final res = await repository.syncAppConfig(
      sinceRevision: storedRevision,
      force: force,
    );

    if (res.isFailure) {
      // مسار احتياطي: نقطة نهاية التصاميم المخصّصة (منشورة فقط).
      final alt = await repository.getPublishedLayouts();
      layoutsLoading = false;
      if (alt.isSuccess && alt.data!.isNotEmpty) {
        _applyLayouts(alt.data!);
        await _persistLayoutCache();
      } else {
        layoutsError = res.error?.message;
      }
      notifyListeners();
      return;
    }

    final bundle = res.data!;
    configRevision = bundle.configRevision;
    await storage.setConfigRevision(bundle.configRevision);
    layoutsLoading = false;

    if (!bundle.upToDate) {
      if (bundle.layouts.isNotEmpty) {
        layouts = bundle.layouts;
        await _persistLayoutCache();
      }
      if (bundle.homeElements.isNotEmpty || force) {
        homeBanners = bundle.homeElements;
      }
      if (bundle.splashPolicy != null) {
        splashPolicy = bundle.splashPolicy!;
      }
      await _persistMediaCache();
      _prefetchPriorityMedia();
    }
    notifyListeners();
  }

  /// تحديث يدوي إجباري (للتحديث بعد النشر مباشرة من لوحة التحكم دون إعادة بناء APK).
  Future<void> refreshLayouts() => loadLayouts(force: true);

  void _prefetchPriorityMedia() {
    if (isOffline) return;
    final urls = <String?>[
      splashPolicy.fallbackImagePath,
      splashPolicy.fallbackLogoPath,
      ...activeSplashItems.map((e) => e.imageUrl),
      ...activeHeroBanners.map((e) => e.imageUrl),
      ...activeOffers.map((e) => e.imageUrl),
    ];
    unawaited(AppMediaCache.prefetchMany(urls));
  }

  Future<void> _restoreMediaCache() async {
    final raw = await storage.getMediaCacheJson();
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final rawItems = decoded['home_elements'];
        if (rawItems is List) {
          homeBanners =
              rawItems
                  .whereType<Map<String, dynamic>>()
                  .map(HomeBannerItem.fromJson)
                  .toList()
                ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
        }
        final rawPolicy = decoded['splash_policy'];
        if (rawPolicy is Map<String, dynamic>) {
          splashPolicy = SplashDisplaySettings.fromJson(rawPolicy);
        }
      }
    } catch (_) {
      // تجاهل الكاش التالف دون تعطيل الإقلاع.
    }
  }

  Future<void> _persistMediaCache() async {
    final payload = <String, dynamic>{
      'config_revision': configRevision,
      'splash_policy': splashPolicy.toJson(),
      'home_elements': homeBanners.map((e) => e.toJson()).toList(),
    };
    try {
      await storage.saveMediaCacheJson(jsonEncode(payload));
    } catch (_) {}
  }

  void _applyLayouts(List<VisualLayoutScreen> screens) {
    layouts = {for (final s in screens) s.screenKey: s};
  }

  Future<void> _restoreLayoutCache() async {
    final raw = await storage.getLayoutCacheJson();
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final cached = AppLayoutBundle.fromJson(decoded);
        if (cached.layouts.isNotEmpty) layouts = cached.layouts;
      }
    } catch (_) {
      // تجاهل الكاش التالف دون تعطيل التطبيق.
    }
  }

  Future<void> _persistLayoutCache() async {
    if (layouts.isEmpty) return;
    final payload = <String, dynamic>{
      'config_revision': configRevision,
      'up_to_date': false,
      'layouts': layouts.values.map((s) => s.toJson()).toList(),
    };
    try {
      await storage.saveLayoutCacheJson(jsonEncode(payload));
    } catch (_) {
      // فشل التخزين المؤقت غير حرج.
    }
  }

  Future<void> loadNotifications() async {
    if (!isAuthenticated) return;
    final res = await repository.getNotifications();
    if (res.isSuccess) {
      notifications = res.data ?? const [];
      notifyListeners();
    }
  }

  Future<void> markNotificationRead(String id) async {
    final res = await repository.markNotificationRead(id);
    if (res.isSuccess) {
      notifications = notifications
          .map(
            (n) => n.id == id
                ? AppNotification(
                    id: n.id,
                    title: n.title,
                    body: n.body,
                    createdAt: n.createdAt,
                    isRead: true,
                    referenceType: n.referenceType,
                    referenceId: n.referenceId,
                  )
                : n,
          )
          .toList();
      notifyListeners();
    }
  }
}
