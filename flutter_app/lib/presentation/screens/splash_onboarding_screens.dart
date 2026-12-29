import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/media/app_media_cache.dart';
import '../../core/theme/app_colors.dart';
import '../../domain/models/config_models.dart';
import '../state/app_controller.dart';

/// شاشة البداية الديناميكية بملء الشاشة (Edge-to-Edge).
///
/// تدعم:
/// - عرض صورة أو سلسلة صور قادمة من لوحة التحكم حسب `sort_order` و`duration_ms` وجدول النشر.
/// - `BoxFit.cover` / `contain` / `fill` ونقطة التركيز (`focal_point`) دون هوامش أو تشويه.
/// - احترام Safe Area للنصوص والشعار ومؤشر التحميل وزر التخطي.
/// - انتقالات سلسة (`fade`, `slide`, `zoom`, `none`).
/// - العمل فورًا بالكاش المحلي دون انتظار الإنترنت، والرجوع الآمن لشاشة الهوية الافتراضية.
/// - حد زمني أقصى (`maxTotalMs`) يمنع تعليق المستخدم على شاشة البداية.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.app});
  final AppController app;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  int _slideIndex = 0;
  bool _bootstrapDone = false;
  bool _sequenceDone = false;
  bool _navigated = false;
  Timer? _slideTimer;
  Timer? _maxCapTimer;
  List<HomeBannerItem> _slides = const [];

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  @override
  void dispose() {
    _slideTimer?.cancel();
    _maxCapTimer?.cancel();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );
    super.dispose();
  }

  Future<void> _init() async {
    _slideTimer?.cancel();
    _maxCapTimer?.cancel();
    _navigated = false;
    _bootstrapDone = false;
    _sequenceDone = false;
    _slideIndex = 0;

    final app = widget.app;
    // Kick off bootstrap immediately; also read already-cached splash slides for instant Frame 1.
    final initialCapMs = app.splashPolicy.maxTotalMs.clamp(2000, 15000);
    _maxCapTimer = Timer(Duration(milliseconds: initialCapMs), () {
      _sequenceDone = true;
      if (_bootstrapDone) _tryNavigate();
    });

    await app.bootstrap();
    if (!mounted) return;
    _bootstrapDone = true;

    if (app.appStatus.maintenanceMode ||
        app.appSettings.maintenanceMode ||
        app.appVersion.isForced) {
      _slideTimer?.cancel();
      _maxCapTimer?.cancel();
      setState(() {});
      return;
    }

    if (app.shouldPlayDynamicSplash) {
      final slides = app.activeSplashItems;
      if (slides.isNotEmpty) {
        setState(() => _slides = slides);
        unawaited(app.markSplashShown());
        _scheduleSlide(0, slides);
        return;
      }
    }

    // No dynamic splash slides active -> short polished brand reveal then navigate
    _slideTimer = Timer(const Duration(milliseconds: 650), () {
      _sequenceDone = true;
      _tryNavigate();
    });
  }

  void _scheduleSlide(int index, List<HomeBannerItem> slides) {
    if (!mounted || _navigated) return;
    if (index >= slides.length) {
      _sequenceDone = true;
      _tryNavigate();
      return;
    }
    setState(() => _slideIndex = index);
    final durationMs = slides[index].durationMs.clamp(1200, 15000);
    _slideTimer?.cancel();
    _slideTimer = Timer(Duration(milliseconds: durationMs), () {
      if (index + 1 < slides.length) {
        _scheduleSlide(index + 1, slides);
      } else {
        _sequenceDone = true;
        _tryNavigate();
      }
    });
  }

  void _skip() {
    _slideTimer?.cancel();
    _maxCapTimer?.cancel();
    _sequenceDone = true;
    _tryNavigate(force: true);
  }

  void _tryNavigate({bool force = false}) {
    if (!mounted || _navigated) return;
    if (!force && (!_bootstrapDone || !_sequenceDone)) return;

    final app = widget.app;
    if (app.appStatus.maintenanceMode || app.appSettings.maintenanceMode)
      return;
    if (app.appVersion.isForced) return;

    _navigated = true;
    _slideTimer?.cancel();
    _maxCapTimer?.cancel();

    if (!app.onboardingSeen) {
      context.go('/onboarding');
      return;
    }
    if (!app.appSettings.allowGuestBrowsing && !app.isAuthenticated) {
      context.go('/login');
      return;
    }
    context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    final isAr = app.isArabic;

    if (app.appStatus.maintenanceMode || app.appSettings.maintenanceMode) {
      return _BlockScaffold(
        icon: Icons.build_rounded,
        title: isAr ? 'التطبيق في وضع الصيانة' : 'Under Maintenance',
        message: app.appStatus.maintenanceMessage.isNotEmpty
            ? app.appStatus.maintenanceMessage
            : (isAr
                  ? 'نعمل على تحسين الخدمة، يرجى العودة قريبًا.'
                  : 'We are improving our service. Please check back soon.'),
        actionLabel: isAr ? 'إعادة المحاولة' : 'Retry',
        onAction: _init,
      );
    }

    if (app.appVersion.isForced) {
      return _BlockScaffold(
        icon: Icons.system_update_rounded,
        title: isAr ? 'تحديث إلزامي مطلوب' : 'Update Required',
        message: app.appVersion.updateMessage.isNotEmpty
            ? app.appVersion.updateMessage
            : (isAr
                  ? 'يرجى تحديث التطبيق للمتابعة.'
                  : 'Please update the app to continue.'),
        actionLabel: isAr ? 'تحديث الآن' : 'Update Now',
        onAction: () {
          final url = app.appVersion.updateUrl ?? app.appSettings.playStoreUrl;
          if (url != null && url.startsWith('https://')) {
            launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
          }
        },
      );
    }

    final policy = app.splashPolicy;
    final activeSlides = _slides.isNotEmpty ? _slides : app.activeSplashItems;
    final showDynamic =
        activeSlides.isNotEmpty && _slideIndex < activeSlides.length;
    final currentSlide = showDynamic ? activeSlides[_slideIndex] : null;
    final bgColor = AppMediaCache.parseHexColor(
      policy.bgColor,
      AppColors.brandNavy,
    );
    final overlayColor = currentSlide != null
        ? AppColors.brandNavy.withOpacity(
            (currentSlide.overlayOpacity.clamp(0, 90)) / 100.0,
          )
        : Colors.transparent;
    final textColor = currentSlide != null
        ? AppMediaCache.parseHexColor(currentSlide.textColor, Colors.white)
        : Colors.white;
    final showLogo = currentSlide?.showLogo ?? policy.showLogo;
    final showText = currentSlide?.showText ?? policy.showText;
    final showLoader = currentSlide?.showLoader ?? policy.showLoader;
    final transition = currentSlide?.transitionType ?? policy.transitionType;
    final logoUrl =
        policy.fallbackLogoPath ??
        app.appSettings.splashLogoPath ??
        app.appSettings.logoPath;

    return Scaffold(
      backgroundColor: bgColor,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Full-screen Edge-to-Edge background layer (dynamic cached image or sleek branded gradient)
          AnimatedSwitcher(
            duration: transition == 'none'
                ? Duration.zero
                : const Duration(milliseconds: 480),
            transitionBuilder: (child, animation) {
              if (transition == 'slide') {
                return SlideTransition(
                  position:
                      Tween<Offset>(
                        begin: const Offset(0.12, 0),
                        end: Offset.zero,
                      ).animate(
                        CurvedAnimation(
                          parent: animation,
                          curve: Curves.easeOutCubic,
                        ),
                      ),
                  child: FadeTransition(opacity: animation, child: child),
                );
              }
              if (transition == 'zoom') {
                return ScaleTransition(
                  scale: Tween<double>(begin: 1.05, end: 1.0).animate(
                    CurvedAnimation(parent: animation, curve: Curves.easeOut),
                  ),
                  child: FadeTransition(opacity: animation, child: child),
                );
              }
              return FadeTransition(opacity: animation, child: child);
            },
            child: currentSlide != null
                ? SizedBox.expand(
                    key: ValueKey(
                      'splash_slide_${currentSlide.id}_$_slideIndex',
                    ),
                    child: CachedMediaImage(
                      rawUrl: currentSlide.imageUrl,
                      fit: AppMediaCache.parseBoxFit(currentSlide.scaleMode),
                      alignment: AppMediaCache.parseFocalAlignment(
                        currentSlide.focalPoint,
                      ),
                      fallback: _DefaultBrandedBackdrop(bgColor: bgColor),
                    ),
                  )
                : _DefaultBrandedBackdrop(
                    key: const ValueKey('splash_default_brand'),
                    bgColor: bgColor,
                  ),
          ),

          // 2. Optional contrast scrim controlled by server overlayOpacity
          if (currentSlide != null && currentSlide.overlayOpacity > 0)
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      overlayColor.withOpacity(
                        (currentSlide.overlayOpacity * 0.45) / 100.0,
                      ),
                      overlayColor,
                    ],
                  ),
                ),
              ),
            ),

          // 3. Safe-area overlays (top progress dots + skip button, centered brand/copy, bottom loader)
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                children: [
                  Row(
                    children: [
                      if (activeSlides.length > 1)
                        Expanded(
                          child: Row(
                            children: List.generate(
                              activeSlides.length.clamp(1, 6),
                              (i) => Expanded(
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 260),
                                  height: 3.5,
                                  margin: const EdgeInsetsDirectional.only(
                                    end: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: i <= _slideIndex
                                        ? Colors.white
                                        : Colors.white.withOpacity(0.32),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        )
                      else
                        const Spacer(),
                      if (policy.allowSkip && activeSlides.isNotEmpty)
                        TextButton(
                          onPressed: _skip,
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white,
                            backgroundColor: Colors.black.withOpacity(0.26),
                            minimumSize: const Size(64, 48),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          child: Text(
                            isAr ? 'تخطي' : 'Skip',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const Spacer(),
                  if (showLogo)
                    Container(
                      width: 96,
                      height: 96,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.24),
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: logoUrl != null && logoUrl.trim().isNotEmpty
                            ? CachedMediaImage(
                                rawUrl: logoUrl,
                                fit: BoxFit.contain,
                                fallback: Image.asset(
                                  'assets/images/hayya_icon.png',
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => const Icon(
                                    Icons.directions_bus_rounded,
                                    size: 48,
                                    color: Colors.white,
                                  ),
                                ),
                              )
                            : Image.asset(
                                'assets/images/hayya_icon.png',
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => const Icon(
                                  Icons.directions_bus_rounded,
                                  size: 48,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                  if (showLogo && showText) const SizedBox(height: 18),
                  if (showText) ...[
                    Text(
                      currentSlide != null &&
                              currentSlide.localizedTitle(isAr).isNotEmpty
                          ? currentSlide.localizedTitle(isAr)
                          : (isAr ? 'هيّا نسافر' : 'HAYYA NSAFFER'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      currentSlide != null &&
                              currentSlide.localizedBody(isAr).isNotEmpty
                          ? currentSlide.localizedBody(isAr)
                          : (isAr
                                ? 'لا تلف.. قارن واحجز رحلتك بسهولة'
                                : 'Compare carriers & book your seat'),
                      textAlign: TextAlign.center,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: textColor.withOpacity(0.88),
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        height: 1.4,
                      ),
                    ),
                  ],
                  const Spacer(),
                  if (app.bootstrapError != null && !_navigated) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.32),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        children: [
                          Text(
                            app.bootstrapError!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              ElevatedButton.icon(
                                onPressed: _init,
                                icon: const Icon(
                                  Icons.refresh_rounded,
                                  size: 18,
                                ),
                                label: Text(isAr ? 'إعادة المحاولة' : 'Retry'),
                              ),
                              const SizedBox(width: 8),
                              TextButton(
                                onPressed: _skip,
                                child: Text(
                                  isAr ? 'المتابعة' : 'Continue',
                                  style: const TextStyle(color: Colors.white),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ] else if (showLoader)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        children: [
                          SizedBox(
                            width: 26,
                            height: 26,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.6,
                              color: textColor.withOpacity(0.95),
                            ),
                          ),
                          if (showText) ...[
                            const SizedBox(height: 10),
                            Text(
                              isAr ? 'جارٍ التجهيز...' : 'Preparing...',
                              style: TextStyle(
                                color: textColor.withOpacity(0.75),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DefaultBrandedBackdrop extends StatelessWidget {
  const _DefaultBrandedBackdrop({super.key, required this.bgColor});
  final Color bgColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            bgColor,
            Color.lerp(bgColor, AppColors.brandBlue, 0.55) ??
                AppColors.brandBlue,
            const Color(0xFF071B3B),
          ],
        ),
      ),
    );
  }
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.app});
  final AppController app;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.app.isArabic;
    final slides = [
      (
        Icons.compare_arrows_rounded,
        isAr ? 'قارن شركات النقل بسهولة' : 'Compare Carriers Easily',
        isAr
            ? 'استعرض الرحلات والأسعار والتقييمات في شاشة واحدة قبل الحجز.'
            : 'Compare schedules, fares, and ratings in one unified view.',
      ),
      (
        Icons.event_seat_rounded,
        isAr ? 'اختر مقعدك مباشرة' : 'Pick Your Exact Seat',
        isAr ? 'خريطة حافلة تفاعلية تُظهر المقاعد المتاحة والمحجوزة فورًا.' : 'Interactive seat maps show real-time availability before booking.',
      ),
      (
        Icons.qr_code_2_rounded,
        isAr ? 'تذكرتك الإلكترونية معك دائمًا' : 'Instant E-Tickets with QR',
        isAr ? 'احصل على تذكرتك برمز QR حقيقي صادر من الخادم فور تأكيد حجزك.' : 'Receive server-issued QR e-tickets the moment your booking is confirmed.',
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: () async {
                  await widget.app.markOnboardingSeen();
                  if (mounted) context.go('/home');
                },
                child: Text(isAr ? 'تخطي' : 'Skip'),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                onPageChanged: (i) => setState(() => _page = i),
                itemCount: slides.length,
                itemBuilder: (_, i) {
                  final s = slides[i];
                  return Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 112,
                          height: 112,
                          decoration: BoxDecoration(
                            gradient: AppColors.heroGradient,
                            borderRadius: BorderRadius.circular(32),
                          ),
                          child: Icon(s.$1, size: 54, color: Colors.white),
                        ),
                        const SizedBox(height: 28),
                        Text(
                          s.$2,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          s.$3,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      slides.length,
                      (i) => AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: i == _page ? 26 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: i == _page
                              ? AppColors.brandBlue
                              : Colors.grey.withOpacity(0.4),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () async {
                      if (_page < slides.length - 1) {
                        await _controller.nextPage(
                          duration: const Duration(milliseconds: 280),
                          curve: Curves.easeOut,
                        );
                      } else {
                        await widget.app.markOnboardingSeen();
                        if (mounted) context.go('/home');
                      }
                    },
                    child: Text(
                      _page < slides.length - 1
                          ? (isAr ? 'التالي' : 'Next')
                          : (isAr ? 'ابدأ الآن' : 'Get Started'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BlockScaffold extends StatelessWidget {
  const _BlockScaffold({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 64, color: AppColors.brandBlue),
              const SizedBox(height: 16),
              Text(
                title,
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 22),
              ElevatedButton(onPressed: onAction, child: Text(actionLabel)),
            ],
          ),
        ),
      ),
    );
  }
}
