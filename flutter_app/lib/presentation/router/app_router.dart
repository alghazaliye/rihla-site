import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/models/booking_models.dart';
import '../../domain/models/core_models.dart';
import '../screens/auth_screens.dart';
import '../screens/bookings_tickets_screens.dart';
import '../screens/home_search_screen.dart';
import '../screens/notifications_account_settings_screens.dart';
import '../screens/passengers_payment_screens.dart';
import '../screens/payment_proof_screen.dart';
import '../screens/seat_selection_screen.dart';
import '../screens/security_saved_support_screens.dart';
import '../screens/splash_onboarding_screens.dart';
import '../screens/trip_results_details_screens.dart';
import '../state/app_controller.dart';
import '../state/booking_flow_controller.dart';

Page<dynamic> _smoothPage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    transitionDuration: const Duration(milliseconds: 240),
    reverseTransitionDuration: const Duration(milliseconds: 200),
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, pageChild) {
      final isRtl = Directionality.of(context) == TextDirection.rtl;
      final beginOffset = Offset(isRtl ? -0.06 : 0.06, 0.0);
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: beginOffset,
            end: Offset.zero,
          ).animate(curved),
          child: pageChild,
        ),
      );
    },
  );
}

GoRouter buildAppRouter(AppController app, BookingFlowController flow) {
  return GoRouter(
    initialLocation: '/splash',
    routes: [
      GoRoute(
        path: '/splash',
        builder: (_, __) => SplashScreen(app: app),
      ),
      GoRoute(
        path: '/onboarding',
        pageBuilder: (_, state) =>
            _smoothPage(state, OnboardingScreen(app: app)),
      ),
      GoRoute(
        path: '/login',
        pageBuilder: (_, state) => _smoothPage(state, LoginScreen(app: app)),
      ),
      GoRoute(
        path: '/register',
        pageBuilder: (_, state) => _smoothPage(state, RegisterScreen(app: app)),
      ),
      GoRoute(
        path: '/forgot-password',
        pageBuilder: (_, state) =>
            _smoothPage(state, ForgotPasswordScreen(app: app)),
      ),
      GoRoute(
        path: '/otp',
        pageBuilder: (_, state) {
          final map = state.extra is Map<String, dynamic>
              ? state.extra as Map<String, dynamic>
              : const <String, dynamic>{};
          final challenge = map['challenge'] is OtpChallenge
              ? map['challenge'] as OtpChallenge
              : null;
          return _smoothPage(
            state,
            OtpVerificationScreen(
              app: app,
              purpose: (map['purpose'] ?? challenge?.purpose ?? 'login')
                  .toString(),
              challengeId: (map['challengeId'] ?? challenge?.challengeId ?? '')
                  .toString(),
              initialChallenge: challenge,
              initialCodeLength: map['codeLength'] is int
                  ? map['codeLength'] as int
                  : null,
            ),
          );
        },
      ),
      GoRoute(
        path: '/reset-password',
        pageBuilder: (_, state) => _smoothPage(
          state,
          ResetPasswordScreen(
            app: app,
            challengeId: (state.extra ?? '').toString(),
          ),
        ),
      ),
      ShellRoute(
        builder: (context, state, child) {
          final loc = state.matchedLocation;
          final idx = loc.startsWith('/bookings')
              ? 1
              : (loc.startsWith('/account') ? 2 : 0);
          return Scaffold(
            extendBody: true,
            body: child,
            // Floating frosted-glass bottom bar with STRICTLY 3 tabs: الرئيسية / حجوزاتي / حسابي
            bottomNavigationBar: _FloatingGlassBottomBar(
              selectedIndex: idx,
              isArabic: app.isArabic,
              onSelect: (i) {
                switch (i) {
                  case 0:
                    context.go('/home');
                  case 1:
                    context.go('/bookings');
                  case 2:
                    context.go('/account');
                }
              },
            ),
          );
        },
        routes: [
          GoRoute(
            path: '/home',
            pageBuilder: (_, state) => NoTransitionPage(
              key: state.pageKey,
              child: HomeSearchScreen(app: app, flow: flow),
            ),
          ),
          GoRoute(
            path: '/bookings',
            pageBuilder: (_, state) => NoTransitionPage(
              key: state.pageKey,
              child: BookingsScreen(app: app),
            ),
          ),
          GoRoute(
            path: '/account',
            pageBuilder: (_, state) => NoTransitionPage(
              key: state.pageKey,
              child: AccountScreen(app: app),
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/results',
        pageBuilder: (_, state) =>
            _smoothPage(state, TripResultsScreen(app: app, flow: flow)),
      ),
      GoRoute(
        path: '/trips/:id',
        pageBuilder: (_, state) => _smoothPage(
          state,
          TripDetailsScreen(
            app: app,
            flow: flow,
            tripId: state.pathParameters['id'] ?? '',
          ),
        ),
      ),
      GoRoute(
        path: '/seats',
        pageBuilder: (_, state) =>
            _smoothPage(state, SeatSelectionScreen(app: app, flow: flow)),
      ),
      GoRoute(
        path: '/passengers',
        pageBuilder: (_, state) =>
            _smoothPage(state, PassengersScreen(app: app, flow: flow)),
      ),
      GoRoute(
        path: '/review-payment',
        pageBuilder: (_, state) => _smoothPage(
          state,
          BookingReviewPaymentScreen(app: app, flow: flow),
        ),
      ),
      GoRoute(
        path: '/bookings/:id',
        pageBuilder: (_, state) => _smoothPage(
          state,
          BookingDetailScreen(
            app: app,
            bookingId: state.pathParameters['id'] ?? '',
            initial: state.extra is BookingRecord
                ? state.extra as BookingRecord
                : null,
          ),
        ),
      ),
      GoRoute(
        path: '/payment-proof/:bookingId',
        pageBuilder: (_, state) => _smoothPage(
          state,
          PaymentProofScreen(
            app: app,
            bookingId: state.pathParameters['bookingId'] ?? '',
          ),
        ),
      ),
      GoRoute(
        path: '/tickets',
        pageBuilder: (_, state) => _smoothPage(state, TicketsScreen(app: app)),
      ),
      GoRoute(
        path: '/tickets/:id',
        pageBuilder: (_, state) => _smoothPage(
          state,
          TicketDetailScreen(app: app, ticket: state.extra as TicketRecord),
        ),
      ),
      GoRoute(
        path: '/notifications',
        pageBuilder: (_, state) =>
            _smoothPage(state, NotificationsScreen(app: app)),
      ),
      GoRoute(
        path: '/edit-profile',
        pageBuilder: (_, state) =>
            _smoothPage(state, EditProfileScreen(app: app)),
      ),
      GoRoute(
        path: '/settings',
        pageBuilder: (_, state) => _smoothPage(state, SettingsScreen(app: app)),
      ),
      GoRoute(
        path: '/security',
        pageBuilder: (_, state) =>
            _smoothPage(state, CustomerSecurityScreen(app: app)),
      ),
      GoRoute(
        path: '/saved-passengers',
        pageBuilder: (_, state) =>
            _smoothPage(state, SavedPassengersScreen(app: app)),
      ),
      GoRoute(
        path: '/support',
        pageBuilder: (_, state) =>
            _smoothPage(state, SupportHelpScreen(app: app)),
      ),
    ],
  );
}

class _FloatingGlassBottomBar extends StatelessWidget {
  const _FloatingGlassBottomBar({
    required this.selectedIndex,
    required this.isArabic,
    required this.onSelect,
  });

  final int selectedIndex;
  final bool isArabic;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final items = [
      (
        icon: Icons.home_outlined,
        selectedIcon: Icons.home_rounded,
        label: isArabic ? 'الرئيسية' : 'Home',
        key: const ValueKey('nav_tab_home'),
      ),
      (
        icon: Icons.confirmation_number_outlined,
        selectedIcon: Icons.confirmation_number_rounded,
        label: isArabic ? 'حجوزاتي' : 'Bookings',
        key: const ValueKey('nav_tab_bookings'),
      ),
      (
        icon: Icons.person_outline_rounded,
        selectedIcon: Icons.person_rounded,
        label: isArabic ? 'حسابي' : 'Account',
        key: const ValueKey('nav_tab_account'),
      ),
    ];

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(36),
            boxShadow: AppColors.floatingPillShadow(isDark),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(36),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Container(
                height: 68,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.darkNavDock.withOpacity(0.88)
                      : Colors.white.withOpacity(0.88),
                  borderRadius: BorderRadius.circular(36),
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withOpacity(0.08)
                        : Colors.white.withOpacity(0.92),
                    width: 1.2,
                  ),
                ),
                child: Row(
                  children: [
                    for (int i = 0; i < items.length; i++)
                      Expanded(
                        child: _GlassNavItem(
                          key: items[i].key,
                          icon: items[i].icon,
                          selectedIcon: items[i].selectedIcon,
                          label: items[i].label,
                          selected: selectedIndex == i,
                          isDark: isDark,
                          onTap: () => onSelect(i),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassNavItem extends StatelessWidget {
  const _GlassNavItem({
    super.key,
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final activeBg = isDark ? const Color(0xFF1E3B68) : AppColors.brandSkyTint;
    final activeFg = isDark ? const Color(0xFF5CADFF) : AppColors.brandBlue;
    final inactiveFg = isDark ? AppColors.darkTextMuted : AppColors.brandNavy;

    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(28),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(minHeight: 48),
            decoration: BoxDecoration(
              color: selected ? activeBg : Colors.transparent,
              borderRadius: BorderRadius.circular(28),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  selected ? selectedIcon : icon,
                  size: 24,
                  color: selected ? activeFg : inactiveFg,
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected ? activeFg : inactiveFg,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
