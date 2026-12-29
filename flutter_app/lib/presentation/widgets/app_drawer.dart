import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/network_config.dart';
import '../../core/theme/app_colors.dart';
import '../state/app_controller.dart';

class AppSideDrawer extends StatelessWidget {
  const AppSideDrawer({super.key, required this.app});
  final AppController app;

  @override
  Widget build(BuildContext context) {
    final isAr = app.isArabic;
    final user = app.currentUser;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final scheme = theme.colorScheme;
    final avatarUrl = NetworkConfig.resolveMediaUrl(user?.profileImageUrl);

    bool showSection(List<String> keys, {bool fallback = true}) {
      if (app.appSections.isEmpty) return fallback;
      for (final s in app.appSections) {
        if (keys.contains(s.sectionKey)) {
          return s.isVisible && s.showInNav;
        }
      }
      return fallback;
    }

    final showSupport =
        app.appSettings.showSupportContact &&
        showSection(const [
          'support',
          'contact',
          'faq',
          'contact_us',
        ], fallback: true);
    final showTickets = showSection(const [
      'tickets',
      'e_tickets',
    ], fallback: true);
    final showSaved = showSection(const [
      'saved_passengers',
      'passengers',
    ], fallback: true);

    return Drawer(
      backgroundColor: isDark ? AppColors.darkBg : AppColors.lightBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(
          left: isAr ? const Radius.circular(28) : Radius.zero,
          right: isAr ? Radius.zero : const Radius.circular(28),
        ),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            // Brand / User Profile Card (Login & Register live exclusively here for guests)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: isDark
                      ? AppColors.darkOutline
                      : AppColors.lightSurfaceBorder,
                ),
                boxShadow: AppColors.softCardShadow(isDark),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      if (user != null)
                        _DrawerAvatar(imageUrl: avatarUrl, name: user.fullName)
                      else
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.asset(
                            'assets/images/hayya_icon.png',
                            width: 50,
                            height: 50,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                color: AppColors.brandNavy,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.directions_bus_rounded,
                                color: Colors.white,
                                size: 28,
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user != null
                                  ? user.fullName
                                  : (isAr
                                        ? 'أهلًا بك في هيا نسافر'
                                        : 'Welcome to HAYYA NSAFFER'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: scheme.onSurface,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              user != null
                                  ? (user.email.isNotEmpty
                                        ? user.email
                                        : user.phone)
                                  : (isAr
                                        ? 'قارن شركات النقل واحجز مقعدك بسهولة'
                                        : 'Compare carriers and book seats easily'),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: scheme.onSurfaceVariant,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (!app.isAuthenticated) ...[
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      key: const ValueKey('drawer_login_button'),
                      onPressed: () {
                        Navigator.pop(context);
                        context.push('/login');
                      },
                      icon: const Icon(Icons.login_rounded, size: 19),
                      label: Text(isAr ? 'تسجيل الدخول' : 'Sign In'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      key: const ValueKey('drawer_register_button'),
                      onPressed: () {
                        Navigator.pop(context);
                        context.push('/register');
                      },
                      icon: const Icon(
                        Icons.person_add_alt_1_rounded,
                        size: 19,
                      ),
                      label: Text(isAr ? 'إنشاء حساب جديد' : 'Create Account'),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Primary Navigation Group
            _DrawerGroupCard(
              isDark: isDark,
              children: [
                _DrawerNavTile(
                  icon: Icons.home_rounded,
                  label: isAr ? 'الرئيسية' : 'Home',
                  onTap: () {
                    Navigator.pop(context);
                    context.go('/home');
                  },
                ),
                _DrawerNavTile(
                  icon: Icons.confirmation_number_rounded,
                  label: isAr ? 'حجوزاتي' : 'My Bookings',
                  onTap: () {
                    Navigator.pop(context);
                    context.go('/bookings');
                  },
                ),
                if (showTickets)
                  _DrawerNavTile(
                    icon: Icons.qr_code_2_rounded,
                    label: isAr ? 'تذاكري الإلكترونية' : 'E-Tickets',
                    onTap: () {
                      Navigator.pop(context);
                      context.push('/tickets');
                    },
                  ),
                if (showSaved)
                  _DrawerNavTile(
                    icon: Icons.groups_rounded,
                    label: isAr ? 'المسافرون المحفوظون' : 'Saved Passengers',
                    onTap: () {
                      Navigator.pop(context);
                      context.push('/saved-passengers');
                    },
                  ),
                _DrawerNavTile(
                  icon: Icons.notifications_rounded,
                  label: isAr ? 'الإشعارات' : 'Notifications',
                  trailing: app.unreadNotifications > 0
                      ? Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.error,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${app.unreadNotifications}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        )
                      : null,
                  onTap: () {
                    Navigator.pop(context);
                    context.push('/notifications');
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Account & Preferences Group
            _DrawerGroupCard(
              isDark: isDark,
              children: [
                if (app.isAuthenticated)
                  _DrawerNavTile(
                    icon: Icons.manage_accounts_rounded,
                    label: isAr ? 'تعديل الملف الشخصي' : 'Edit Profile',
                    onTap: () {
                      Navigator.pop(context);
                      context.push('/edit-profile');
                    },
                  ),
                _DrawerNavTile(
                  icon: Icons.settings_rounded,
                  label: isAr ? 'الإعدادات' : 'Settings',
                  onTap: () {
                    Navigator.pop(context);
                    context.push('/settings');
                  },
                ),
                _DrawerNavTile(
                  icon: Icons.shield_rounded,
                  label: isAr
                      ? 'الأمان والأجهزة الموثوقة'
                      : 'Security & Devices',
                  onTap: () {
                    Navigator.pop(context);
                    context.push('/security');
                  },
                ),
                if (showSupport)
                  _DrawerNavTile(
                    icon: Icons.support_agent_rounded,
                    label: isAr ? 'الدعم والأسئلة الشائعة' : 'Support & FAQ',
                    onTap: () {
                      Navigator.pop(context);
                      context.push('/support');
                    },
                  ),
              ],
            ),
            if (app.isAuthenticated) ...[
              const SizedBox(height: 14),
              Container(
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurface : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.error.withOpacity(0.25)),
                ),
                child: ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  leading: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.errorSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.logout_rounded,
                      color: AppColors.error,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    isAr ? 'تسجيل الخروج' : 'Sign Out',
                    style: const TextStyle(
                      color: AppColors.error,
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                  ),
                  onTap: () async {
                    Navigator.pop(context);
                    await app.logout();
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DrawerAvatar extends StatelessWidget {
  const _DrawerAvatar({required this.imageUrl, required this.name});
  final String? imageUrl;
  final String name;

  @override
  Widget build(BuildContext context) {
    final fallback = CircleAvatar(
      radius: 26,
      backgroundColor: AppColors.brandSkyTint,
      child: Text(
        name.trim().isNotEmpty
            ? String.fromCharCode(name.trim().runes.first)
            : 'م',
        style: const TextStyle(
          color: AppColors.brandNavy,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
    if (imageUrl == null) return fallback;
    return ClipOval(
      child: Image.network(
        imageUrl!,
        width: 52,
        height: 52,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback,
      ),
    );
  }
}

class _DrawerGroupCard extends StatelessWidget {
  const _DrawerGroupCard({required this.isDark, required this.children});
  final bool isDark;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isDark ? AppColors.darkOutline : AppColors.lightSurfaceBorder,
        ),
        boxShadow: AppColors.softCardShadow(isDark),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (int i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1)
              Divider(
                height: 1,
                indent: 64,
                endIndent: 16,
                color: isDark
                    ? AppColors.darkOutline.withOpacity(0.5)
                    : AppColors.lightSurfaceBorder,
              ),
          ],
        ],
      ),
    );
  }
}

class _DrawerNavTile extends StatelessWidget {
  const _DrawerNavTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListTile(
      minVerticalPadding: 12,
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurfaceAlt : AppColors.brandSkyTint,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          icon,
          size: 20,
          color: isDark ? const Color(0xFF5CADFF) : AppColors.brandBlue,
        ),
      ),
      title: Text(
        label,
        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
      ),
      trailing:
          trailing ??
          Icon(
            Icons.chevron_right_rounded,
            size: 20,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
      onTap: onTap,
    );
  }
}
