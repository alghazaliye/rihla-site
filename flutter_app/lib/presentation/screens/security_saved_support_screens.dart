import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/auth/google_id_token_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../domain/models/booking_models.dart';
import '../../domain/models/config_models.dart';
import '../state/app_controller.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/common_states.dart';

class CustomerSecurityScreen extends StatefulWidget {
  const CustomerSecurityScreen({super.key, required this.app});
  final AppController app;

  @override
  State<CustomerSecurityScreen> createState() => _CustomerSecurityScreenState();
}

class _CustomerSecurityScreenState extends State<CustomerSecurityScreen> {
  List<UserSessionItem> _sessions = const [];
  List<TrustedDeviceItem> _devices = const [];
  List<UserActivityItem> _activity = const [];
  List<PhoneCountryOption> _phoneCountries = const [kDefaultPhoneCountry];
  GoogleLinkStatus? _googleStatus;
  DeviceStatusResult? _deviceStatus;
  bool _googleBusy = false;
  bool _verificationBusy = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final sRes = await widget.app.repository.getSessions();
    final dRes = await widget.app.repository.getTrustedDevices();
    final dsRes = await widget.app.repository.getDeviceStatus();
    final aRes = await widget.app.repository.getActivity();
    final gRes = await widget.app.repository.getGoogleLinkStatus();
    final pRes = await widget.app.repository.getPhoneCountries();
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (sRes.isSuccess) _sessions = sRes.data ?? const [];
      if (dRes.isSuccess) _devices = dRes.data ?? const [];
      if (dsRes.isSuccess) {
        _deviceStatus = dsRes.data;
        widget.app.currentDeviceStatus = dsRes.data;
      }
      if (aRes.isSuccess) _activity = aRes.data ?? const [];
      if (gRes.isSuccess) _googleStatus = gRes.data;
      if (pRes.isSuccess && (pRes.data?.isNotEmpty ?? false)) {
        _phoneCountries = pRes.data!;
      }
    });
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.error : null,
      ),
    );
  }

  Future<void> _openVerificationDialog(String field) async {
    final isAr = widget.app.isArabic;
    final user = widget.app.currentUser;
    if (user == null || _verificationBusy) return;

    final isPhone = field == 'phone';
    final formKey = GlobalKey<FormState>();
    final ctrl = TextEditingController(text: isPhone ? user.phone : user.email);
    var dialCode = _phoneCountries.any((c) => c.code == user.phoneCountryCode)
        ? user.phoneCountryCode
        : (_phoneCountries.any((c) => c.code == '+967')
              ? '+967'
              : _phoneCountries.first.code);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            isPhone
                ? (isAr
                      ? 'توثيق أو تغيير رقم الهاتف'
                      : 'Verify or Change Phone')
                : (isAr
                      ? 'توثيق أو تغيير البريد الإلكتروني'
                      : 'Verify or Change Email'),
          ),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  isPhone
                      ? (isAr
                            ? 'سنرسل رمز تحقق إلى الرقم الجديد لتأكيد ملكيته.'
                            : 'We will send a verification code to confirm this phone number.')
                      : (isAr
                            ? 'سنرسل رمز تحقق إلى البريد الإلكتروني لتأكيد ملكيته.'
                            : 'We will send a verification code to confirm this email address.'),
                  style: TextStyle(
                    fontSize: 13,
                    color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 14),
                if (isPhone)
                  PhoneWithCountryField(
                    fieldKey: const ValueKey('security_verify_phone_field'),
                    controller: ctrl,
                    countries: _phoneCountries,
                    selectedCode: dialCode,
                    onCodeChanged: (code) =>
                        setDialogState(() => dialCode = code),
                    isArabic: isAr,
                    validator: (v) => Validators.isValidPhone(v ?? '')
                        ? null
                        : (isAr
                              ? 'أدخل رقم هاتف صحيحًا.'
                              : 'Enter a valid phone number.'),
                  )
                else
                  TextFormField(
                    key: const ValueKey('security_verify_email_field'),
                    controller: ctrl,
                    keyboardType: TextInputType.emailAddress,
                    textDirection: TextDirection.ltr,
                    decoration: InputDecoration(
                      labelText: isAr ? 'البريد الإلكتروني' : 'Email Address',
                      prefixIcon: const Icon(Icons.mail_outline_rounded),
                    ),
                    validator: (v) => Validators.isValidEmail(v ?? '')
                        ? null
                        : (isAr
                              ? 'أدخل بريدًا إلكترونيًا صحيحًا.'
                              : 'Enter a valid email address.'),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(isAr ? 'إلغاء' : 'Cancel'),
            ),
            ElevatedButton(
              key: const ValueKey('security_send_verification_otp_button'),
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                Navigator.of(ctx).pop(true);
              },
              child: Text(isAr ? 'إرسال الرمز' : 'Send Code'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted) {
      ctrl.dispose();
      return;
    }

    final targetValue = isPhone
        ? Validators.normalizeE164Phone(ctrl.text, countryCode: dialCode)
        : ctrl.text.trim();
    ctrl.dispose();

    setState(() => _verificationBusy = true);
    final res = await widget.app.repository.requestVerification(
      field,
      value: targetValue,
    );
    if (!mounted) return;
    setState(() => _verificationBusy = false);

    res.fold(
      onSuccess: (challenge) async {
        final verified = await context.push<bool>(
          '/otp',
          extra: {
            'purpose': isPhone ? 'phone_change' : 'email_change',
            'challengeId': challenge.challengeId,
            'challenge': challenge,
          },
        );
        if (verified == true && mounted) {
          await _load();
        }
      },
      onFailure: (e) =>
          _showSnack(Validators.formatAuthErrorMessage(e, isAr), isError: true),
    );
  }

  Future<void> _linkGoogle() async {
    final isAr = widget.app.isArabic;
    final config = _googleStatus?.settings;
    if (config == null ||
        !config.enabled ||
        config.webClientId.trim().isEmpty) {
      _showSnack(
        isAr
            ? 'تسجيل الدخول عبر Google غير مفعّل حاليًا.'
            : 'Google Sign-In is currently unavailable.',
        isError: true,
      );
      return;
    }

    setState(() => _googleBusy = true);
    final tokenRes = await GoogleIdTokenProvider.requestIdToken(
      config,
      isArabic: isAr,
    );
    if (!mounted) return;
    if (tokenRes.isFailure) {
      setState(() => _googleBusy = false);
      _showSnack(
        Validators.formatAuthErrorMessage(tokenRes.error!, isAr),
        isError: true,
      );
      return;
    }

    final res = await widget.app.repository.linkGoogleAccount(
      idToken: tokenRes.data!,
    );
    if (!mounted) return;
    setState(() => _googleBusy = false);

    res.fold(
      onSuccess: (_) async {
        _showSnack(
          isAr
              ? 'تم ربط حساب Google بنجاح.'
              : 'Google account linked successfully.',
        );
        await _load();
      },
      onFailure: (e) =>
          _showSnack(Validators.formatAuthErrorMessage(e, isAr), isError: true),
    );
  }

  Future<void> _unlinkGoogle() async {
    final isAr = widget.app.isArabic;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isAr ? 'فك ربط حساب Google' : 'Unlink Google Account'),
        content: Text(
          isAr
              ? 'هل أنت متأكد من رغبتك في فك ربط حساب Google من هذا الحساب؟ تأكد أن لديك وسيلة دخول أخرى (كلمة مرور أو هاتف/بريد موثق).'
              : 'Are you sure you want to unlink your Google account? Make sure you have another sign-in method available.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          ElevatedButton(
            key: const ValueKey('security_confirm_unlink_google_button'),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(isAr ? 'فك الربط' : 'Unlink'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    setState(() => _googleBusy = true);
    final res = await widget.app.repository.unlinkGoogleAccount();
    if (!mounted) return;
    setState(() => _googleBusy = false);

    res.fold(
      onSuccess: (_) async {
        _showSnack(
          isAr ? 'تم فك ربط حساب Google.' : 'Google account unlinked.',
        );
        await _load();
      },
      onFailure: (e) =>
          _showSnack(Validators.formatAuthErrorMessage(e, isAr), isError: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.app.isArabic;
    final user = widget.app.currentUser;
    final googleStatus = _googleStatus;
    final canShowGoogleCard =
        googleStatus != null &&
        (googleStatus.linked ||
            (googleStatus.settings.enabled &&
                googleStatus.settings.showApp &&
                googleStatus.settings.webClientId.trim().isNotEmpty));

    final hasEmail = user != null && user.email.trim().isNotEmpty;
    final hasPhone = user != null && user.phone.trim().isNotEmpty;
    final phoneDisplay = hasPhone
        ? (user.phone.trim().startsWith('+')
              ? user.phone.trim()
              : '${user.phoneCountryCode} ${user.phone.trim()}')
        : (isAr ? 'لم يُضف رقم هاتف بعد' : 'No phone number added');

    return Scaffold(
      appBar: AppBar(
        title: Text(isAr ? 'الأمان والجلسات' : 'Security & Devices'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (user != null) ...[
                  Text(
                    isAr ? 'توثيق الحساب' : 'Account Verification',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          leading: Icon(
                            user.emailVerified
                                ? Icons.verified_rounded
                                : Icons.mail_outline_rounded,
                            color: user.emailVerified
                                ? AppColors.success
                                : AppColors.warning,
                          ),
                          title: Text(
                            hasEmail
                                ? user.email
                                : (isAr
                                      ? 'لم يُضف بريد إلكتروني بعد'
                                      : 'No email added'),
                            textDirection: hasEmail ? TextDirection.ltr : null,
                          ),
                          subtitle: Text(
                            user.emailVerified
                                ? (isAr
                                      ? 'البريد الإلكتروني موثق'
                                      : 'Email verified')
                                : (hasEmail
                                      ? (isAr
                                            ? 'البريد الإلكتروني غير موثق'
                                            : 'Email not verified')
                                      : (isAr
                                            ? 'أضف بريدًا ووثّقه برمز OTP'
                                            : 'Add & verify email via OTP')),
                          ),
                          trailing: Wrap(
                            spacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (user.emailVerified)
                                StatusBadge(
                                  label: isAr ? 'موثق' : 'Verified',
                                  color: AppColors.success,
                                ),
                              TextButton(
                                key: const ValueKey(
                                  'security_verify_email_button',
                                ),
                                onPressed: _verificationBusy
                                    ? null
                                    : () => _openVerificationDialog('email'),
                                child: Text(
                                  user.emailVerified
                                      ? (isAr ? 'تغيير' : 'Change')
                                      : (hasEmail
                                            ? (isAr ? 'توثيق' : 'Verify')
                                            : (isAr ? 'إضافة' : 'Add')),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: Icon(
                            user.phoneVerified
                                ? Icons.verified_rounded
                                : Icons.phone_android_rounded,
                            color: user.phoneVerified
                                ? AppColors.success
                                : AppColors.warning,
                          ),
                          title: Text(
                            phoneDisplay,
                            textDirection: hasPhone ? TextDirection.ltr : null,
                          ),
                          subtitle: Text(
                            user.phoneVerified
                                ? (isAr ? 'رقم الهاتف موثق' : 'Phone verified')
                                : (hasPhone
                                      ? (isAr
                                            ? 'رقم الهاتف غير موثق'
                                            : 'Phone not verified')
                                      : (isAr
                                            ? 'أضف رقم هاتف ووثّقه برمز OTP'
                                            : 'Add & verify phone via OTP')),
                          ),
                          trailing: Wrap(
                            spacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (user.phoneVerified)
                                StatusBadge(
                                  label: isAr ? 'موثق' : 'Verified',
                                  color: AppColors.success,
                                ),
                              TextButton(
                                key: const ValueKey(
                                  'security_verify_phone_button',
                                ),
                                onPressed: _verificationBusy
                                    ? null
                                    : () => _openVerificationDialog('phone'),
                                child: Text(
                                  user.phoneVerified
                                      ? (isAr ? 'تغيير' : 'Change')
                                      : (hasPhone
                                            ? (isAr ? 'توثيق' : 'Verify')
                                            : (isAr ? 'إضافة' : 'Add')),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                ],
                if (canShowGoogleCard) ...[
                  Text(
                    isAr ? 'ربط حساب Google' : 'Google Account Linking',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    key: const ValueKey('security_google_link_card'),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Text(
                                  'G',
                                  style: TextStyle(
                                    color: Color(0xFF4285F4),
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      googleStatus.linked
                                          ? (isAr
                                                ? 'حساب Google مرتبط'
                                                : 'Google account linked')
                                          : (isAr
                                                ? 'غير مرتبط بحساب Google'
                                                : 'Not linked to Google'),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    if (googleStatus.linked &&
                                        (googleStatus.email?.isNotEmpty ??
                                            false))
                                      Text(
                                        googleStatus.email!,
                                        textDirection: TextDirection.ltr,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurfaceVariant,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              StatusBadge(
                                label: googleStatus.linked
                                    ? (isAr ? 'مرتبط' : 'Linked')
                                    : (isAr ? 'غير مرتبط' : 'Unlinked'),
                                color: googleStatus.linked
                                    ? AppColors.success
                                    : AppColors.warning,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (googleStatus.linked)
                            OutlinedButton.icon(
                              key: const ValueKey(
                                'security_unlink_google_button',
                              ),
                              onPressed: _googleBusy ? null : _unlinkGoogle,
                              icon: _googleBusy
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.link_off_rounded,
                                      color: AppColors.error,
                                    ),
                              label: Text(
                                isAr
                                    ? 'فك ربط حساب Google'
                                    : 'Unlink Google Account',
                                style: const TextStyle(color: AppColors.error),
                              ),
                            )
                          else
                            GoogleContinueButton(
                              key: const ValueKey(
                                'security_link_google_button',
                              ),
                              label: isAr
                                  ? 'ربط حساب Google'
                                  : 'Link Google Account',
                              loading: _googleBusy,
                              onPressed: _googleBusy ? null : _linkGoogle,
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                ],
                Text(
                  isAr ? 'الجلسات النشطة' : 'Active Sessions',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                ..._sessions.map(
                  (s) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: Icon(
                        s.isCurrent
                            ? Icons.verified_user_rounded
                            : Icons.devices_rounded,
                        color: s.isCurrent
                            ? AppColors.success
                            : AppColors.brandBlue,
                      ),
                      title: Text(s.deviceName),
                      subtitle: Text('${s.ipAddress} • ${s.lastActiveAt}'),
                      trailing: s.isCurrent
                          ? null
                          : IconButton(
                              tooltip: isAr ? 'إنهاء الجلسة' : 'Revoke session',
                              icon: const Icon(
                                Icons.logout_rounded,
                                color: AppColors.error,
                              ),
                              onPressed: () async {
                                await widget.app.repository.revokeSession(s.id);
                                await _load();
                              },
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () async {
                    await widget.app.repository.revokeOtherSessions();
                    await _load();
                  },
                  child: Text(
                    isAr
                        ? 'إنهاء جميع الجلسات الأخرى'
                        : 'Sign out other sessions',
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isAr ? 'الأجهزة الموثوقة' : 'Trusted Devices',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () async {
                        await widget.app.repository.trustCurrentDevice();
                        await _load();
                      },
                      icon: const Icon(Icons.add_moderator_outlined, size: 18),
                      label: Text(isAr ? 'توثيق هذا الجهاز' : 'Trust device'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Builder(
                  builder: (_) {
                    final status =
                        _deviceStatus ?? widget.app.currentDeviceStatus;
                    final policy =
                        status?.policy ?? widget.app.trustedDevicePolicy;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  status?.trusted == true
                                      ? Icons.verified_user_rounded
                                      : (status?.blocked == true
                                            ? Icons.block_rounded
                                            : Icons.phonelink_lock_outlined),
                                  color: status?.blocked == true
                                      ? AppColors.error
                                      : (status?.trusted == true
                                            ? AppColors.success
                                            : AppColors.warning),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    status?.blocked == true
                                        ? (isAr
                                              ? 'هذا الجهاز محظور'
                                              : 'This device is blocked')
                                        : (status?.trusted == true
                                              ? (isAr
                                                    ? 'هذا الجهاز موثوق'
                                                    : 'This device is trusted')
                                              : (isAr
                                                    ? 'هذا الجهاز غير موثوق بعد'
                                                    : 'This device is not trusted yet')),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                if (status?.requiresOtp == true)
                                  StatusBadge(
                                    label: isAr ? 'يتطلب OTP' : 'OTP required',
                                    color: AppColors.warning,
                                  ),
                              ],
                            ),
                            if (status?.trustExpiresAt != null &&
                                status!.trustExpiresAt!.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                isAr
                                    ? 'تنتهي الثقة في: ${status.trustExpiresAt}'
                                    : 'Trust expires: ${status.trustExpiresAt}',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ),
                            ],
                            const SizedBox(height: 6),
                            Text(
                              isAr
                                  ? 'مدة ثقة الجهاز: ${policy.trustDays} يومًا • OTP للأجهزة الجديدة: ${policy.requireOtpNewDevice ? 'مفعّل' : 'غير مفعّل'}'
                                  : 'Trust duration: ${policy.trustDays} days • OTP for new devices: ${policy.requireOtpNewDevice ? 'On' : 'Off'}',
                              style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                ..._devices.map(
                  (d) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const Icon(Icons.phone_iphone_rounded),
                      title: Text(d.deviceName),
                      subtitle: Text(d.lastSeenAt),
                      trailing: d.trusted
                          ? TextButton(
                              onPressed: () async {
                                await widget.app.repository.untrustDevice(d.id);
                                await _load();
                              },
                              child: Text(isAr ? 'إلغاء الثقة' : 'Untrust'),
                            )
                          : StatusBadge(
                              label: isAr ? 'غير موثوق' : 'Untrusted',
                              color: AppColors.warning,
                            ),
                    ),
                  ),
                ),
                if (_activity.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text(
                    isAr ? 'سجل نشاط الحساب' : 'Account Activity',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ..._activity
                      .take(15)
                      .map(
                        (a) => Card(
                          margin: const EdgeInsets.only(bottom: 6),
                          child: ListTile(
                            leading: const Icon(Icons.history_rounded),
                            title: Text(a.description),
                            subtitle: Text(a.createdAt),
                          ),
                        ),
                      ),
                ],
              ],
            ),
    );
  }
}

class SavedPassengersScreen extends StatefulWidget {
  const SavedPassengersScreen({super.key, required this.app});
  final AppController app;

  @override
  State<SavedPassengersScreen> createState() => _SavedPassengersScreenState();
}

class _SavedPassengersScreenState extends State<SavedPassengersScreen> {
  List<SavedPassenger> _items = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await widget.app.repository.getSavedPassengers();
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (res.isSuccess) _items = res.data ?? const [];
    });
  }

  Future<void> _uploadPassportFor(SavedPassenger passenger) async {
    final isAr = widget.app.isArabic;
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;
    final res = await widget.app.repository.uploadPassportDocument(
      filePath: picked.path,
      fileName: picked.name,
      passengerId: passenger.id,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          res.isSuccess
              ? (isAr
                    ? 'تم رفع صورة الجواز بنجاح.'
                    : 'Passport image uploaded.')
              : (res.error?.message ??
                    (isAr ? 'تعذر رفع الصورة.' : 'Upload failed.')),
        ),
        backgroundColor: res.isFailure ? AppColors.error : null,
      ),
    );
    if (res.isSuccess) await _load();
  }

  Future<void> _openEditor([SavedPassenger? existing]) async {
    final isAr = widget.app.isArabic;
    final nameCtrl = TextEditingController(text: existing?.fullNameAr ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    // Do NOT prefill raw passport number when editing an existing record.
    final passportCtrl = TextEditingController();
    var gender = existing?.gender ?? 'male';

    final save = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                existing == null
                    ? (isAr ? 'إضافة مسافر جديد' : 'Add Passenger')
                    : (isAr ? 'تعديل بيانات المسافر' : 'Edit Passenger'),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                  labelText: isAr ? 'الاسم الكامل' : 'Full Name',
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: gender,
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
                  if (v != null) setSheetState(() => gender = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: isAr ? 'رقم الهاتف' : 'Phone',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: passportCtrl,
                decoration: InputDecoration(
                  labelText: isAr
                      ? 'رقم الجواز (اختياري)'
                      : 'Passport (optional)',
                  hintText:
                      existing != null && existing.displayPassport.isNotEmpty
                      ? existing.displayPassport
                      : null,
                  helperText:
                      existing != null && existing.displayPassport.isNotEmpty
                      ? (isAr
                            ? 'اتركه فارغًا للإبقاء على الرقم المحفوظ.'
                            : 'Leave empty to keep the saved passport.')
                      : null,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(isAr ? 'حفظ' : 'Save'),
              ),
            ],
          ),
        ),
      ),
    );

    if (save == true && nameCtrl.text.trim().isNotEmpty) {
      final passportInput = passportCtrl.text.trim();
      final payload = <String, dynamic>{
        'full_name_ar': nameCtrl.text.trim(),
        'gender': gender,
        'phone_country_code': existing?.phoneCountryCode ?? '+967',
        'phone': phoneCtrl.text.trim(),
        if (passportInput.isNotEmpty) 'passport_number': passportInput,
      };
      if (existing == null) {
        await widget.app.repository.createSavedPassenger(payload);
      } else {
        await widget.app.repository.updateSavedPassenger(existing.id, payload);
      }
      await _load();
    }
    nameCtrl.dispose();
    phoneCtrl.dispose();
    passportCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.app.isArabic;
    return Scaffold(
      appBar: AppBar(
        title: Text(isAr ? 'المسافرون المحفوظون' : 'Saved Passengers'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: Text(isAr ? 'إضافة' : 'Add'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
          ? EmptyStateView(
              icon: Icons.groups_outlined,
              title: isAr
                  ? 'لا يوجد مسافرون محفوظون بعد'
                  : 'No saved passengers yet',
              actionLabel: isAr ? 'إضافة مسافر' : 'Add Passenger',
              onAction: () => _openEditor(),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
              itemCount: _items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final p = _items[i];
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.person_outline_rounded),
                    title: Text(
                      p.fullNameAr,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('${p.phoneCountryCode} ${p.phone}'),
                        if (p.displayPassport.isNotEmpty || p.hasPassportImage)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                if (p.displayPassport.isNotEmpty)
                                  Text(
                                    p.displayPassport,
                                    textDirection: TextDirection.ltr,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                                  ),
                                if (p.hasPassportImage)
                                  StatusBadge(
                                    label: isAr
                                        ? 'صورة جواز'
                                        : 'Passport photo',
                                    color: AppColors.success,
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: isAr
                              ? 'رفع صورة الجواز'
                              : 'Upload passport photo',
                          icon: const Icon(
                            Icons.upload_file_outlined,
                            color: AppColors.brandTurquoise,
                          ),
                          onPressed: () => _uploadPassportFor(p),
                        ),
                        IconButton(
                          tooltip: isAr ? 'تعديل' : 'Edit',
                          icon: const Icon(
                            Icons.edit_outlined,
                            color: AppColors.brandBlue,
                          ),
                          onPressed: () => _openEditor(p),
                        ),
                        IconButton(
                          tooltip: isAr ? 'حذف' : 'Delete',
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: AppColors.error,
                          ),
                          onPressed: () async {
                            await widget.app.repository.deleteSavedPassenger(
                              p.id,
                            );
                            await _load();
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class SupportHelpScreen extends StatefulWidget {
  const SupportHelpScreen({super.key, required this.app});
  final AppController app;

  @override
  State<SupportHelpScreen> createState() => _SupportHelpScreenState();
}

class _SupportHelpScreenState extends State<SupportHelpScreen> {
  List<ContactChannelItem> _channels = const [];
  List<ContactBranchItem> _branches = const [];
  List<CmsPageItem> _pages = const [];
  final _name = TextEditingController();
  final _contact = TextEditingController();
  final _msg = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _contact.dispose();
    _msg.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final cRes = await widget.app.repository.getContactChannels();
    final bRes = await widget.app.repository.getContactBranches();
    final pRes = await widget.app.repository.getCmsPages();
    if (!mounted) return;
    setState(() {
      if (cRes.isSuccess) _channels = cRes.data ?? const [];
      if (bRes.isSuccess) _branches = bRes.data ?? const [];
      if (pRes.isSuccess) _pages = pRes.data ?? const [];
    });
  }

  Future<void> _openExternal(String? url) async {
    final trimmed = url?.trim() ?? '';
    if (trimmed.isEmpty) return;
    final uri = Uri.tryParse(trimmed);
    if (uri != null &&
        (uri.scheme == 'https' ||
            uri.scheme == 'http' ||
            uri.scheme == 'mailto' ||
            uri.scheme == 'tel')) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.app.isArabic;
    final cfg = widget.app.appSettings;
    final showSupport =
        cfg.showSupportContact &&
        (cfg.supportEmail.trim().isNotEmpty ||
            cfg.supportPhone.trim().isNotEmpty);
    final hasLinks =
        (cfg.privacyUrl?.trim().isNotEmpty ?? false) ||
        (cfg.termsUrl?.trim().isNotEmpty ?? false) ||
        (cfg.playStoreUrl?.trim().isNotEmpty ?? false);

    return Scaffold(
      appBar: AppBar(
        title: Text(isAr ? 'الدعم والأسئلة الشائعة' : 'Support & FAQ'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (showSupport) ...[
            Text(
              isAr ? 'الدعم المباشر' : 'Direct Support',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Card(
              margin: const EdgeInsets.only(bottom: 16),
              child: Column(
                children: [
                  if (cfg.supportPhone.trim().isNotEmpty)
                    ListTile(
                      leading: const Icon(
                        Icons.phone_outlined,
                        color: AppColors.brandBlue,
                      ),
                      title: Text(isAr ? 'هاتف الدعم' : 'Support Phone'),
                      subtitle: Text(
                        cfg.supportPhone.trim(),
                        textDirection: TextDirection.ltr,
                      ),
                      onTap: () =>
                          _openExternal('tel:${cfg.supportPhone.trim()}'),
                    ),
                  if (cfg.supportPhone.trim().isNotEmpty &&
                      cfg.supportEmail.trim().isNotEmpty)
                    const Divider(height: 1),
                  if (cfg.supportEmail.trim().isNotEmpty)
                    ListTile(
                      leading: const Icon(
                        Icons.mail_outline_rounded,
                        color: AppColors.brandBlue,
                      ),
                      title: Text(isAr ? 'بريد الدعم' : 'Support Email'),
                      subtitle: Text(
                        cfg.supportEmail.trim(),
                        textDirection: TextDirection.ltr,
                      ),
                      onTap: () =>
                          _openExternal('mailto:${cfg.supportEmail.trim()}'),
                    ),
                ],
              ),
            ),
          ],
          if (hasLinks) ...[
            Text(
              isAr ? 'روابط مهمة' : 'Important Links',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Card(
              margin: const EdgeInsets.only(bottom: 16),
              child: Column(
                children: [
                  if (cfg.privacyUrl?.trim().isNotEmpty ?? false)
                    ListTile(
                      leading: const Icon(
                        Icons.privacy_tip_outlined,
                        color: AppColors.brandTurquoise,
                      ),
                      title: Text(isAr ? 'سياسة الخصوصية' : 'Privacy Policy'),
                      trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                      onTap: () => _openExternal(cfg.privacyUrl),
                    ),
                  if (cfg.termsUrl?.trim().isNotEmpty ?? false)
                    ListTile(
                      leading: const Icon(
                        Icons.description_outlined,
                        color: AppColors.brandTurquoise,
                      ),
                      title: Text(
                        isAr ? 'الشروط والأحكام' : 'Terms & Conditions',
                      ),
                      trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                      onTap: () => _openExternal(cfg.termsUrl),
                    ),
                  if (cfg.playStoreUrl?.trim().isNotEmpty ?? false)
                    ListTile(
                      leading: const Icon(
                        Icons.shop_outlined,
                        color: AppColors.brandTurquoise,
                      ),
                      title: Text(
                        isAr
                            ? 'تقييم التطبيق على Google Play'
                            : 'Rate on Google Play',
                      ),
                      trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                      onTap: () => _openExternal(cfg.playStoreUrl),
                    ),
                ],
              ),
            ),
          ],
          if (_channels.isNotEmpty) ...[
            Text(
              isAr ? 'قنوات التواصل' : 'Contact Channels',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            const SizedBox(height: 8),
            ..._channels.map(
              (c) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(
                    Icons.support_agent_rounded,
                    color: AppColors.brandBlue,
                  ),
                  title: Text(c.label.isNotEmpty ? c.label : c.type),
                  subtitle: Text(c.value),
                  onTap: () {
                    if (c.value.startsWith('https://')) {
                      launchUrl(
                        Uri.parse(c.value),
                        mode: LaunchMode.externalApplication,
                      );
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (_branches.isNotEmpty) ...[
            Text(
              isAr ? 'الفروع والمكاتب' : 'Branches & Offices',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            const SizedBox(height: 8),
            ..._branches.map(
              (br) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(
                    Icons.location_on_outlined,
                    color: AppColors.brandTurquoise,
                  ),
                  title: Text(
                    br.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    [
                      br.address,
                      br.phone,
                      br.workingHours,
                    ].where((e) => e.isNotEmpty).join('\n'),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (_pages.isNotEmpty) ...[
            Text(
              isAr ? 'المساعدة والسياسات' : 'Help & Policies',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            const SizedBox(height: 8),
            ..._pages.map(
              (p) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ExpansionTile(
                  title: Text(p.title),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(p.content.isNotEmpty ? p.content : p.slug),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          Text(
            isAr ? 'أرسل رسالة للدعم' : 'Send a Message',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _name,
                    decoration: InputDecoration(
                      labelText: isAr ? 'الاسم' : 'Name',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _contact,
                    decoration: InputDecoration(
                      labelText: isAr ? 'البريد أو الهاتف' : 'Email or Phone',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _msg,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: isAr ? 'رسالتك' : 'Message',
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () async {
                      final res = await widget.app.repository
                          .sendContactMessage(
                            name: _name.text,
                            contact: _contact.text,
                            message: _msg.text,
                          );
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            res.isSuccess
                                ? (isAr
                                      ? 'تم إرسال رسالتك بنجاح'
                                      : 'Message sent')
                                : (res.error?.message ?? 'Error'),
                          ),
                        ),
                      );
                    },
                    child: Text(isAr ? 'إرسال' : 'Send'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await widget.app.errorQueue.enqueue(
                        message: _msg.text.trim().isNotEmpty
                            ? _msg.text.trim()
                            : 'User-submitted diagnostic ping',
                        category: 'user_feedback',
                        screen: 'support',
                      );
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            isAr
                                ? 'تم حفظ بلاغك وإرساله تلقائيًا عند توفر الاتصال.'
                                : 'Report queued for automatic delivery.',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.bug_report_outlined),
                    label: Text(
                      isAr ? 'إبلاغ عن مشكلة تقنية' : 'Report Technical Issue',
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
