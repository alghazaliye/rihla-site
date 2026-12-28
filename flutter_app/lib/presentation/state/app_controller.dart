import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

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
  AppThemeSetting themeSetting = AppThemeSetting.dark;
  String timezone = 'Asia/Riyadh';
  bool onboardingSeen = false;
  bool isOffline = false;

  SessionPhase sessionPhase = SessionPhase.checking;
  UserProfile? currentUser;
  String? sessionNotice;

  AppStatusInfo appStatus = const AppStatusInfo();
  AppRemoteSettings appSettings = const AppRemoteSettings();
  AppVersionInfo appVersion = const AppVersionInfo();
  List<AppSectionItem> appSections = const [];
  List<HomeBannerItem> homeBanners = const [];
  List<AppNotification> notifications = const [];
  bool optionalUpdateDismissed = false;
  String? pendingReturnRoute;

  // --- مصمم التطبيق المرئي: التصاميم المنشورة من لوحة التحكم ---
  Map<String, VisualLayoutScreen> layouts = const {};
  int configRevision = 0;
  bool layoutsLoading = false;
  String? layoutsError;

  String? bootstrapError;

  bool get isArabic => language == AppLanguage.arabic;
  bool get isAuthenticated => sessionPhase == SessionPhase.authenticated;
  int get unreadNotifications => notifications.where((n) => !n.isRead).length;

  /// التصميم المنشور لشاشة محددة (أو null عند عدم وجود تصميم منشور).
  VisualLayoutScreen? layoutFor(String screenKey) => layouts[screenKey];

  Future<void> bootstrap() async {
    bootstrapError = null;
    sessionPhase = SessionPhase.checking;
    notifyListeners();

    language = AppLanguage.fromCode(await storage.getLanguageCode());
    themeSetting = AppThemeSetting.fromCode(await storage.getThemeModeCode());
    timezone = await storage.getTimezone();
    onboardingSeen = await storage.isOnboardingSeen();

    _watchConnectivity();

    // Wave 1: essential health + status + settings (small batches avoid WAF rate triggers)
    final health = await repository.checkHealth();
    if (health.isFailure) {
      bootstrapError = health.error?.message;
    }
    final statusRes = await repository.getAppStatus();
    if (statusRes.isSuccess) appStatus = statusRes.data!;
    final settingsRes = await repository.getAppSettings();
    if (settingsRes.isSuccess) appSettings = settingsRes.data!;

    // Wave 2: version + sections + banners
    final versionRes = await repository.checkAppVersion('1.1');
    if (versionRes.isSuccess) appVersion = versionRes.data!;
    final sectionsRes = await repository.getAppSections();
    if (sectionsRes.isSuccess) appSections = sectionsRes.data!;
    final bannersRes = await repository.getHomeBanners();
    if (bannersRes.isSuccess) homeBanners = bannersRes.data!;

    // Wave 2.5: published Visual Builder layouts (via existing sync bundle + since_revision)
    await loadLayouts();

    // Wave 3: session restoration + flush queued error reports
    // تُقبل جلسة الخادم سواء كانت برمز وصول (Bearer) أو بكوكي جلسة PHP؛ فالدخول
    // باستخدام Google (وبقية التدفقات) يُنشئ جلسة خادم وكوكي، وبدون هذا الفحص
    // كان التطبيق يبدو مسجَّلًا خروجه عند إعادة التشغيل.
    final existingToken = await storage.getBearerToken();
    final existingCookie = await storage.getCookieHeader();
    final hasStoredSession = (existingToken != null && existingToken.isNotEmpty) ||
        (existingCookie != null && existingCookie.isNotEmpty);
    if (hasStoredSession) {
      final meRes = await repository.getCurrentUser();
      if (meRes.isSuccess) {
        currentUser = meRes.data;
        sessionPhase = SessionPhase.authenticated;
        await loadNotifications();
      } else {
        await storage.clearSession();
        currentUser = null;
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

  void onAuthenticated(UserProfile user) {
    currentUser = user;
    sessionPhase = SessionPhase.authenticated;
    sessionNotice = null;
    notifyListeners();
    loadNotifications();
  }

  void onSessionExpired(String message, {String? returnRoute}) {
    currentUser = null;
    sessionPhase = SessionPhase.guest;
    sessionNotice = message;
    pendingReturnRoute = returnRoute;
    notifications = const [];
    notifyListeners();
  }

  Future<void> logout() async {
    await repository.logout();
    currentUser = null;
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

    if (!bundle.upToDate && bundle.layouts.isNotEmpty) {
      layouts = bundle.layouts;
      await _persistLayoutCache();
    }
    notifyListeners();
  }

  /// تحديث يدوي إجباري (للتحديث بعد النشر مباشرة من لوحة التحكم).
  Future<void> refreshLayouts() => loadLayouts(force: true);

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
