import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../domain/models/core_models.dart';
import '../state/app_controller.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.app});
  final AppController app;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final res = await widget.app.repository.login(_identifier.text, _password.text);
    if (!mounted) return;
    setState(() => _loading = false);
    res.fold(
      onSuccess: (user) {
        widget.app.onAuthenticated(user);
        final resume = widget.app.consumePendingReturnRoute();
        context.go(resume ?? '/home');
      },
      onFailure: (e) => setState(() => _error = e.message),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.app.isArabic;
    return Scaffold(
      appBar: AppBar(title: Text(isAr ? 'تسجيل الدخول' : 'Sign In')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.app.sessionNotice != null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.warningSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          widget.app.sessionNotice!,
                          style: const TextStyle(color: AppColors.warning),
                        ),
                      ),
                    Text(
                      isAr ? 'أهلًا بك في هيّا نسافر' : 'Welcome back',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isAr
                          ? 'سجّل دخولك لمتابعة حجوزاتك وتذاكرك بسهولة.'
                          : 'Sign in to manage your bookings and e-tickets.',
                      style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _identifier,
                      decoration: InputDecoration(
                        labelText: isAr ? 'البريد الإلكتروني أو اسم المستخدم' : 'Email or Username',
                        prefixIcon: const Icon(Icons.person_outline_rounded),
                      ),
                      validator: (v) =>
                          Validators.validateRequired(v ?? '', isAr, 'البريد الإلكتروني', 'Email'),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _password,
                      obscureText: _obscure,
                      decoration: InputDecoration(
                        labelText: isAr ? 'كلمة المرور' : 'Password',
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                        suffixIcon: IconButton(
                          tooltip: isAr ? 'إظهار أو إخفاء كلمة المرور' : 'Toggle password',
                          icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                          onPressed: () => setState(() => _obscure = !_obscure),
                        ),
                      ),
                      validator: (v) =>
                          Validators.validatePassword(v ?? '', isAr, minLength: 6),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton(
                        onPressed: () => context.push('/forgot-password'),
                        child: Text(isAr ? 'نسيت كلمة المرور؟' : 'Forgot password?'),
                      ),
                    ),
                    if (_error != null) ...[
                      Text(_error!, style: const TextStyle(color: AppColors.error)),
                      const SizedBox(height: 12),
                    ],
                    ElevatedButton(
                      onPressed: _loading ? null : _submit,
                      child: _loading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : Text(isAr ? 'تسجيل الدخول' : 'Sign In'),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => context.push('/otp', extra: const {'purpose': 'login'}),
                      icon: const Icon(Icons.sms_outlined),
                      label: Text(isAr ? 'الدخول برمز التحقق (OTP)' : 'Sign in with OTP'),
                    ),
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: () => context.push('/register'),
                      child: Text(isAr ? 'إنشاء حساب جديد' : 'Create new account'),
                    ),
                    if (widget.app.appSettings.allowGuestBrowsing)
                      TextButton(
                        onPressed: () => context.go('/home'),
                        child: Text(isAr ? 'تصفح الرحلات كزائر' : 'Browse as guest'),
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

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, required this.app});
  final AppController app;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  List<CountryOption> _countries = const [];
  List<CityOption> _cities = const [];
  CountryOption? _country;
  CityOption? _city;
  bool _loading = false;
  int _passwordMinLength = 8;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCountries();
    _loadRegistrationPolicy();
  }

  Future<void> _loadRegistrationPolicy() async {
    final res = await widget.app.repository.getRegistrationSettings();
    if (!mounted || !res.isSuccess || res.data == null) return;
    setState(() => _passwordMinLength = res.data!.passwordMinLength.clamp(6, 32));
  }

  Future<void> _loadCountries() async {
    final res = await widget.app.repository.getCountries();
    if (!mounted) return;
    if (res.isSuccess && (res.data ?? []).isNotEmpty) {
      setState(() {
        _countries = res.data!;
        _country = _countries.first;
      });
      await _loadCities(_country!.id);
    }
  }

  Future<void> _loadCities(String countryId) async {
    final res = await widget.app.repository.getCities(countryId: countryId);
    if (!mounted) return;
    if (res.isSuccess) {
      setState(() {
        _cities = res.data ?? const [];
        _city = _cities.isNotEmpty ? _cities.first : null;
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_password.text != _confirm.text) {
      setState(() => _error = widget.app.isArabic ? 'كلمتا المرور غير متطابقتين.' : 'Passwords do not match.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    final res = await widget.app.repository.register(
      fullName: _name.text,
      email: _email.text,
      phoneCountryCode: _country?.phoneCode.isNotEmpty == true ? _country!.phoneCode : '+967',
      phone: _phone.text,
      countryId: _country?.id ?? '1',
      cityId: _city?.id ?? '1',
      password: _password.text,
    );
    if (!mounted) return;
    setState(() => _loading = false);
    res.fold(
      onSuccess: (user) {
        widget.app.onAuthenticated(user);
        context.go('/home');
      },
      onFailure: (e) => setState(() => _error = e.message),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.app.isArabic;
    return Scaffold(
      appBar: AppBar(title: Text(isAr ? 'إنشاء حساب مسافر' : 'Create Account')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _name,
                  decoration: InputDecoration(labelText: isAr ? 'الاسم الكامل' : 'Full Name'),
                  validator: (v) => Validators.validateRequired(v ?? '', isAr, 'الاسم', 'Name'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(labelText: isAr ? 'البريد الإلكتروني' : 'Email'),
                  validator: (v) => Validators.isValidEmail(v ?? '')
                      ? null
                      : (isAr ? 'أدخل بريدًا إلكترونيًا صحيحًا.' : 'Enter a valid email.'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(labelText: isAr ? 'رقم الهاتف' : 'Phone Number'),
                  validator: (v) => Validators.isValidPhone(v ?? '')
                      ? null
                      : (isAr ? 'أدخل رقم هاتف صحيحًا.' : 'Enter a valid phone number.'),
                ),
                const SizedBox(height: 12),
                if (_countries.isNotEmpty)
                  DropdownButtonFormField<CountryOption>(
                    value: _country,
                    decoration: InputDecoration(labelText: isAr ? 'الدولة' : 'Country'),
                    items: _countries
                        .map((c) => DropdownMenuItem(value: c, child: Text(c.localizedName(isAr))))
                        .toList(),
                    onChanged: (val) {
                      if (val == null) return;
                      setState(() => _country = val);
                      _loadCities(val.id);
                    },
                  ),
                const SizedBox(height: 12),
                if (_cities.isNotEmpty)
                  DropdownButtonFormField<CityOption>(
                    value: _city,
                    decoration: InputDecoration(labelText: isAr ? 'المدينة' : 'City'),
                    items: _cities
                        .map((c) => DropdownMenuItem(value: c, child: Text(c.localizedName(isAr))))
                        .toList(),
                    onChanged: (val) => setState(() => _city = val),
                  ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _password,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: isAr
                        ? 'كلمة المرور ($_passwordMinLength أحرف على الأقل)'
                        : 'Password (min $_passwordMinLength chars)',
                  ),
                  validator: (v) =>
                      Validators.validatePassword(v ?? '', isAr, minLength: _passwordMinLength),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _confirm,
                  obscureText: true,
                  decoration: InputDecoration(labelText: isAr ? 'تأكيد كلمة المرور' : 'Confirm Password'),
                ),
                const SizedBox(height: 14),
                if (_error != null) ...[
                  Text(_error!, style: const TextStyle(color: AppColors.error)),
                  const SizedBox(height: 10),
                ],
                ElevatedButton(
                  onPressed: _loading ? null : _submit,
                  child: Text(isAr ? 'إنشاء الحساب' : 'Create Account'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, required this.app});
  final AppController app;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _identifier = TextEditingController();
  bool _loading = false;
  String? _message;

  @override
  void dispose() {
    _identifier.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() {
      _loading = true;
      _message = null;
    });
    final res = await widget.app.repository.requestOtp(
      route: 'auth/otp/password-reset/request',
      body: {'identifier': _identifier.text.trim()},
      purpose: 'password_recovery',
    );
    if (!mounted) return;
    setState(() => _loading = false);
    res.fold(
      onSuccess: (challenge) => context.push(
        '/otp',
        extra: {'purpose': 'password_recovery', 'challengeId': challenge.challengeId},
      ),
      onFailure: (e) => setState(() => _message = e.message),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.app.isArabic;
    return Scaffold(
      appBar: AppBar(title: Text(isAr ? 'استعادة كلمة المرور' : 'Forgot Password')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isAr
                  ? 'أدخل بريدك الإلكتروني أو رقم هاتفك لإرسال رمز التحقق.'
                  : 'Enter your email or phone number to receive a recovery code.',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _identifier,
              decoration: InputDecoration(
                labelText: isAr ? 'البريد الإلكتروني أو رقم الهاتف' : 'Email or Phone',
              ),
            ),
            if (_message != null) ...[
              const SizedBox(height: 12),
              Text(_message!, style: const TextStyle(color: AppColors.error)),
            ],
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: _loading ? null : _send,
              child: Text(isAr ? 'إرسال رمز الاستعادة' : 'Send Code'),
            ),
          ],
        ),
      ),
    );
  }
}

class OtpVerificationScreen extends StatefulWidget {
  const OtpVerificationScreen({
    super.key,
    required this.app,
    this.challengeId = '',
    this.purpose = 'login',
  });

  final AppController app;
  final String challengeId;
  final String purpose;

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  final _code = TextEditingController();
  final _identifier = TextEditingController();
  List<String> _channels = const [];
  String? _selectedChannel;
  late String _activeChallengeId = widget.challengeId;
  bool _loading = false;
  bool _resending = false;
  int _cooldownSeconds = 0;
  Timer? _timer;
  String? _error;
  String? _info;

  @override
  void initState() {
    super.initState();
    _loadChannels();
    if (_activeChallengeId.isNotEmpty) _startCooldown();
  }

  Future<void> _loadChannels() async {
    final res = await widget.app.repository.getOtpChannels();
    if (!mounted || !res.isSuccess) return;
    final list = res.data ?? const [];
    setState(() {
      _channels = list;
      _selectedChannel = list.isNotEmpty ? list.first : null;
    });
  }

  void _startCooldown([int seconds = 60]) {
    _timer?.cancel();
    setState(() => _cooldownSeconds = seconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_cooldownSeconds <= 1) {
        t.cancel();
        setState(() => _cooldownSeconds = 0);
      } else {
        setState(() => _cooldownSeconds--);
      }
    });
  }

  Future<void> _requestInitialChallenge() async {
    final id = _identifier.text.trim();
    if (id.isEmpty) {
      setState(() => _error =
          widget.app.isArabic ? 'أدخل البريد أو رقم الهاتف.' : 'Enter your email or phone.');
      return;
    }
    setState(() {
      _resending = true;
      _error = null;
      _info = null;
    });
    final res = await widget.app.repository.requestOtp(
      route: 'auth/otp/login/request',
      body: {
        'identifier': id,
        if (_selectedChannel != null && _selectedChannel!.isNotEmpty) 'channel': _selectedChannel,
      },
      purpose: widget.purpose,
    );
    if (!mounted) return;
    setState(() => _resending = false);
    res.fold(
      onSuccess: (challenge) {
        setState(() {
          _activeChallengeId = challenge.challengeId;
          _info = widget.app.isArabic ? 'تم إرسال رمز التحقق.' : 'Verification code sent.';
        });
        _startCooldown();
      },
      onFailure: (e) => setState(() => _error = e.message),
    );
  }

  Future<void> _resend() async {
    if (_activeChallengeId.isEmpty) {
      await _requestInitialChallenge();
      return;
    }
    setState(() {
      _resending = true;
      _error = null;
      _info = null;
    });
    final res = await widget.app.repository.resendOtp(
      _activeChallengeId,
      channel: _selectedChannel,
    );
    if (!mounted) return;
    setState(() => _resending = false);
    res.fold(
      onSuccess: (challenge) {
        if (challenge.challengeId.isNotEmpty) {
          _activeChallengeId = challenge.challengeId;
        }
        setState(() => _info =
            widget.app.isArabic ? 'أُعيد إرسال رمز التحقق.' : 'Verification code resent.');
        _startCooldown();
      },
      onFailure: (e) => setState(() => _error = e.message),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    _identifier.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (_activeChallengeId.isEmpty) {
      setState(() => _error =
          widget.app.isArabic ? 'اطلب رمز التحقق أولًا.' : 'Please request a code first.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    final res = await widget.app.repository.verifyOtp(
      challengeId: _activeChallengeId,
      code: _code.text,
    );
    if (!mounted) return;
    setState(() => _loading = false);
    res.fold(
      onSuccess: (data) {
        if (widget.purpose == 'password_recovery') {
          context.push('/reset-password', extra: _activeChallengeId);
        } else {
          final userMap = data['user'];
          if (userMap is Map<String, dynamic>) {
            widget.app.onAuthenticated(UserProfile.fromJson(userMap));
          }
          context.go('/home');
        }
      },
      onFailure: (e) => setState(() => _error = e.message),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.app.isArabic;
    return Scaffold(
      appBar: AppBar(title: Text(isAr ? 'التحقق برمز OTP' : 'OTP Verification')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isAr ? 'أدخل رمز التحقق المرسل إليك.' : 'Enter the verification code sent to you.',
            ),
            if (_channels.isNotEmpty) ...[
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: _selectedChannel,
                decoration: InputDecoration(
                  labelText: isAr ? 'قناة الإرسال' : 'Delivery Channel',
                ),
                items: _channels
                    .map((ch) => DropdownMenuItem(value: ch, child: Text(ch)))
                    .toList(),
                onChanged: (v) => setState(() => _selectedChannel = v),
              ),
            ],
            if (_activeChallengeId.isEmpty) ...[
              const SizedBox(height: 14),
              TextField(
                controller: _identifier,
                decoration: InputDecoration(
                  labelText: isAr ? 'البريد الإلكتروني أو رقم الهاتف' : 'Email or Phone',
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _resending ? null : _requestInitialChallenge,
                icon: const Icon(Icons.send_rounded),
                label: Text(isAr ? 'إرسال رمز التحقق' : 'Send Code'),
              ),
            ],
            const SizedBox(height: 16),
            TextField(
              controller: _code,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: isAr ? 'رمز التحقق' : 'Verification Code'),
            ),
            if (_info != null) ...[
              const SizedBox(height: 10),
              Text(_info!, style: const TextStyle(color: AppColors.success)),
            ],
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: const TextStyle(color: AppColors.error)),
            ],
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: _loading ? null : _verify,
              child: Text(isAr ? 'تحقق' : 'Verify'),
            ),
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: (_resending || _cooldownSeconds > 0) ? null : _resend,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(
                _cooldownSeconds > 0
                    ? (isAr
                        ? 'إعادة الإرسال بعد $_cooldownSeconds ث'
                        : 'Resend in ${_cooldownSeconds}s')
                    : (isAr ? 'إعادة إرسال الرمز' : 'Resend Code'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key, required this.app, required this.challengeId});
  final AppController app;
  final String challengeId;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _pass = TextEditingController();
  bool _loading = false;
  int _passwordMinLength = 8;
  String? _status;

  @override
  void initState() {
    super.initState();
    _loadPolicy();
  }

  Future<void> _loadPolicy() async {
    final res = await widget.app.repository.getRegistrationSettings();
    if (!mounted || !res.isSuccess || res.data == null) return;
    setState(() => _passwordMinLength = res.data!.passwordMinLength.clamp(6, 32));
  }

  @override
  void dispose() {
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _status = null;
    });
    final res = await widget.app.repository.resetPassword(
      challengeId: widget.challengeId,
      newPassword: _pass.text,
    );
    if (!mounted) return;
    setState(() => _loading = false);
    res.fold(
      onSuccess: (_) => context.go('/login'),
      onFailure: (e) => setState(() => _status = e.message),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.app.isArabic;
    return Scaffold(
      appBar: AppBar(title: Text(isAr ? 'إعادة تعيين كلمة المرور' : 'Reset Password')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _pass,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: isAr
                      ? 'كلمة المرور الجديدة ($_passwordMinLength أحرف على الأقل)'
                      : 'New Password (min $_passwordMinLength chars)',
                ),
                validator: (v) =>
                    Validators.validatePassword(v ?? '', isAr, minLength: _passwordMinLength),
              ),
              if (_status != null) ...[
                const SizedBox(height: 10),
                Text(_status!, style: const TextStyle(color: AppColors.error)),
              ],
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: _loading ? null : _submit,
                child: Text(isAr ? 'حفظ كلمة المرور' : 'Save Password'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
