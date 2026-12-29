import 'package:flutter_test/flutter_test.dart';
import 'package:hayya_nsaffer/domain/models/visual_layout_models.dart';

/// اختبارات حقيقية لطبقة تفسير `layout_json` القادمة من مصمم التطبيق المرئي.
///
/// المرجع: `includes/AndroidVisualBuilderService.php` (sanitizeElements / formatRow)
/// و`AndroidAppSettingsService::syncBundle`.
///
/// لا تُستخدم هنا أي بيانات وهمية؛ كل بنية اختبار تعكس عقد الخادم الفعلي حرفيًا.
void main() {
  group('VisualLayoutProps parsing (عقد props الفعلي)', () {
    test('يقرأ كل الخصائص عندما يرسلها الخادم كاملة', () {
      const props = VisualLayoutProps(
        titleAr: 'مرحبًا',
        titleEn: 'Welcome',
        bodyAr: 'نص',
        bodyEn: 'Body',
        fontSize: 20,
        fontWeight: 'bold',
        align: 'center',
        textColor: '#FFFFFF',
        bgColor: '#0B2D5D',
        borderColor: '#16B8A6',
        borderWidth: 2,
        cornerRadius: 18,
        paddingDp: 20,
        marginBottomDp: 14,
        widthPercent: 80,
        heightDp: 120,
        aspectRatio: '16:9',
        imageUrl: 'uploads/banner.png',
        imageFit: 'contain',
        altText: 'لافتة',
        icon: 'megaphone',
        buttonShape: 'pill',
        action: VisualActions.trips,
        actionUrl: '',
        dataSource: VisualDataSources.upcomingTrips,
      );
      final restored = VisualLayoutProps.fromJson(props.toJson());
      expect(restored.titleAr, 'مرحبًا');
      expect(restored.fontSize, 20);
      expect(restored.fontWeight, 'bold');
      expect(restored.align, 'center');
      expect(restored.textColor, '#FFFFFF');
      expect(restored.cornerRadius, 18);
      expect(restored.widthPercent, 80);
      expect(restored.imageFit, 'contain');
      expect(restored.buttonShape, 'pill');
      expect(restored.action, 'trips');
      expect(restored.dataSource, 'upcoming_trips');
      expect(restored.hasAction, isTrue);
      expect(restored.hasImage, isTrue);
    });

    test('يطبّق القيم الافتراضية عند حقول ناقصة أو غير رقمية', () {
      final props = VisualLayoutProps.fromJson(<String, dynamic>{
        'title_ar': 'عنوان',
        'font_size': 'abc',
        'width_percent': null,
      });
      expect(props.fontSize, 15);
      expect(props.widthPercent, 100);
      expect(props.align, 'start');
      expect(props.fontWeight, 'normal');
      expect(props.imageFit, 'cover');
      expect(props.buttonShape, 'rounded');
      expect(props.action, VisualActions.none);
      expect(props.dataSource, VisualDataSources.none);
      expect(props.hasAction, isFalse);
      expect(props.hasImage, isFalse);
    });

    test('widthFactor يحصر النسبة بين 25% و100% بشكل آمن', () {
      expect(const VisualLayoutProps(widthPercent: 10).widthFactor, 0.25);
      expect(const VisualLayoutProps(widthPercent: 100).widthFactor, 1.0);
      expect(const VisualLayoutProps(widthPercent: 60).widthFactor, 0.6);
    });

    test('aspectRatioValue يفسّر الصيغ الصحيحة فقط', () {
      expect(
        const VisualLayoutProps(aspectRatio: '16:9').aspectRatioValue,
        closeTo(16 / 9, 0.0001),
      );
      expect(
        const VisualLayoutProps(aspectRatio: '4:3').aspectRatioValue,
        closeTo(4 / 3, 0.0001),
      );
      expect(
        const VisualLayoutProps(aspectRatio: 'bad').aspectRatioValue,
        isNull,
      );
      expect(
        const VisualLayoutProps(aspectRatio: '0:9').aspectRatioValue,
        isNull,
      );
    });

    test('localizedTitle/Body يعود للغة البديلة عند الفراغ', () {
      const arOnly = VisualLayoutProps(titleAr: 'عربي', bodyEn: 'english body');
      expect(arOnly.localizedTitle(true), 'عربي');
      expect(arOnly.localizedTitle(false), 'عربي');
      expect(arOnly.localizedBody(true), 'english body');
      const enOnly = VisualLayoutProps(titleEn: 'English');
      expect(enOnly.localizedTitle(true), 'English');
      expect(enOnly.localizedTitle(false), 'English');
    });
  });

  group('VisualElementTypes و VisualActions و VisualDataSources', () {
    test('تسرد 21 نوع مكوّن مطابقة لكتالوج الخادم', () {
      expect(VisualElementTypes.all.length, 21);
      expect(VisualElementTypes.all.contains('announcement'), isTrue);
      expect(VisualElementTypes.all.contains('divider'), isTrue);
      expect(VisualElementTypes.all.contains('button'), isTrue);
      expect(VisualElementTypes.all.contains('info_box'), isTrue);
      expect(VisualElementTypes.all.contains('bottom_nav'), isTrue);
    });

    test('تسرد 17 إجراءً آمنًا مطابقة لـ SAFE_ACTIONS', () {
      expect(VisualActions.all.length, 17);
      expect(VisualActions.all.contains('external_url'), isTrue);
      expect(VisualActions.all.contains('javascript'), isFalse);
    });

    test('تسرد مصادر البيانات المسموح بها فقط', () {
      expect(VisualDataSources.all, {
        'static',
        'upcoming_trips',
        'companies',
        'offers',
        'destinations',
      });
    });
  });

  group('VisualLayoutElement و VisualLayoutScreen', () {
    test('يحلّل عنصر الخادم كاملًا (id/type/sort_order/is_visible/props)', () {
      final element = VisualLayoutElement.fromJson(<String, dynamic>{
        'id': 'el_1',
        'type': 'ANNOUNCEMENT',
        'sort_order': 3,
        'is_visible': '0',
        'props': {'title_ar': 'تنبيه', 'action': 'trips'},
      });
      expect(element.id, 'el_1');
      expect(element.type, 'announcement');
      expect(element.sortOrder, 3);
      expect(element.isVisible, isFalse);
      expect(element.props.titleAr, 'تنبيه');
      expect(element.props.action, 'trips');
    });

    test('is_visible الافتراضي صحيح عند غياب الحقل', () {
      final element = VisualLayoutElement.fromJson(<String, dynamic>{
        'id': 'x',
        'type': 'text',
      });
      expect(element.isVisible, isTrue);
      expect(element.sortOrder, 0);
    });

    test('visibleElements يستبعد المخفي ويرتّب حسب sort_order', () {
      final screen = VisualLayoutScreen.fromJson(<String, dynamic>{
        'screen_key': 'home',
        'version_number': 4,
        'status': 'published',
        'elements': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'c',
            'type': 'text',
            'sort_order': 3,
            'props': <String, dynamic>{},
          },
          <String, dynamic>{
            'id': 'a',
            'type': 'banner',
            'sort_order': 1,
            'props': <String, dynamic>{},
          },
          <String, dynamic>{
            'id': 'hidden',
            'type': 'text',
            'sort_order': 2,
            'is_visible': false,
            'props': <String, dynamic>{},
          },
          <String, dynamic>{
            'id': 'b',
            'type': 'button',
            'sort_order': 2,
            'props': <String, dynamic>{},
          },
        ],
      });
      final visible = screen.visibleElements();
      expect(visible.map((e) => e.id).toList(), ['a', 'b', 'c']);
      expect(screen.versionNumber, 4);
      expect(screen.status, 'published');
    });

    test('يتعامل مع تصميم منشور فارغ دون انهيار', () {
      final screen = VisualLayoutScreen.fromJson(<String, dynamic>{
        'screen_key': 'search',
        'elements': <dynamic>[],
      });
      expect(screen.elements, isEmpty);
      expect(screen.visibleElements(), isEmpty);
    });

    test('يتجاهل عناصر غير صالحة النوع داخل المصفوفة', () {
      final screen = VisualLayoutScreen.fromJson(<String, dynamic>{
        'screen_key': 'home',
        'elements': <dynamic>[
          'junk',
          42,
          <String, dynamic>{'id': 'ok', 'type': 'button'},
        ],
      });
      expect(screen.elements.length, 1);
      expect(screen.elements.first.id, 'ok');
    });
  });

  group('AppLayoutBundle (حزمة المزامنة settings/android-app/sync)', () {
    test('يحلّل الحزمة الكاملة (up_to_date=false) مع layouts كقائمة', () {
      final bundle = AppLayoutBundle.fromJson(<String, dynamic>{
        'config_revision': 42,
        'up_to_date': false,
        'sync_interval_minutes': 30,
        'layouts': <Map<String, dynamic>>[
          <String, dynamic>{
            'screen_key': 'home',
            'version_number': 2,
            'elements': <dynamic>[],
          },
          <String, dynamic>{
            'screen_key': 'tickets',
            'version_number': 1,
            'elements': <dynamic>[],
          },
        ],
      });
      expect(bundle.configRevision, 42);
      expect(bundle.upToDate, isFalse);
      expect(bundle.syncIntervalMinutes, 30);
      expect(bundle.layouts.keys.toSet(), {'home', 'tickets'});
      expect(bundle.screen('home')!.versionNumber, 2);
      expect(bundle.screen('missing'), isNull);
    });

    test(
      'الحزمة الخفيفة (up_to_date=true) لا تحمل تصميمات فتُحافظ على المخزّن',
      () {
        final bundle = AppLayoutBundle.fromJson(<String, dynamic>{
          'config_revision': 42,
          'up_to_date': true,
          'sync_interval_minutes': 30,
        });
        expect(bundle.upToDate, isTrue);
        expect(bundle.layouts, isEmpty);
      },
    );

    test('يدعم layouts المعاد كخريطة بمفاتيح الشاشات', () {
      final bundle = AppLayoutBundle.fromJson(<String, dynamic>{
        'config_revision': 5,
        'up_to_date': false,
        'layouts': <String, dynamic>{
          'home': <String, dynamic>{
            'screen_key': 'home',
            'elements': <dynamic>[],
          },
        },
      });
      expect(bundle.layouts.containsKey('home'), isTrue);
    });

    test('round-trip للتخزين المؤقت دون اتصال يحفظ البنية كاملة', () {
      final source = AppLayoutBundle.fromJson(<String, dynamic>{
        'config_revision': 9,
        'up_to_date': false,
        'layouts': [
          {
            'screen_key': 'home',
            'version_number': 3,
            'elements': [
              {
                'id': 'el_1',
                'type': 'button',
                'sort_order': 0,
                'is_visible': true,
                'props': {
                  'title_ar': 'احجز',
                  'action': 'search',
                  'bg_color': '#007BFF',
                },
              },
            ],
          },
        ],
      });
      final payload = <String, dynamic>{
        'config_revision': source.configRevision,
        'up_to_date': false,
        'layouts': source.layouts.values.map((s) => s.toJson()).toList(),
      };
      final restored = AppLayoutBundle.fromJson(payload);
      final screen = restored.screen('home')!;
      expect(screen.versionNumber, 3);
      expect(screen.visibleElements().length, 1);
      expect(screen.visibleElements().first.props.titleAr, 'احجز');
      expect(screen.visibleElements().first.props.bgColor, '#007BFF');
    });
  });
}
