import 'package:flutter_test/flutter_test.dart';
import 'package:hayya_nsaffer/core/config/network_config.dart';
import 'package:hayya_nsaffer/domain/models/config_models.dart';
import 'package:hayya_nsaffer/domain/models/visual_layout_models.dart';

void main() {
  group('HomeBannerItem media contract', () {
    test('parses full CMS payload and preserves category & placement', () {
      final item = HomeBannerItem.fromJson(<String, dynamic>{
        'id': '42',
        'title_ar': 'رحلات مريحة',
        'title_en': 'Comfort Trips',
        'body_ar': 'احجز الآن',
        'body_en': 'Book now',
        'cta_text_ar': 'عرض الرحلات',
        'cta_text_en': 'Explore',
        'image_path': 'uploads/android/splash/welcome.webp',
        'link_url': 'https://example.com/offers',
        'element_type': 'banner',
        'category': 'splash',
        'placement': 'splash_fullscreen',
        'starts_at': '2026-12-01 00:00:00',
        'ends_at': '2027-01-31 23:59:59',
        'duration_ms': 4200,
        'scale_mode': 'contain',
        'focal_point': 'top_center',
        'show_logo': 0,
        'show_text': 1,
        'show_loader': false,
        'text_color': '#F8FAFC',
        'overlay_opacity': 45,
        'transition_type': 'zoom',
        'is_visible': 1,
        'sort_order': 3,
      });

      expect(item.id, '42');
      expect(item.isSplash, isTrue);
      expect(item.isHeroBanner, isFalse);
      expect(item.placement, 'splash_fullscreen');
      expect(item.durationMs, 4200);
      expect(item.scaleMode, 'contain');
      expect(item.focalPoint, 'top_center');
      expect(item.showLogo, isFalse);
      expect(item.showText, isTrue);
      expect(item.showLoader, isFalse);
      expect(item.textColor, '#F8FAFC');
      expect(item.overlayOpacity, 45);
      expect(item.transitionType, 'zoom');
      expect(item.localizedCta(true), 'عرض الرحلات');
      expect(item.localizedCta(false), 'Explore');
      expect(item.sortOrder, 3);

      final roundTrip = HomeBannerItem.fromJson(item.toJson());
      expect(roundTrip.category, 'splash');
      expect(roundTrip.imageUrl, 'uploads/android/splash/welcome.webp');
    });

    test(
      'clamps durationMs & overlayOpacity and falls back on invalid values',
      () {
        final low = HomeBannerItem.fromJson(<String, dynamic>{
          'id': '1',
          'element_type': 'banner',
          'duration_ms': 100,
          'overlay_opacity': -20,
          'text_color': 'javascript:alert(1)',
          'scale_mode': 'stretched',
          'focal_point': 'nowhere',
          'transition_type': 'explode',
        });

        expect(low.category, 'hero_banner');
        expect(low.placement, 'home_hero');
        expect(low.durationMs, 1000);
        expect(low.overlayOpacity, 0);
        expect(low.textColor, '#FFFFFF');
        expect(low.scaleMode, 'cover');
        expect(low.focalPoint, 'center');
        expect(low.transitionType, 'fade');

        final high = HomeBannerItem.fromJson(<String, dynamic>{
          'id': '2',
          'element_type': 'text',
          'duration_ms': 99999,
          'overlay_opacity': 140,
        });

        expect(high.category, 'extra');
        expect(high.placement, 'general');
        expect(high.durationMs, 15000);
        expect(high.overlayOpacity, 90);
      },
    );

    test('isScheduleActive checks visibility and start/end windows', () {
      final now = DateTime(2026, 12, 28, 12, 0);
      final active = HomeBannerItem(
        id: 'a',
        titleAr: 'Active',
        startsAt: '2026-12-20 00:00:00',
        endsAt: '2026-12-30 23:59:59',
        isVisible: true,
      );
      final hidden = HomeBannerItem(
        id: 'b',
        titleAr: 'Hidden',
        isVisible: false,
      );
      final future = HomeBannerItem(
        id: 'c',
        titleAr: 'Future',
        startsAt: '2027-01-01 00:00:00',
      );
      final expired = HomeBannerItem(
        id: 'd',
        titleAr: 'Expired',
        endsAt: '2026-12-01 23:59:59',
      );

      expect(active.isScheduleActive(now), isTrue);
      expect(hidden.isScheduleActive(now), isFalse);
      expect(future.isScheduleActive(now), isFalse);
      expect(expired.isScheduleActive(now), isFalse);
    });
  });

  group('SplashPolicyEvaluator', () {
    final now = DateTime(2026, 12, 28, 12, 0);

    test('never plays when there are no active slides', () {
      expect(
        SplashPolicyEvaluator.shouldShowDynamicSlides(
          policy: const SplashDisplaySettings(displayPolicy: 'every_launch'),
          hasActiveSlides: false,
          shownInCurrentSession: false,
          lastShownAt: null,
          now: now,
        ),
        isFalse,
      );
    });

    test('evaluates every_launch, once_per_session, daily, first_launch, campaign_only', () {
      expect(
        SplashPolicyEvaluator.shouldShowDynamicSlides(
          policy: const SplashDisplaySettings(displayPolicy: 'every_launch'),
          hasActiveSlides: true,
          shownInCurrentSession: true,
          lastShownAt: now,
          now: now,
        ),
        isTrue,
      );

      expect(
        SplashPolicyEvaluator.shouldShowDynamicSlides(
          policy: const SplashDisplaySettings(
            displayPolicy: 'once_per_session',
          ),
          hasActiveSlides: true,
          shownInCurrentSession: true,
          lastShownAt: now,
          now: now,
        ),
        isFalse,
      );
      expect(
        SplashPolicyEvaluator.shouldShowDynamicSlides(
          policy: const SplashDisplaySettings(
            displayPolicy: 'once_per_session',
          ),
          hasActiveSlides: true,
          shownInCurrentSession: false,
          lastShownAt: now,
          now: now,
        ),
        isTrue,
      );

      expect(
        SplashPolicyEvaluator.shouldShowDynamicSlides(
          policy: const SplashDisplaySettings(displayPolicy: 'daily'),
          hasActiveSlides: true,
          shownInCurrentSession: false,
          lastShownAt: DateTime(2026, 12, 28, 8, 0),
          now: now,
        ),
        isFalse,
      );
      expect(
        SplashPolicyEvaluator.shouldShowDynamicSlides(
          policy: const SplashDisplaySettings(displayPolicy: 'daily'),
          hasActiveSlides: true,
          shownInCurrentSession: false,
          lastShownAt: DateTime(2026, 12, 27, 23, 59),
          now: now,
        ),
        isTrue,
      );

      expect(
        SplashPolicyEvaluator.shouldShowDynamicSlides(
          policy: const SplashDisplaySettings(displayPolicy: 'first_launch'),
          hasActiveSlides: true,
          shownInCurrentSession: false,
          lastShownAt: DateTime(2026, 12, 1),
          now: now,
        ),
        isFalse,
      );
      expect(
        SplashPolicyEvaluator.shouldShowDynamicSlides(
          policy: const SplashDisplaySettings(displayPolicy: 'first_launch'),
          hasActiveSlides: true,
          shownInCurrentSession: false,
          lastShownAt: null,
          now: now,
        ),
        isTrue,
      );

      expect(
        SplashPolicyEvaluator.shouldShowDynamicSlides(
          policy: const SplashDisplaySettings(displayPolicy: 'campaign_only'),
          hasActiveSlides: true,
          shownInCurrentSession: true,
          lastShownAt: now,
          now: now,
        ),
        isTrue,
      );
    });
  });

  group('AppLayoutBundle media & splash policy parsing', () {
    test(
      'reads config_revision, home_elements, and top-level splash_policy',
      () {
        final bundle = AppLayoutBundle.fromJson(<String, dynamic>{
          'config_revision': 17,
          'up_to_date': false,
          'layouts': <String, dynamic>{},
          'home_elements': [
            {
              'id': '10',
              'category': 'hero_banner',
              'title_ar': 'عرض خاص',
              'image_path': 'uploads/android/home/hero1.jpg',
            },
          ],
          'splash_policy': {
            'display_policy': 'daily',
            'max_total_ms': 6000,
            'allow_skip': false,
          },
        });

        expect(bundle.configRevision, 17);
        expect(bundle.upToDate, isFalse);
        expect(bundle.homeElements?.length, 1);
        expect(bundle.homeElements!.first.category, 'hero_banner');
        expect(bundle.splashPolicy?.displayPolicy, 'daily');
        expect(bundle.splashPolicy?.maxTotalMs, 6000);
        expect(bundle.splashPolicy?.allowSkip, isFalse);
      },
    );
  });

  group('NetworkConfig media & link URL safety', () {
    test(
      'rejects unsafe javascript/data schemes and resolves safe uploads paths',
      () {
        expect(NetworkConfig.resolveLinkUrl('javascript:alert(1)'), isNull);
        expect(NetworkConfig.resolveLinkUrl('data:text/html,<script>'), isNull);
        expect(
          NetworkConfig.resolveLinkUrl('http://insecure.example.com'),
          isNull,
        );
        expect(
          NetworkConfig.resolveLinkUrl('https://hayya.example/offer'),
          'https://hayya.example/offer',
        );

        expect(NetworkConfig.resolveMediaUrl('javascript:alert(1)'), isNull);
        expect(
          NetworkConfig.resolveMediaUrl('uploads/android/splash/a.png'),
          isNotNull,
        );
      },
    );
  });
}
