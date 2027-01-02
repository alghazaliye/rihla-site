import 'package:flutter/foundation.dart' show kReleaseMode;

class NetworkConfig {
  NetworkConfig._();

  static const String defaultProductionBaseUrl =
      'https://hayyansaffer.mihosting.site/api/v1/';
  static const Duration connectTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);
  static const Duration sendTimeout = Duration(seconds: 30);

  static const List<String> _legacyOrBlockedHosts = [
    'YOUR_DOMAIN',
    'rihla.kesug.com',
    '100.88.166.4',
    '10.0.2.2',
    'localhost',
    '127.0.0.1',
    ':8081',
  ];

  static const Set<String> _debugLoopbackHosts = {
    'localhost',
    '127.0.0.1',
    '10.0.2.2',
    '10.0.3.2',
    '::1',
  };

  /// Optional compile-time override via `--dart-define=HAYYA_API_BASE_URL=https://...`
  static const String _envBaseUrl = String.fromEnvironment(
    'HAYYA_API_BASE_URL',
    defaultValue: '',
  );

  /// Must be explicitly enabled in debug/profile builds only:
  /// `--dart-define=HAYYA_ALLOW_LOCAL_HTTP=true`
  /// Always ignored in release builds (`kReleaseMode == true`).
  static const bool _allowLocalHttpFlag = bool.fromEnvironment(
    'HAYYA_ALLOW_LOCAL_HTTP',
    defaultValue: false,
  );

  static bool get allowLocalHttpForDebug => !kReleaseMode && _allowLocalHttpFlag;

  static String get baseUrl =>
      sanitizeBaseUrl(_envBaseUrl, allowLocalHttp: allowLocalHttpForDebug);

  static String sanitizeBaseUrl(
    String? candidate, {
    bool allowLocalHttp = false,
  }) {
    final trimmed = (candidate ?? '').trim();
    if (trimmed.isEmpty) {
      return defaultProductionBaseUrl;
    }
    final lower = trimmed.toLowerCase();
    final isHttps = lower.startsWith('https://');
    final isHttp = lower.startsWith('http://');

    if (isHttp) {
      if (kReleaseMode || !allowLocalHttp) {
        return defaultProductionBaseUrl;
      }
      final uri = Uri.tryParse(trimmed);
      final host = uri?.host.toLowerCase() ?? '';
      if (uri == null || !_debugLoopbackHosts.contains(host)) {
        return defaultProductionBaseUrl;
      }
    } else if (!isHttps ||
        _legacyOrBlockedHosts.any(
          (host) => lower.contains(host.toLowerCase()),
        )) {
      return defaultProductionBaseUrl;
    }

    final idx = lower.indexOf('index.php');
    final cleaned = idx >= 0 ? trimmed.substring(0, idx) : trimmed;
    final normalized = cleaned.isEmpty ? defaultProductionBaseUrl : cleaned;
    return normalized.endsWith('/') ? normalized : '$normalized/';
  }

  /// Resolves relative media paths from the PHP backend against the site origin.
  static String? resolveMediaUrl(String? rawPath, {String? baseOverride}) {
    final cleaned = (rawPath ?? '')
        .trim()
        .replaceAll('"', '')
        .replaceAll("'", '')
        .replaceAll('\\', '/')
        .trim();
    final lowerCleaned = cleaned.toLowerCase();
    if (cleaned.isEmpty ||
        lowerCleaned == 'null' ||
        lowerCleaned == 'undefined' ||
        lowerCleaned == 'false' ||
        lowerCleaned.startsWith('javascript:') ||
        lowerCleaned.startsWith('data:') ||
        lowerCleaned.startsWith('vbscript:') ||
        lowerCleaned.startsWith('file:') ||
        cleaned.contains('..')) {
      return null;
    }

    final base = sanitizeBaseUrl(
      baseOverride ?? baseUrl,
      allowLocalHttp: allowLocalHttpForDebug,
    );
    final apiIdx = base.toLowerCase().indexOf('/api/');
    final siteRoot = apiIdx > 0 ? base.substring(0, apiIdx + 1) : base;
    final uri = Uri.tryParse(siteRoot);
    if (uri == null || !uri.hasScheme) return null;

    if (cleaned.startsWith('//')) {
      return '${uri.scheme}:$cleaned'.replaceAll(' ', '%20');
    }
    if (lowerCleaned.startsWith('https://') ||
        lowerCleaned.startsWith('http://')) {
      final candidate = Uri.tryParse(cleaned);
      if (candidate == null) return null;
      final h = candidate.host.toLowerCase();
      if (h == 'localhost' ||
          h == '127.0.0.1' ||
          h == '0.0.0.0' ||
          h == '::1') {
        final rel = candidate.path.replaceFirst(RegExp('^/+'), '');
        return '$siteRoot$rel'.replaceAll(' ', '%20');
      }
      return cleaned.replaceAll(' ', '%20');
    }
    final rel = cleaned.replaceFirst(RegExp('^/+'), '');
    if (rel.isEmpty) return null;
    return '$siteRoot$rel'.replaceAll(' ', '%20');
  }

  /// Allows only https:// absolute links or safe relative paths starting with `/`.
  static String? resolveLinkUrl(String? rawPath) {
    final trimmed = (rawPath ?? '').trim();
    if (trimmed.isEmpty) return null;
    final lower = trimmed.toLowerCase();
    if (lower.startsWith('https://')) {
      return resolveMediaUrl(trimmed);
    }
    if (trimmed.startsWith('/') && !trimmed.startsWith('//')) {
      return resolveMediaUrl(trimmed);
    }
    return null;
  }
}
