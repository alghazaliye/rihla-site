import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/config/network_config.dart';
import '../../core/theme/app_colors.dart';
import '../../domain/models/config_models.dart';
import '../../domain/models/core_models.dart';
import '../state/app_controller.dart';
import '../widgets/app_drawer.dart';
import '../widgets/common_states.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key, required this.app});
  final AppController app;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final isAr = app.isArabic;
        return Scaffold(
          appBar: AppBar(
            title: Text(isAr ? 'الإشعارات' : 'Notifications'),
            actions: [
              IconButton(
                tooltip: isAr ? 'تحديث' : 'Refresh',
                icon: const Icon(Icons.refresh_rounded),
                onPressed: app.loadNotifications,
              ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: app.loadNotifications,
            child: app.notifications.isEmpty
                ? ListView(
                    children: [
                      const SizedBox(height: 80),
                      EmptyStateView(
                        icon: Icons.notifications_none_rounded,
                        title: isAr
                            ? 'لا توجد إشعارات حاليًا'
                            : 'No notifications yet',
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: app.notifications.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final n = app.notifications[i];
                      return Card(
                        child: ListTile(
                          leading: Icon(
                            n.isRead
                                ? Icons.notifications_outlined
                                : Icons.notifications_active_rounded,
                            color: n.isRead ? Colors.grey : AppColors.brandBlue,
                          ),
                          title: Text(
                            n.title,
                            style: TextStyle(
                              fontWeight: n.isRead
                                  ? FontWeight.w600
                                  : FontWeight.w800,
                            ),
                          ),
                          subtitle: Text(n.body),
                          onTap: () {
                            if (!n.isRead) app.markNotificationRead(n.id);
                          },
                        ),
                      );
                    },
                  ),
          ),
        );
      },
    );
  }
}

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key, required this.app});
  final AppController app;

  Future<void> _confirmLogout(BuildContext context, bool isAr) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isAr ? 'تسجيل الخروج' : 'Sign Out'),
        content: Text(
          isAr
              ? 'هل أنت متأكد من رغبتك في تسجيل الخروج من حسابك؟'
              : 'Are you sure you want to sign out of your account?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isAr ? 'خروج' : 'Sign Out'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await app.logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final isAr = app.isArabic;
        final user = app.currentUser;
        final avatarUrl = NetworkConfig.resolveMediaUrl(user?.profileImageUrl);
        return Scaffold(
          drawer: AppSideDrawer(app: app),
          appBar: AppBar(title: Text(isAr ? 'حسابي' : 'My Account')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 114),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.brandNavy,
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: avatarUrl != null
                            ? Image.network(
                                avatarUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Icon(
                                  Icons.person_rounded,
                                  size: 32,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(
                                Icons.person_rounded,
                                size: 32,
                                color: Colors.white,
                              ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: user != null
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    user.fullName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16,
                                    ),
                                  ),
                                  Text(
                                    user.email,
                                    style: TextStyle(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isAr ? 'زائر' : 'Guest',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    isAr
                                        ? 'سجّل دخولك للوصول لجميع المزايا'
                                        : 'Sign in for full access',
                                  ),
                                ],
                              ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (!app.isAuthenticated)
                ElevatedButton(
                  onPressed: () => context.push('/login'),
                  child: Text(
                    isAr ? 'تسجيل الدخول / إنشاء حساب' : 'Sign In / Register',
                  ),
                )
              else ...[
                _tile(
                  context,
                  isAr,
                  Icons.edit_rounded,
                  isAr ? 'تعديل بيانات الحساب' : 'Edit Profile',
                  '/edit-profile',
                ),
                _tile(
                  context,
                  isAr,
                  Icons.groups_rounded,
                  isAr ? 'المسافرون المحفوظون' : 'Saved Passengers',
                  '/saved-passengers',
                ),
                _tile(
                  context,
                  isAr,
                  Icons.qr_code_2_rounded,
                  isAr ? 'تذاكري الإلكترونية' : 'E-Tickets',
                  '/tickets',
                ),
                _tile(
                  context,
                  isAr,
                  Icons.shield_rounded,
                  isAr ? 'الأمان والجلسات' : 'Security & Sessions',
                  '/security',
                ),
              ],
              _tile(
                context,
                isAr,
                Icons.settings_rounded,
                isAr ? 'الإعدادات' : 'Settings',
                '/settings',
              ),
              _tile(
                context,
                isAr,
                Icons.support_agent_rounded,
                isAr ? 'الدعم والمساعدة' : 'Support & Help',
                '/support',
              ),
              if (app.isAuthenticated) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => _confirmLogout(context, isAr),
                  icon: const Icon(
                    Icons.logout_rounded,
                    color: AppColors.error,
                  ),
                  label: Text(
                    isAr ? 'تسجيل الخروج' : 'Sign Out',
                    style: const TextStyle(color: AppColors.error),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _tile(
    BuildContext context,
    bool isAr,
    IconData icon,
    String title,
    String route,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Icon(icon, color: AppColors.brandBlue),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        trailing: Icon(
          isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
        ),
        onTap: () => context.push(route),
      ),
    );
  }
}

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key, required this.app});
  final AppController app;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _name = TextEditingController(
    text: widget.app.currentUser?.fullName ?? '',
  );
  late final TextEditingController _email = TextEditingController(
    text: widget.app.currentUser?.email ?? '',
  );
  late final TextEditingController _phone = TextEditingController(
    text: widget.app.currentUser?.phone ?? '',
  );
  final TextEditingController _savedNameAr = TextEditingController();
  final TextEditingController _savedNameEn = TextEditingController();
  final TextEditingController _passport = TextEditingController();
  final TextEditingController _nationality = TextEditingController();
  final TextEditingController _birthDate = TextEditingController();
  String _gender = 'male';
  bool _loadingCustomerProfile = false;
  String? _previewPath;
  String? _previewName;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadCustomerProfile();
  }

  Future<void> _loadCustomerProfile() async {
    if (!widget.app.isAuthenticated) return;
    setState(() => _loadingCustomerProfile = true);
    final res = await widget.app.repository.getCustomerProfile();
    if (!mounted) return;
    setState(() {
      _loadingCustomerProfile = false;
      if (res.isSuccess && res.data != null) {
        final cp = res.data!;
        _savedNameAr.text = cp.fullNameAr;
        _savedNameEn.text = cp.fullNameEn;
        _passport.text = cp.passportNumber;
        _nationality.text = cp.nationality;
        _birthDate.text = cp.birthDate;
        _gender = cp.gender == 'female' ? 'female' : 'male';
      }
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _savedNameAr.dispose();
    _savedNameEn.dispose();
    _passport.dispose();
    _nationality.dispose();
    _birthDate.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked != null) {
      setState(() {
        _previewPath = picked.path;
        _previewName = picked.name;
      });
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    if (_previewPath != null && _previewName != null) {
      await widget.app.repository.uploadProfileImage(
        _previewPath!,
        _previewName!,
      );
    }
    final res = await widget.app.repository.updateProfile(
      fullName: _name.text,
      email: _email.text,
      phoneCountryCode: widget.app.currentUser?.phoneCountryCode ?? '+967',
      phone: _phone.text,
    );
    await widget.app.repository.updateCustomerProfile(
      CustomerSavedProfile(
        fullNameAr: _savedNameAr.text.trim().isNotEmpty
            ? _savedNameAr.text.trim()
            : _name.text.trim(),
        fullNameEn: _savedNameEn.text.trim(),
        gender: _gender,
        phoneCountryCode: widget.app.currentUser?.phoneCountryCode ?? '+967',
        phone: _phone.text.trim(),
        passportNumber: _passport.text.trim(),
        nationality: _nationality.text.trim(),
        birthDate: _birthDate.text.trim(),
      ),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    res.fold(
      onSuccess: (user) {
        widget.app.onAuthenticated(user);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.app.isArabic ? 'تم حفظ التغييرات' : 'Profile updated',
            ),
          ),
        );
        context.pop();
      },
      onFailure: (e) =>
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(e.message))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.app.isArabic;
    return Scaffold(
      appBar: AppBar(
        title: Text(isAr ? 'تعديل بيانات الحساب' : 'Edit Profile'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: Column(
              children: [
                Container(
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.brandBlue, width: 2.5),
                    color: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest,
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _previewPath != null
                      ? Image.file(File(_previewPath!), fit: BoxFit.cover)
                      : const Icon(Icons.person_rounded, size: 54),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: _pickPhoto,
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: Text(
                    isAr ? 'معاينة واختيار صورة جديدة' : 'Pick & Preview Photo',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _name,
            decoration: InputDecoration(
              labelText: isAr ? 'الاسم الكامل' : 'Full Name',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(
              labelText: isAr ? 'البريد الإلكتروني' : 'Email',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              labelText: isAr ? 'رقم الهاتف' : 'Phone',
            ),
          ),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.badge_outlined,
                        color: AppColors.brandBlue,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isAr
                              ? 'بيانات المسافر الافتراضية'
                              : 'Saved Traveler Profile',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      if (_loadingCustomerProfile)
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _savedNameAr,
                    decoration: InputDecoration(
                      labelText: isAr ? 'الاسم بالعربية' : 'Name (Arabic)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _savedNameEn,
                    decoration: InputDecoration(
                      labelText: isAr
                          ? 'الاسم بالإنجليزية (للجواز)'
                          : 'Name (English)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: _gender,
                    decoration: InputDecoration(
                      labelText: isAr ? 'الجنس' : 'Gender',
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 'male',
                        child: Text(isAr ? 'ذكر' : 'Male'),
                      ),
                      DropdownMenuItem(
                        value: 'female',
                        child: Text(isAr ? 'أنثى' : 'Female'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _gender = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _passport,
                    decoration: InputDecoration(
                      labelText: isAr ? 'رقم الجواز' : 'Passport Number',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _nationality,
                    decoration: InputDecoration(
                      labelText: isAr
                          ? 'رمز الجنسية (مثال: YE)'
                          : 'Nationality Code (e.g. YE)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _birthDate,
                    decoration: InputDecoration(
                      labelText: isAr
                          ? 'تاريخ الميلاد (YYYY-MM-DD)'
                          : 'Birth Date (YYYY-MM-DD)',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _saving ? null : _save,
            child: Text(isAr ? 'حفظ البيانات' : 'Save Changes'),
          ),
        ],
      ),
    );
  }
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.app});
  final AppController app;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  List<TimezoneOption> _timezones = const [
    TimezoneOption(
      id: 'Asia/Riyadh',
      labelAr: 'الرياض (توقيت السعودية)',
      labelEn: 'Riyadh (KSA)',
    ),
    TimezoneOption(
      id: 'Asia/Aden',
      labelAr: 'عدن / صنعاء (توقيت اليمن)',
      labelEn: 'Aden / Sanaa (Yemen)',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadTimezones();
  }

  Future<void> _loadTimezones() async {
    final res = await widget.app.repository.getTimezones();
    if (mounted && res.isSuccess && (res.data ?? []).isNotEmpty) {
      setState(() => _timezones = res.data!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    final isAr = app.isArabic;

    return Scaffold(
      appBar: AppBar(title: Text(isAr ? 'الإعدادات' : 'Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAr ? 'مظهر التطبيق' : 'Appearance',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  SegmentedButton<AppThemeSetting>(
                    segments: [
                      ButtonSegment(
                        value: AppThemeSetting.system,
                        label: Text(isAr ? 'تلقائي' : 'System'),
                      ),
                      ButtonSegment(
                        value: AppThemeSetting.light,
                        label: Text(isAr ? 'فاتح' : 'Light'),
                      ),
                      ButtonSegment(
                        value: AppThemeSetting.dark,
                        label: Text(isAr ? 'داكن' : 'Dark'),
                      ),
                    ],
                    selected: {app.themeSetting},
                    onSelectionChanged: (s) => app.setTheme(s.first),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    isAr ? 'لغة التطبيق' : 'Language',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  SegmentedButton<AppLanguage>(
                    segments: const [
                      ButtonSegment(
                        value: AppLanguage.arabic,
                        label: Text('العربية'),
                      ),
                      ButtonSegment(
                        value: AppLanguage.english,
                        label: Text('English'),
                      ),
                    ],
                    selected: {app.language},
                    onSelectionChanged: (s) => app.setLanguage(s.first),
                  ),
                  const SizedBox(height: 20),
                  DropdownButtonFormField<String>(
                    value: _timezones.any((t) => t.id == app.timezone)
                        ? app.timezone
                        : _timezones.first.id,
                    decoration: InputDecoration(
                      labelText: isAr ? 'المنطقة الزمنية' : 'Timezone',
                    ),
                    items: _timezones
                        .map(
                          (t) => DropdownMenuItem(
                            value: t.id,
                            child: Text(t.localizedLabel(isAr)),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) app.setTimezone(v);
                    },
                  ),
                  if (app.appSettings.pushNotificationsEnabled) ...[
                    const SizedBox(height: 16),
                    const Divider(height: 1),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        isAr ? 'تفعيل الإشعارات الفورية' : 'Push Notifications',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        isAr
                            ? 'تنبيهات حالة الحجز والرحلات'
                            : 'Booking and trip status alerts',
                      ),
                      value: app.pushNotificationsPref,
                      onChanged: app.setPushNotificationsPref,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
