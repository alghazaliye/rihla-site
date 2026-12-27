import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import '../state/app_controller.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.app});
  final AppController app;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  Future<void> _init() async {
    await widget.app.bootstrap();
    if (!mounted) return;
    if (widget.app.appStatus.maintenanceMode || widget.app.appSettings.maintenanceMode) {
      return;
    }
    if (widget.app.appVersion.isForced) {
      return;
    }
    if (!widget.app.onboardingSeen) {
      context.go('/onboarding');
      return;
    }
    if (!widget.app.appSettings.allowGuestBrowsing && !widget.app.isAuthenticated) {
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
            : (isAr ? 'يرجى تحديث التطبيق للمتابعة.' : 'Please update the app to continue.'),
        actionLabel: isAr ? 'تحديث الآن' : 'Update Now',
        onAction: () {
          final url = app.appVersion.updateUrl ?? app.appSettings.playStoreUrl;
          if (url != null && url.startsWith('https://')) {
            launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
          }
        },
      );
    }

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.heroGradient),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Icon(Icons.directions_bus_rounded, size: 46, color: Colors.white),
                ),
                const SizedBox(height: 18),
                Text(
                  isAr ? 'هيّا نسافر' : 'HAYYA NSAFFER',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isAr ? 'لا تلف.. قارن واحجز!' : 'Compare & book intercity buses',
                  style: const TextStyle(color: Colors.white70, fontSize: 15),
                ),
                const SizedBox(height: 28),
                if (app.bootstrapError != null) ...[
                  Text(
                    app.bootstrapError!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 13.5),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    onPressed: _init,
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(isAr ? 'إعادة المحاولة' : 'Retry'),
                  ),
                  TextButton(
                    onPressed: () => context.go('/home'),
                    child: Text(
                      isAr ? 'المتابعة كزائر' : 'Continue as guest',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ),
                ] else
                  const CircularProgressIndicator(color: Colors.white),
              ],
            ),
          ),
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
        isAr
            ? 'خريطة حافلة تفاعلية تُظهر المقاعد المتاحة والمحجوزة فورًا.'
            : 'Interactive seat maps show real-time availability before booking.',
      ),
      (
        Icons.qr_code_2_rounded,
        isAr ? 'تذكرتك الإلكترونية معك دائمًا' : 'Instant E-Tickets with QR',
        isAr
            ? 'احصل على تذكرة برمز QR حقيقي صادر من الخادم فور تأكيد حجزك.'
            : 'Receive server-issued QR e-tickets the moment your booking is confirmed.',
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
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          s.$3,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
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
              Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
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
