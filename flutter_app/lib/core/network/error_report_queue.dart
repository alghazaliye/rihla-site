import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'api_client.dart';

/// Persists non-sensitive error reports locally and flushes them to `app/error-reports`
/// once connectivity resumes (parity with Android `ErrorReportQueueManager`).
class ErrorReportQueue {
  ErrorReportQueue({required this.api});

  final ApiClient api;
  static const _storageKey = 'hayya_pending_error_reports_v1';
  static const _maxQueued = 25;

  Future<void> enqueue({
    required String message,
    required String category,
    String screen = '',
    String appVersion = '1.1.0',
  }) async {
    final trimmed = message.trim();
    if (trimmed.isEmpty) return;

    final report = <String, dynamic>{
      'message': trimmed.length > 500 ? trimmed.substring(0, 500) : trimmed,
      'category': category.trim().isEmpty ? 'client_error' : category.trim(),
      'screen': screen.trim(),
      'app_version': appVersion,
      'platform': 'flutter',
      'occurred_at': DateTime.now().toUtc().toIso8601String(),
    };

    final res = await api.postRoute('app/error-reports', body: report);
    if (res.isSuccess) return;

    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getStringList(_storageKey) ?? <String>[];
    final next = <String>[...existing, jsonEncode(report)];
    if (next.length > _maxQueued) {
      next.removeRange(0, next.length - _maxQueued);
    }
    await prefs.setStringList(_storageKey, next);
  }

  Future<int> flushPending() async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getStringList(_storageKey) ?? <String>[];
    if (existing.isEmpty) return 0;

    final remaining = <String>[];
    var sent = 0;
    for (final raw in existing) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          final res = await api.postRoute('app/error-reports', body: decoded);
          if (res.isSuccess) {
            sent++;
          } else {
            remaining.add(raw);
          }
        }
      } catch (_) {
        // Drop malformed entries so queue cannot get stuck.
      }
    }
    await prefs.setStringList(_storageKey, remaining);
    return sent;
  }

  Future<int> pendingCount() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_storageKey) ?? const []).length;
  }
}
