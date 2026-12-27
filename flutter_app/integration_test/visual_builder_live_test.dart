import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:hayya_nsaffer/core/config/network_config.dart';
import 'package:hayya_nsaffer/core/network/api_client.dart';
import 'package:hayya_nsaffer/core/security/secure_session_store.dart';
import 'package:hayya_nsaffer/data/repositories/hayya_repository.dart';
import 'package:hayya_nsaffer/domain/models/visual_layout_models.dart';
import 'package:hayya_nsaffer/presentation/widgets/visual_layout_section.dart';

/// اختبار تكامل حقيقي لمصمم التطبيق المرئي على جهاز/محاكي.
///
/// التشغيل:
///   flutter test integration_test/visual_builder_live_test.dart -d <device>
/// مع اختبار الشبكة الحي (اختياري):
///   flutter test integration_test/visual_builder_live_test.dart -d <device> \
///     --dart-define=HAYYA_E2E_LIVE=true
///
/// لا يحتوي هذا الملف أي اختبار شكلي؛ كل تأكيد يتحقق من سلوك فعلي.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const liveEnabled = bool.fromEnvironment('HAYYA_E2E_LIVE');

  testWidgets('الأمان: الرابط الأساسي إنتاجي HTTPS وليس مضيفًا محليًا', (tester) async {
    final base = NetworkConfig.baseUrl;
    expect(base.startsWith('https://'), isTrue, reason: 'baseUrl=$base');
    expect(base.contains('localhost'), isFalse);
    expect(base.contains('127.0.0.1'), isFalse);
    expect(base.contains('10.0.2.2'), isFalse);
    // روابط غير آمنة تُستبعد.
    expect(NetworkConfig.resolveLinkUrl('javascript:alert(1)'), isNull);
  });

  testWidgets('العقد: حزمة مزامنة منشورة تُفسَّر وتُعرض فعليًا على الشاشة',
      (tester) async {
    // بنية مطابقة حرفيًا لمخرجات settings/android-app/sync (formatRow + sanitizeElements).
    final bundle = AppLayoutBundle.fromJson(<String, dynamic>{
      'config_revision': 12,
      'up_to_date': false,
      'sync_interval_minutes': 30,
      'layouts': [
        {
          'id': 5,
          'screen_key': 'home',
          'version_number': 3,
          'status': 'published',
          'min_app_version': '1.0',
          'schema_version': 1,
          'change_note': '',
          'elements': [
            {
              'id': 'welcome_announcement',
              'type': 'announcement',
              'sort_order': 0,
              'is_visible': true,
              'props': {
                'title_ar': 'مرحبًا بك في هيا نسافر',
                'title_en': 'Welcome to Hayya Nsaffer',
                'body_ar': 'احجز رحلتك بسهولة.',
                'body_en': 'Book your trip easily.',
                'font_size': 15,
                'font_weight': 'bold',
                'align': 'start',
                'text_color': '#FFFFFF',
                'bg_color': '#0B2D5D',
                'border_color': '#0B2D5D',
                'border_width': 0,
                'corner_radius': 18,
                'padding_dp': 16,
                'margin_bottom_dp': 12,
                'width_percent': 100,
                'height_dp': 0,
                'aspect_ratio': '16:9',
                'image_url': '',
                'image_fit': 'cover',
                'alt_text': '',
                'icon': 'megaphone',
                'button_shape': 'rounded',
                'action': 'trips',
                'action_url': '',
                'data_source': 'static',
              },
            },
          ],
        },
      ],
    });

    expect(bundle.upToDate, isFalse);
    final layout = bundle.screen('home');
    expect(layout, isNotNull);
    expect(layout!.visibleElements().length, 1);

    String? action;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: VisualLayoutSection(
            layout: layout,
            isArabic: true,
            onAction: (a, _) => action = a,
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('مرحبًا بك في هيا نسافر'), findsOneWidget);
    expect(find.text('احجز رحلتك بسهولة.'), findsOneWidget);

    await tester.tap(find.byType(ElevatedButton));
    await tester.pump();
    expect(action, 'trips');
  });

  testWidgets('الشبكة الحية: sync يعيد حزمة صالحة قابلة للتفسير', (tester) async {
    if (!liveEnabled) {
      markTestSkipped(
        'اختبار الشبكة الحي مُعطّل افتراضيًا. فعّله بـ --dart-define=HAYYA_E2E_LIVE=true على جهاز متصل.',
      );
      return;
    }
    final storage = SecureSessionStore();
    final api = ApiClient(storage: storage);
    final repository = HayyaRepository(api: api, storage: storage);

    final res = await repository.syncAppConfig(force: true);
    expect(res.isSuccess, isTrue, reason: res.error?.message ?? 'فشل المزامنة');
    final bundle = res.data!;
    expect(bundle.configRevision >= 1, isTrue);
    // كل تصميم مُستلَم يجب أن يحمل مفتاح شاشة صالحًا.
    for (final screen in bundle.layouts.values) {
      expect(screen.screenKey.isNotEmpty, isTrue);
    }
  });
}
