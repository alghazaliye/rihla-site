import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../state/app_controller.dart';

class AppSideDrawer extends StatelessWidget {
  const AppSideDrawer({super.key, required this.app});
  final AppController app;

  @override
  Widget build(BuildContext context) {
    final isAr = app.isArabic;
    final user = app.currentUser;
    bool showSection(List<String> keys, {bool fallback = true}) {
      if (app.appSections.isEmpty) return fallback;
      for (final s in app.appSections) {
        if (keys.contains(s.sectionKey)) {
          return s.isVisible && s.showInNav;
        }
      }
      return fallback;
    }

    final showSupport = app.appSettings.showSupportContact &&
        showSection(const ['support', 'contact', 'faq', 'contact_us'], fallback: true);
    final showTickets = showSection(const ['tickets', 'e_tickets'], fallback: true);
    final showSaved = showSection(const ['saved_passengers', 'passengers'], fallback: true);

    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(gradient: AppColors.heroGradient),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: Colors.white.withOpacity(0.2),
                    child: const Icon(Icons.person_rounded, size: 30, color: Colors.white),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    user != null ? user.fullName : (isAr ? 'أهلًا بك في هيّا نسافر' : 'Welcome'),
                    style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                  if (user != null)
                    Text(user.email, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.home_rounded),
              title: Text(isAr ? 'الرئيسية' : 'Home'),
              onTap: () {
                Navigator.pop(context);
                context.go('/home');
              },
            ),
            ListTile(
              leading: const Icon(Icons.confirmation_number_rounded),
              title: Text(isAr ? 'حجوزاتي' : 'My Bookings'),
              onTap: () {
                Navigator.pop(context);
                context.go('/bookings');
              },
            ),
            if (showTickets)
              ListTile(
                leading: const Icon(Icons.qr_code_2_rounded),
                title: Text(isAr ? 'تذاكري الإلكترونية' : 'E-Tickets'),
                onTap: () {
                  Navigator.pop(context);
                  context.push('/tickets');
                },
              ),
            if (showSaved)
              ListTile(
                leading: const Icon(Icons.groups_rounded),
                title: Text(isAr ? 'المسافرون المحفوظون' : 'Saved Passengers'),
                onTap: () {
                  Navigator.pop(context);
                  context.push('/saved-passengers');
                },
              ),
            ListTile(
              leading: const Icon(Icons.notifications_rounded),
              title: Text(isAr ? 'الإشعارات' : 'Notifications'),
              trailing: app.unreadNotifications > 0
                  ? Badge(label: Text('${app.unreadNotifications}'))
                  : null,
              onTap: () {
                Navigator.pop(context);
                context.push('/notifications');
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.settings_rounded),
              title: Text(isAr ? 'الإعدادات' : 'Settings'),
              onTap: () {
                Navigator.pop(context);
                context.push('/settings');
              },
            ),
            ListTile(
              leading: const Icon(Icons.shield_rounded),
              title: Text(isAr ? 'الأمان والأجهزة الموثوقة' : 'Security & Devices'),
              onTap: () {
                Navigator.pop(context);
                context.push('/security');
              },
            ),
            if (showSupport)
              ListTile(
                leading: const Icon(Icons.support_agent_rounded),
                title: Text(isAr ? 'الدعم والأسئلة الشائعة' : 'Support & FAQ'),
                onTap: () {
                  Navigator.pop(context);
                  context.push('/support');
                },
              ),
            const Divider(),
            if (app.isAuthenticated)
              ListTile(
                leading: const Icon(Icons.logout_rounded, color: AppColors.error),
                title: Text(
                  isAr ? 'تسجيل الخروج' : 'Sign Out',
                  style: const TextStyle(color: AppColors.error),
                ),
                onTap: () async {
                  Navigator.pop(context);
                  await app.logout();
                },
              )
            else
              ListTile(
                leading: const Icon(Icons.login_rounded, color: AppColors.brandBlue),
                title: Text(isAr ? 'تسجيل الدخول' : 'Sign In'),
                onTap: () {
                  Navigator.pop(context);
                  context.push('/login');
                },
              ),
          ],
        ),
      ),
    );
  }
}
