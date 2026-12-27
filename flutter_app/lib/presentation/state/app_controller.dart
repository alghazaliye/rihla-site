import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

import '../../core/network/error_report_queue.dart';
import '../../core/security/secure_session_store.dart';
import '../../data/repositories/hayya_repository.dart';
import '../../domain/models/config_models.dart';
import '../../domain/models/core_models.dart';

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

  String? bootstrapError;

  bool get isArabic => language == AppLanguage.arabic;
  bool get isAuthenticated => sessionPhase == SessionPhase.authenticated;
  int get unreadNotifications => notifications.where((n) => !n.isRead).length;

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

    // Wave 3: session restoration + flush queued error reports
    final existingToken = await storage.getBearerToken();
    if (existingToken != null && existingToken.isNotEmpty) {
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
