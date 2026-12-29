import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

abstract class SessionStorage {
  Future<String?> getBearerToken();
  Future<void> saveBearerToken(String? token);
  Future<String?> getCsrfToken();
  Future<void> saveCsrfToken(String? token);
  Future<String?> getCookieHeader();
  Future<void> saveCookieHeader(String? cookie);
  Future<String?> getTrustToken();
  Future<void> saveTrustToken(String? token);
  Future<String?> getTrustExpiresAt();
  Future<void> saveTrustExpiresAt(String? expiresAt);
  Future<String> getDeviceIdentifier();
  Future<void> clearSession();

  Future<String> getLanguageCode();
  Future<bool> hasExplicitLanguage();
  Future<void> setLanguageCode(String code);
  Future<String> getThemeModeCode();
  Future<void> setThemeModeCode(String code);
  Future<String> getTimezone();
  Future<void> setTimezone(String tz);
  Future<bool> isOnboardingSeen();
  Future<void> setOnboardingSeen(bool seen);

  /// آخر نسخة تصميم صالحة (layouts) للاحتفاظ بها عند انقطاع الاتصال.
  Future<String?> getLayoutCacheJson();
  Future<void> saveLayoutCacheJson(String? json);

  /// رقم نسخة الإعدادات المخزّن محليًا لدعم since_revision.
  Future<int> getConfigRevision();
  Future<void> setConfigRevision(int revision);

  /// آخر نسخة صالحة من بيانات صور التطبيق (splash, hero, ads, offers) وسياسة البداية.
  Future<String?> getMediaCacheJson();
  Future<void> saveMediaCacheJson(String? json);

  /// وقت آخر عرض لشاشة البداية الديناميكية (لدعم سياسات daily و first_launch).
  Future<String?> getLastSplashShownAt();
  Future<void> setLastSplashShownAt(String? iso);
}

class SecureSessionStore implements SessionStorage {
  SecureSessionStore({
    FlutterSecureStorage? secureStorage,
  }) : _secure = secureStorage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock_this_device,
              ),
            );

  final FlutterSecureStorage _secure;

  static const _kBearer = 'enc_bearer_token';
  static const _kCsrf = 'enc_csrf_token';
  static const _kCookies = 'enc_session_cookies';
  static const _kTrust = 'enc_trust_token';
  static const _kTrustExp = 'enc_trust_expires_at';
  static const _kDeviceId = 'enc_device_identifier';

  static const _kLanguage = 'app_language';
  static const _kTheme = 'theme_mode';
  static const _kTimezone = 'user_timezone';
  static const _kOnboarding = 'onboarding_seen';
  static const _kLayoutCache = 'enc_layout_cache';
  static const _kConfigRevision = 'config_revision';
  static const _kMediaCache = 'app_media_cache_json';
  static const _kLastSplashShownAt = 'last_splash_shown_at';

  Future<void> _writeOrDelete(String key, String? value) async {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      await _secure.delete(key: key);
    } else {
      await _secure.write(key: key, value: trimmed);
    }
  }

  @override
  Future<String?> getBearerToken() => _secure.read(key: _kBearer);

  @override
  Future<void> saveBearerToken(String? token) => _writeOrDelete(_kBearer, token);

  @override
  Future<String?> getCsrfToken() => _secure.read(key: _kCsrf);

  @override
  Future<void> saveCsrfToken(String? token) => _writeOrDelete(_kCsrf, token);

  @override
  Future<String?> getCookieHeader() => _secure.read(key: _kCookies);

  @override
  Future<void> saveCookieHeader(String? cookie) =>
      _writeOrDelete(_kCookies, cookie);

  @override
  Future<String?> getTrustToken() => _secure.read(key: _kTrust);

  @override
  Future<void> saveTrustToken(String? token) => _writeOrDelete(_kTrust, token);

  @override
  Future<String?> getTrustExpiresAt() => _secure.read(key: _kTrustExp);

  @override
  Future<void> saveTrustExpiresAt(String? expiresAt) =>
      _writeOrDelete(_kTrustExp, expiresAt);

  @override
  Future<String> getDeviceIdentifier() async {
    final existing = await _secure.read(key: _kDeviceId);
    if (existing != null && existing.isNotEmpty) return existing;
    final generated = const Uuid().v4();
    await _secure.write(key: _kDeviceId, value: generated);
    return generated;
  }

  @override
  Future<void> clearSession() async {
    await Future.wait([
      _secure.delete(key: _kBearer),
      _secure.delete(key: _kCsrf),
      _secure.delete(key: _kCookies),
      _secure.delete(key: _kTrust),
      _secure.delete(key: _kTrustExp),
    ]);
  }

  @override
  Future<String> getLanguageCode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kLanguage) ?? 'ar';
  }

  @override
  Future<bool> hasExplicitLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey(_kLanguage);
  }

  @override
  Future<void> setLanguageCode(String code) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLanguage, code == 'en' ? 'en' : 'ar');
  }

  @override
  Future<String> getThemeModeCode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kTheme) ?? 'light';
  }

  @override
  Future<void> setThemeModeCode(String code) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kTheme, code);
  }

  @override
  Future<String> getTimezone() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_kTimezone);
    return (value == null || value.isEmpty) ? 'Asia/Riyadh' : value;
  }

  @override
  Future<void> setTimezone(String tz) async {
    final prefs = await SharedPreferences.getInstance();
    final clean = tz.trim();
    await prefs.setString(_kTimezone, clean.isEmpty ? 'Asia/Riyadh' : clean);
  }

  @override
  Future<bool> isOnboardingSeen() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kOnboarding) ?? false;
  }

  @override
  Future<void> setOnboardingSeen(bool seen) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kOnboarding, seen);
  }

  @override
  Future<String?> getLayoutCacheJson() => _secure.read(key: _kLayoutCache);

  @override
  Future<void> saveLayoutCacheJson(String? json) =>
      _writeOrDelete(_kLayoutCache, json);

  @override
  Future<int> getConfigRevision() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_kConfigRevision) ?? 0;
  }

  @override
  Future<void> setConfigRevision(int revision) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kConfigRevision, revision < 0 ? 0 : revision);
  }

  @override
  Future<String?> getMediaCacheJson() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kMediaCache);
    return (raw == null || raw.isEmpty) ? null : raw;
  }

  @override
  Future<void> saveMediaCacheJson(String? json) async {
    final prefs = await SharedPreferences.getInstance();
    if (json == null || json.isEmpty) {
      await prefs.remove(_kMediaCache);
    } else {
      await prefs.setString(_kMediaCache, json);
    }
  }

  @override
  Future<String?> getLastSplashShownAt() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kLastSplashShownAt);
    return (raw == null || raw.isEmpty) ? null : raw;
  }

  @override
  Future<void> setLastSplashShownAt(String? iso) async {
    final prefs = await SharedPreferences.getInstance();
    if (iso == null || iso.isEmpty) {
      await prefs.remove(_kLastSplashShownAt);
    } else {
      await prefs.setString(_kLastSplashShownAt, iso);
    }
  }
}
