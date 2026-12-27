import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../domain/models/booking_models.dart';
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

GoRouter buildAppRouter(AppController app, BookingFlowController flow) {
  return GoRouter(
    initialLocation: '/splash',
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => SplashScreen(app: app)),
      GoRoute(path: '/onboarding', builder: (_, __) => OnboardingScreen(app: app)),
      GoRoute(path: '/login', builder: (_, __) => LoginScreen(app: app)),
      GoRoute(path: '/register', builder: (_, __) => RegisterScreen(app: app)),
      GoRoute(path: '/forgot-password', builder: (_, __) => ForgotPasswordScreen(app: app)),
      GoRoute(
        path: '/otp',
        builder: (_, state) {
          final map = state.extra is Map<String, dynamic>
              ? state.extra as Map<String, dynamic>
              : const <String, dynamic>{};
          return OtpVerificationScreen(
            app: app,
            purpose: (map['purpose'] ?? 'login').toString(),
            challengeId: (map['challengeId'] ?? '').toString(),
          );
        },
      ),
      GoRoute(
        path: '/reset-password',
        builder: (_, state) => ResetPasswordScreen(
          app: app,
          challengeId: (state.extra ?? '').toString(),
        ),
      ),
      ShellRoute(
        builder: (context, state, child) {
          final loc = state.matchedLocation;
          final idx = loc.startsWith('/bookings')
              ? 1
              : (loc.startsWith('/account') ? 2 : 0);
          final isAr = app.isArabic;
          return Scaffold(
            body: child,
            bottomNavigationBar: NavigationBar(
              selectedIndex: idx,
              onDestinationSelected: (i) {
                switch (i) {
                  case 0:
                    context.go('/home');
                  case 1:
                    context.go('/bookings');
                  case 2:
                    context.go('/account');
                }
              },
              destinations: [
                NavigationDestination(
                  icon: const Icon(Icons.directions_bus_outlined),
                  selectedIcon: const Icon(Icons.directions_bus_rounded),
                  label: isAr ? 'الرئيسية' : 'Home',
                ),
                NavigationDestination(
                  icon: const Icon(Icons.confirmation_number_outlined),
                  selectedIcon: const Icon(Icons.confirmation_number_rounded),
                  label: isAr ? 'حجوزاتي' : 'Bookings',
                ),
                NavigationDestination(
                  icon: const Icon(Icons.person_outline_rounded),
                  selectedIcon: const Icon(Icons.person_rounded),
                  label: isAr ? 'حسابي' : 'Account',
                ),
              ],
            ),
          );
        },
        routes: [
          GoRoute(path: '/home', builder: (_, __) => HomeSearchScreen(app: app, flow: flow)),
          GoRoute(path: '/bookings', builder: (_, __) => BookingsScreen(app: app)),
          GoRoute(path: '/account', builder: (_, __) => AccountScreen(app: app)),
        ],
      ),
      GoRoute(path: '/results', builder: (_, __) => TripResultsScreen(app: app, flow: flow)),
      GoRoute(
        path: '/trips/:id',
        builder: (_, state) => TripDetailsScreen(
          app: app,
          flow: flow,
          tripId: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(path: '/seats', builder: (_, __) => SeatSelectionScreen(app: app, flow: flow)),
      GoRoute(path: '/passengers', builder: (_, __) => PassengersScreen(app: app, flow: flow)),
      GoRoute(
        path: '/review-payment',
        builder: (_, __) => BookingReviewPaymentScreen(app: app, flow: flow),
      ),
      GoRoute(
        path: '/bookings/:id',
        builder: (_, state) => BookingDetailScreen(
          app: app,
          bookingId: state.pathParameters['id'] ?? '',
          initial: state.extra is BookingRecord ? state.extra as BookingRecord : null,
        ),
      ),
      GoRoute(
        path: '/payment-proof/:bookingId',
        builder: (_, state) => PaymentProofScreen(
          app: app,
          bookingId: state.pathParameters['bookingId'] ?? '',
        ),
      ),
      GoRoute(path: '/tickets', builder: (_, __) => TicketsScreen(app: app)),
      GoRoute(
        path: '/tickets/:id',
        builder: (_, state) => TicketDetailScreen(
          app: app,
          ticket: state.extra as TicketRecord,
        ),
      ),
      GoRoute(path: '/notifications', builder: (_, __) => NotificationsScreen(app: app)),
      GoRoute(path: '/edit-profile', builder: (_, __) => EditProfileScreen(app: app)),
      GoRoute(path: '/settings', builder: (_, __) => SettingsScreen(app: app)),
      GoRoute(path: '/security', builder: (_, __) => CustomerSecurityScreen(app: app)),
      GoRoute(path: '/saved-passengers', builder: (_, __) => SavedPassengersScreen(app: app)),
      GoRoute(path: '/support', builder: (_, __) => SupportHelpScreen(app: app)),
    ],
  );
}
