import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/auth/google_id_token_provider.dart';
import '../../core/network/api_error.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../data/repositories/hayya_repository.dart';
import '../../domain/models/config_models.dart';
import '../../domain/models/core_models.dart';
import '../state/app_controller.dart';
import '../widgets/auth_widgets.dart';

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

  LoginMethodsConfig _methods = const LoginMethodsConfig();
  GoogleAuthConfig _googleConfig = const GoogleAuthConfig();
  bool _obscure = true;
  bool _loading = false;
  bool _googleLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAuthConfig();
  }

  Future<void> _loadAuthConfig() async {
    final results = await Future.wait([
      widget.app.repository.getLoginMethods(),
      widget.app.repository.getGoogleAuthSettings(),
    ]);
    if (!mounted) return;
    final methodsRes = results[0] as ApiResult<LoginMethodsConfig>;
    final googleRes = results[1] as ApiResult<GoogleAuthConfig>;
    setState(() {
      if (methodsRes.isSuccess && methodsRes.data != null) {
        _methods = methodsRes.data!;
      }
      if (googleRes.isSuccess && googleRes.data != null) {
        _googleConfig = googleRes.data!;
      }
    });
  }

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  bool get _showGoogleButton => _googleConfig.isAvailableInApp(_methods);

  String _identifierLabel(bool isAr) {
    if (_methods.emailEnabled && _methods.phoneEnabled) {
      return isAr
          ? 'البريد الإلكتروني أو اسم المستخدم أو رقم الجوال'
          : 'Email, Username, or Phone';
    }
    if (_methods.phoneEnabled && !_methods.emailEnabled) {
      return isAr ? 'رقم الجوال' : 'Phone Number';
    }
    return isAr ? 'البريد الإلكتروني أو اسم المستخدم' : 'Email or Username';
  }

  TextInputType _identifierKeyboard() {
    if (_methods.phoneEnabled && !_methods.emailEnabled) {
      return TextInputType.phone;
    }
    return TextInputType.emailAddress;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final rawId = _identifier.text.trim();
    final isPhoneOnly = _methods.phoneEnabled && !_methods.emailEnabled;
    final normalizedId = isPhoneOnly
        ? Validators.normalizeE164Phone(rawId)
        : rawId;
    final res = await widget.app.repository.login(
      normalizedId,
      _password.text,
      otpMode: true,
    );
    if (!mounted) return;
    setState(() => _loading = false);
    _handleLoginResult(res);
  }

  Future<void> _signInWithGoogle() async {
    setState(() {
      _googleLoading = true;
      _error = null;
    });
    final tokenRes = await GoogleIdTokenProvider.requestIdToken(
      _googleConfig,
      isArabic: widget.app.isArabic,
    );
    if (!mounted) return;
    if (tokenRes.isFailure) {
      setState(() {
        _googleLoading = false;
        _error = Validators.formatAuthErrorMessage(
          tokenRes.error!,
          widget.app.isArabic,
        );
      });
      return;
    }
    final res = await widget.app.repository.loginWithGoogle(
      idToken: tokenRes.data!,
      channel: 'app',
    );
    if (!mounted) return;
    setState(() => _googleLoading = false);
    _handleLoginResult(res);
  }

  void _handleLoginResult(ApiResult<LoginOutcome> res) {
    res.fold(
      onSuccess: (LoginOutcome outcome) {
        if (outcome.requiresOtp && outcome.challenge != null) {
          context.push(
            '/otp',
            extra: {
              'purpose': 'login',
              'challengeId': outcome.challenge!.challengeId,
              'challenge': outcome.challenge!,
            },
          );
          return;
        }
        if (outcome.user != null) {
          widget.app.onAuthenticated(outcome.user!);
          final resume = widget.app.consumePendingReturnRoute();
          context.go(resume ?? '/home');
        }
      },
      onFailure: (e) => setState(
        () =>
            _error = Validators.formatAuthErrorMessage(e, widget.app.isArabic),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.app.isArabic;
    final showPasswordForm = _methods.emailEnabled || _methods.phoneEnabled;
    final googleFirst = _methods.defaultMethod == 'google' && _showGoogleButton;

    final googleWidget = _showGoogleButton
        ? Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: GoogleContinueButton(
              key: const ValueKey('login_google_button'),
              label: _googleConfig.localizedButtonText(isAr),
              loading: _googleLoading,
              onPressed: (_loading || _googleLoading)
                  ? null
                  : _signInWithGoogle,
            ),
          )
        : const SizedBox.shrink();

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
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isAr
                          ? 'سجّل دخولك لمتابعة حجوزاتك وتذاكرك بسهولة.'
                          : 'Sign in to manage your bookings and e-tickets.',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (googleFirst) googleWidget,
                    if (showPasswordForm) ...[
                      TextFormField(
                        key: const ValueKey('login_identifier_field'),
                        controller: _identifier,
                        keyboardType: _identifierKeyboard(),
                        decoration: InputDecoration(
                          labelText: _identifierLabel(isAr),
                          prefixIcon: Icon(
                            _methods.phoneEnabled && !_methods.emailEnabled
                                ? Icons.phone_outlined
                                : Icons.person_outline_rounded,
                          ),
                        ),
                        validator: (v) => Validators.validateRequired(
                          v ?? '',
                          isAr,
                          _identifierLabel(true),
                          _identifierLabel(false),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        key: const ValueKey('login_password_field'),
                        controller: _password,
                        obscureText: _obscure,
                        decoration: InputDecoration(
                          labelText: isAr ? 'كلمة المرور' : 'Password',
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                          suffixIcon: IconButton(
                            tooltip: isAr
                                ? 'إظهار أو إخفاء كلمة المرور'
                                : 'Toggle password',
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                          ),
                        ),
                        validator: (v) => Validators.validatePassword(
                          v ?? '',
                          isAr,
                          minLength: 6,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton(
                          onPressed: () => context.push('/forgot-password'),
                          child: Text(
                            isAr ? 'نسيت كلمة المرور؟' : 'Forgot password?',
                          ),
                        ),
                      ),
                    ],
                    if (_error != null) ...[
                      Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.errorSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _error!,
                          style: const TextStyle(color: AppColors.error),
                        ),
                      ),
                    ],
                    if (showPasswordForm)
                      ElevatedButton(
                        key: const ValueKey('login_submit_button'),
                        onPressed: (_loading || _googleLoading)
                            ? null
                            : _submit,
                        child: _loading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(isAr ? 'تسجيل الدخول' : 'Sign In'),
                      ),
                    if (!googleFirst && _showGoogleButton) ...[
                      const SizedBox(height: 12),
                      googleWidget,
                    ],
                    if (showPasswordForm) ...[
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () => context.push(
                          '/otp',
                          extra: const {'purpose': 'login'},
                        ),
                        icon: const Icon(Icons.sms_outlined),
                        label: Text(
                          isAr
                              ? 'الدخول برمز التحقق (OTP)'
                              : 'Sign in with OTP',
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    TextButton(
                      key: const ValueKey('login_go_register_button'),
                      onPressed: () => context.push('/register'),
                      child: Text(
                        isAr ? 'إنشاء حساب جديد' : 'Create new account',
                      ),
                    ),
                    if (widget.app.appSettings.allowGuestBrowsing)
                      TextButton(
                        onPressed: () => context.go('/home'),
                        child: Text(
                          isAr ? 'تصفح الرحلات كزائر' : 'Browse as guest',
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

enum _RegisterStep { method, identity, otp, complete }

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, required this.app});
  final AppController app;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _identityFormKey = GlobalKey<FormState>();
  final _completeFormKey = GlobalKey<FormState>();

  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _complementPhoneCtrl = TextEditingController();
  final _otpCodeCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  _RegisterStep _step = _RegisterStep.method;
  String _selectedMethod = 'email'; // 'email' | 'phone' | 'google'
  String _verifiedIdentity = '';
  String _googlePictureUrl = '';
  String? _avatarPath;
  String? _avatarName;
  bool _otpSkippedDisabled = false;

  LoginMethodsConfig _methods = const LoginMethodsConfig();
  GoogleAuthConfig _googleConfig = const GoogleAuthConfig();
  RegistrationSettings _regSettings = const RegistrationSettings();
  OtpPublicSettings _otpSettings = const OtpPublicSettings();
  List<PhoneCountryOption> _phoneCountries = const [kDefaultPhoneCountry];
  String _dialCode = '+967';
  String _complementDialCode = '+967';

  List<OtpChannelOption> _channelOptions = const [];
  String? _selectedChannel;
  String _challengeId = '';
  String _maskedDestination = '';
  int _resendCooldown = 0;
  int _expirySeconds = 0;
  Timer? _countdownTimer;

  List<CountryOption> _countries = const [];
  List<CityOption> _cities = const [];
  CountryOption? _country;
  CityOption? _city;

  bool _initializing = true;
  bool _loading = false;
  bool _googleLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _showSignInAction = false;
  String? _error;
  String? _info;

  @override
  void initState() {
    super.initState();
    _bootstrapRegistrationData();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _complementPhoneCtrl.dispose();
    _otpCodeCtrl.dispose();
    _nameCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _bootstrapRegistrationData() async {
    final results = await Future.wait([
      widget.app.repository.getLoginMethods(),
      widget.app.repository.getGoogleAuthSettings(),
      widget.app.repository.getRegistrationSettings(),
      widget.app.repository.getPhoneCountries(),
      widget.app.repository.getOtpChannelsBundle(),
      widget.app.repository.getCountries(),
    ]);
    if (!mounted) return;

    final methodsRes = results[0] as ApiResult<LoginMethodsConfig>;
    final googleRes = results[1] as ApiResult<GoogleAuthConfig>;
    final regRes = results[2] as ApiResult<RegistrationSettings>;
    final phoneCountriesRes = results[3] as ApiResult<List<PhoneCountryOption>>;
    final otpRes = results[4] as ApiResult<OtpChannelsBundle>;
    final countriesRes = results[5] as ApiResult<List<CountryOption>>;
    String? initialCountryId;

    setState(() {
      _initializing = false;
      if (methodsRes.isSuccess && methodsRes.data != null) {
        _methods = methodsRes.data!;
      }
      if (googleRes.isSuccess && googleRes.data != null) {
        _googleConfig = googleRes.data!;
      }
      if (regRes.isSuccess && regRes.data != null) {
        _regSettings = regRes.data!;
      }
      if (phoneCountriesRes.isSuccess && phoneCountriesRes.data != null) {
        final list = phoneCountriesRes.data!;
        if (list.isNotEmpty) {
          _phoneCountries = list;
          _dialCode = list.any((c) => c.code == '+967')
              ? '+967'
              : list.first.code;
          _complementDialCode = _dialCode;
        }
      }
      if (otpRes.isSuccess && otpRes.data != null) {
        final bundle = otpRes.data!;
        _otpSettings = bundle.settings;
        _channelOptions = bundle.channels;
      }
      if (countriesRes.isSuccess && countriesRes.data != null) {
        final list = countriesRes.data!;
        if (list.isNotEmpty) {
          _countries = list;
          _country = list.first;
          initialCountryId = _country!.id;
        }
      }
    });

    if (initialCountryId != null) {
      unawaited(_loadCities(initialCountryId!));
    }
  }

  Future<void> _refreshAvailability() async {
    final results = await Future.wait([
      widget.app.repository.getLoginMethods(),
      widget.app.repository.getGoogleAuthSettings(),
    ]);
    if (!mounted) return;
    final methodsRes = results[0] as ApiResult<LoginMethodsConfig>;
    final googleRes = results[1] as ApiResult<GoogleAuthConfig>;
    setState(() {
      if (methodsRes.isSuccess && methodsRes.data != null)
        _methods = methodsRes.data!;
      if (googleRes.isSuccess && googleRes.data != null)
        _googleConfig = googleRes.data!;
    });
  }

  Future<void> _loadCities(String countryId) async {
    final res = await widget.app.repository.getCities(countryId: countryId);
    if (!mounted || !res.isSuccess) return;
    setState(() {
      _cities = res.data ?? const [];
      _city = _cities.isNotEmpty ? _cities.first : null;
    });
  }

  Future<void> _pickAvatar() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1024,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _avatarPath = picked.path;
      _avatarName = picked.name;
    });
  }

  void _startTimers({int resendSeconds = 60, String? expiresAt}) {
    _countdownTimer?.cancel();
    final expiryDt = parseServerExpiry(expiresAt);
    final now = DateTime.now();
    final initialExpiry = expiryDt != null
        ? expiryDt.difference(now).inSeconds.clamp(0, 3600)
        : (_otpSettings.ttlMinutes * 60);
    setState(() {
      _resendCooldown = resendSeconds.clamp(0, 600);
      _expirySeconds = initialExpiry;
    });
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_resendCooldown <= 0 && _expirySeconds <= 0) {
        t.cancel();
        return;
      }
      setState(() {
        if (_resendCooldown > 0) _resendCooldown--;
        if (_expirySeconds > 0) _expirySeconds--;
      });
    });
  }

  List<OtpChannelOption> _channelsForMethod(String method) {
    final allowed = method == 'phone'
        ? const {'whatsapp', 'sms'}
        : const {'email'};
    final filtered = _channelOptions
        .where((o) => allowed.contains(o.channel))
        .toList();
    if (filtered.isNotEmpty) return filtered;
    if (method == 'phone') {
      return [
        if (_otpSettings.channels['whatsapp'] == true)
          const OtpChannelOption(channel: 'whatsapp', label: 'واتساب'),
        if (_otpSettings.channels['sms'] == true)
          const OtpChannelOption(channel: 'sms', label: 'رسالة نصية (SMS)'),
      ];
    }
    return const [
      OtpChannelOption(channel: 'email', label: 'البريد الإلكتروني'),
    ];
  }

  void _selectMethod(String method) {
    if (method == 'google') {
      _continueWithGoogle();
      return;
    }
    final opts = _channelsForMethod(method);
    setState(() {
      _selectedMethod = method;
      _selectedChannel = opts.isNotEmpty ? opts.first.channel : null;
      _error = null;
      _info = null;
      _showSignInAction = false;
      _otpSkippedDisabled = false;
      _googlePictureUrl = '';
      _step = _RegisterStep.identity;
    });
  }

  Future<void> _continueWithGoogle() async {
    setState(() {
      _googleLoading = true;
      _error = null;
      _showSignInAction = false;
    });
    final tokenRes = await GoogleIdTokenProvider.requestIdToken(
      _googleConfig,
      isArabic: widget.app.isArabic,
    );
    if (!mounted) return;
    if (tokenRes.isFailure) {
      setState(() {
        _googleLoading = false;
        _error = Validators.formatAuthErrorMessage(
          tokenRes.error!,
          widget.app.isArabic,
        );
      });
      return;
    }
    final res = await widget.app.repository.startGoogleRegistration(
      idToken: tokenRes.data!,
      channel: 'app',
    );
    if (!mounted) return;
    setState(() => _googleLoading = false);
    res.fold(
      onSuccess: (outcome) {
        if (outcome.needsCompletion) {
          // Case 1: Brand-new Google identity -> complete unified profile screen (no silent signup).
          setState(() {
            _selectedMethod = 'google';
            _verifiedIdentity = outcome.email;
            _googlePictureUrl = outcome.pictureUrl;
            _otpSkippedDisabled = false;
            if (outcome.fullName.isNotEmpty && _nameCtrl.text.trim().isEmpty) {
              _nameCtrl.text = outcome.fullName;
            }
            _error = null;
            _info = null;
            _showSignInAction = false;
            _step = _RegisterStep.complete;
          });
          return;
        }
        // Case 2: Already linked by permanent Google `sub`.
        if (outcome.requiresOtp && outcome.challenge != null) {
          context.push(
            '/otp',
            extra: {
              'purpose': 'login',
              'challengeId': outcome.challenge!.challengeId,
              'challenge': outcome.challenge!,
            },
          );
          return;
        }
        if (outcome.user != null) {
          widget.app.onAuthenticated(outcome.user!);
          context.go('/home');
        }
      },
      onFailure: (e) {
        final code = e.code.toUpperCase();
        if (code == 'GOOGLE_REGISTRATION_DISABLED' ||
            code == 'GOOGLE_DISABLED') {
          unawaited(_refreshAvailability());
        }
        setState(() {
          // Case 3: Email already exists -> prompt user to sign in and link from Security settings.
          _showSignInAction =
              code == 'GOOGLE_EMAIL_EXISTS_SIGN_IN_TO_LINK' ||
              code == 'DUPLICATE_EMAIL' ||
              code == 'DUPLICATE_ACCOUNT';
          _error = Validators.formatAuthErrorMessage(e, widget.app.isArabic);
        });
      },
    );
  }

  Future<void> _submitIdentity() async {
    if (!_identityFormKey.currentState!.validate()) return;
    final isPhone = _selectedMethod == 'phone';
    final normalizedIdentity = isPhone
        ? Validators.normalizeE164Phone(_phoneCtrl.text, countryCode: _dialCode)
        : _emailCtrl.text.trim();

    if (isPhone && !Validators.isValidPhone(normalizedIdentity)) {
      setState(
        () => _error = widget.app.isArabic
            ? 'تحقق من صحة رقم الهاتف ورمز الدولة.'
            : 'Please check your phone number and country code.',
      );
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _info = null;
      _showSignInAction = false;
    });

    final res = await widget.app.repository.startRegistrationIdentity(
      method: _selectedMethod,
      email: isPhone ? null : normalizedIdentity,
      phone: isPhone ? normalizedIdentity : null,
      channel: _selectedChannel,
    );
    if (!mounted) return;
    setState(() => _loading = false);

    res.fold(
      onSuccess: (challenge) {
        setState(() {
          _verifiedIdentity = normalizedIdentity;
          _challengeId = challenge.challengeId;
          _maskedDestination = challenge.maskedDestination;
          _selectedChannel = challenge.channel;
          if (challenge.channelOptions.isNotEmpty) {
            _channelOptions = challenge.channelOptions;
          }
          _otpCodeCtrl.clear();
          _otpSkippedDisabled = false;
          _step = _RegisterStep.otp;
        });
        _startTimers(
          resendSeconds: challenge.resendAfterSeconds,
          expiresAt: challenge.expiresAt,
        );
      },
      onFailure: (e) {
        final code = e.code.toUpperCase();
        if (code == 'OTP_DISABLED') {
          setState(() {
            _verifiedIdentity = normalizedIdentity;
            _otpSkippedDisabled = true;
            _error = null;
            _step = _RegisterStep.complete;
          });
          return;
        }
        if (code == 'METHOD_REGISTRATION_DISABLED') {
          unawaited(_refreshAvailability());
          setState(() {
            _step = _RegisterStep.method;
            _error = Validators.formatAuthErrorMessage(e, widget.app.isArabic);
          });
          return;
        }
        setState(() {
          _showSignInAction =
              code == 'DUPLICATE_ACCOUNT' ||
              code == 'DUPLICATE_EMAIL' ||
              code == 'DUPLICATE_PHONE';
          _error = Validators.formatAuthErrorMessage(e, widget.app.isArabic);
        });
      },
    );
  }

  Future<void> _resendOtp() async {
    if (_challengeId.isEmpty || _resendCooldown > 0) return;
    setState(() {
      _loading = true;
      _error = null;
      _info = null;
    });
    final res = await widget.app.repository.resendOtp(
      _challengeId,
      channel: _selectedChannel,
    );
    if (!mounted) return;
    setState(() => _loading = false);
    res.fold(
      onSuccess: (challenge) {
        if (challenge.challengeId.isNotEmpty) {
          _challengeId = challenge.challengeId;
        }
        setState(() {
          _selectedChannel = challenge.channel.isNotEmpty
              ? challenge.channel
              : _selectedChannel;
          _info = widget.app.isArabic
              ? 'أُعيد إرسال رمز التحقق بنجاح.'
              : 'Verification code resent.';
        });
        _startTimers(
          resendSeconds: challenge.resendAfterSeconds,
          expiresAt: challenge.expiresAt,
        );
      },
      onFailure: (e) {
        final retryAfter = int.tryParse(
          (e.details['retry_after'] ?? '').toString(),
        );
        if (e.code.toUpperCase() == 'OTP_RESEND_WAIT' &&
            retryAfter != null &&
            retryAfter > 0) {
          _startTimers(resendSeconds: retryAfter);
        }
        setState(
          () => _error = Validators.formatAuthErrorMessage(
            e,
            widget.app.isArabic,
          ),
        );
      },
    );
  }

  Future<void> _verifyIdentityOtp() async {
    if (_loading) return;
    final code = _otpCodeCtrl.text.trim();
    if (code.length < _otpSettings.codeLength) {
      setState(
        () => _error = widget.app.isArabic
            ? 'أدخل رمز التحقق المكوّن من ${_otpSettings.codeLength} أرقام.'
            : 'Enter the ${_otpSettings.codeLength}-digit verification code.',
      );
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _info = null;
    });
    final res = await widget.app.repository.verifyOtp(
      challengeId: _challengeId,
      code: code,
    );
    if (!mounted) return;
    setState(() => _loading = false);
    res.fold(
      onSuccess: (_) {
        _countdownTimer?.cancel();
        setState(() {
          _error = null;
          _step = _RegisterStep.complete;
        });
      },
      onFailure: (e) => setState(
        () =>
            _error = Validators.formatAuthErrorMessage(e, widget.app.isArabic),
      ),
    );
  }

  Future<void> _completeRegistration() async {
    if (!_completeFormKey.currentState!.validate()) return;
    if (_passwordCtrl.text != _confirmCtrl.text) {
      setState(
        () => _error = widget.app.isArabic
            ? 'كلمتا المرور غير متطابقتين.'
            : 'Passwords do not match.',
      );
      return;
    }

    final isPhone = _selectedMethod == 'phone';
    final isGoogle = _selectedMethod == 'google';
    // STRICT RULE: on phone registration path, NEVER show/validate email and ALWAYS send "".
    final emailToSend = isPhone ? '' : _verifiedIdentity;
    final phoneToSend = isPhone
        ? _verifiedIdentity
        : (_complementPhoneCtrl.text.trim().isEmpty
              ? ''
              : Validators.normalizeE164Phone(
                  _complementPhoneCtrl.text,
                  countryCode: _complementDialCode,
                ));

    setState(() {
      _loading = true;
      _error = null;
      _showSignInAction = false;
    });

    final res = await widget.app.repository.completeRegistration(
      fullName: _nameCtrl.text,
      email: emailToSend,
      phone: phoneToSend,
      password: _passwordCtrl.text,
      passwordConfirmation: _confirmCtrl.text,
      method: _selectedMethod,
      countryId: _country?.id,
      cityId: _city?.id,
    );
    if (!mounted) return;

    if (res.isFailure) {
      setState(() => _loading = false);
      final e = res.error!;
      final code = e.code.toUpperCase();
      if (code == 'METHOD_REGISTRATION_DISABLED' ||
          code == 'GOOGLE_REGISTRATION_DISABLED') {
        unawaited(_refreshAvailability());
        setState(() {
          _step = _RegisterStep.method;
          _error = Validators.formatAuthErrorMessage(e, widget.app.isArabic);
        });
        return;
      }
      if (code == 'REGISTRATION_VERIFICATION_REQUIRED' ||
          code == 'REGISTRATION_VERIFICATION_MISMATCH') {
        setState(() {
          _step = isGoogle ? _RegisterStep.method : _RegisterStep.identity;
          _error = Validators.formatAuthErrorMessage(e, widget.app.isArabic);
        });
        return;
      }
      setState(() {
        _showSignInAction =
            code == 'DUPLICATE_ACCOUNT' ||
            code == 'DUPLICATE_EMAIL' ||
            code == 'DUPLICATE_PHONE' ||
            code == 'GOOGLE_ALREADY_LINKED';
        _error = Validators.formatAuthErrorMessage(e, widget.app.isArabic);
      });
      return;
    }

    var createdUser = res.data!;
    // Optional avatar upload right after account creation (never blocks navigation if upload fails).
    if (_avatarPath != null && _avatarName != null) {
      final avatarRes = await widget.app.repository.uploadProfileImage(
        _avatarPath!,
        _avatarName!,
      );
      if (avatarRes.isSuccess && avatarRes.data != null) {
        createdUser = avatarRes.data!;
      }
    }

    if (!mounted) return;
    setState(() => _loading = false);
    widget.app.onAuthenticated(createdUser);
    context.go('/home');
  }

  void _handleBack() {
    setState(() {
      _error = null;
      _info = null;
      _showSignInAction = false;
      switch (_step) {
        case _RegisterStep.method:
          context.pop();
        case _RegisterStep.identity:
          _step = _RegisterStep.method;
        case _RegisterStep.otp:
          _countdownTimer?.cancel();
          _step = _RegisterStep.identity;
        case _RegisterStep.complete:
          _step = _selectedMethod == 'google'
              ? _RegisterStep.method
              : _RegisterStep.identity;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.app.isArabic;
    final stepNumber = _step == _RegisterStep.method
        ? 1
        : (_step == _RegisterStep.complete ? 3 : 2);

    return PopScope(
      canPop: _step == _RegisterStep.method,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: isAr ? 'رجوع' : 'Back',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: _handleBack,
          ),
          title: Text(isAr ? 'إنشاء حساب جديد' : 'Create Account'),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: _initializing
                  ? const Center(child: CircularProgressIndicator())
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _WizardProgressBar(
                            step: stepNumber,
                            total: 3,
                            isArabic: isAr,
                          ),
                          const SizedBox(height: 18),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 240),
                            switchInCurve: Curves.easeOutCubic,
                            switchOutCurve: Curves.easeInCubic,
                            transitionBuilder: (child, anim) => FadeTransition(
                              opacity: anim,
                              child: SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(0.03, 0),
                                  end: Offset.zero,
                                ).animate(anim),
                                child: child,
                              ),
                            ),
                            child: KeyedSubtree(
                              key: ValueKey(_step),
                              child: switch (_step) {
                                _RegisterStep.method => _buildMethodStep(isAr),
                                _RegisterStep.identity => _buildIdentityStep(
                                  isAr,
                                ),
                                _RegisterStep.otp => _buildOtpStep(isAr),
                                _RegisterStep.complete => _buildCompleteStep(
                                  isAr,
                                ),
                              },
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

  Widget _buildMethodStep(bool isAr) {
    final showGoogle = _googleConfig.isAvailableForRegistration(_methods);
    final showEmail = _methods.emailRegisterEnabled;
    final showPhone = _methods.phoneRegisterEnabled;
    final enabledMethods = _methods.orderedRegisterMethods.where((m) {
      if (m == 'google') return showGoogle;
      if (m == 'email') return showEmail;
      if (m == 'phone') return showPhone;
      return false;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          isAr ? 'إنشاء حساب جديد' : 'Create a New Account',
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          isAr
              ? 'اختر الطريقة المناسبة لإنشاء حسابك في هيا نسافر.'
              : 'Choose the best way to create your Hayya Nsaffer account.',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 20),
        if (enabledMethods.isEmpty)
          _buildAllDisabledCard(isAr)
        else ...[
          for (final m in enabledMethods) ...[
            if (m == 'google') ...[
              GoogleContinueButton(
                key: const ValueKey('register_method_google'),
                label: isAr
                    ? 'المتابعة باستخدام Google'
                    : _googleConfig.localizedButtonText(false),
                loading: _googleLoading,
                onPressed: _googleLoading
                    ? null
                    : () => _selectMethod('google'),
              ),
              const SizedBox(height: 12),
            ] else if (m == 'email') ...[
              _MethodChoiceCard(
                key: const ValueKey('register_method_email'),
                icon: Icons.mail_outline_rounded,
                title: isAr
                    ? 'التسجيل باستخدام البريد الإلكتروني'
                    : 'Sign up with Email',
                subtitle: isAr
                    ? 'تحقق برمز OTP يُرسل إلى بريدك الإلكتروني'
                    : 'Verify with an OTP code sent to your email',
                highlighted: _methods.defaultMethod == 'email',
                onTap: () => _selectMethod('email'),
              ),
              const SizedBox(height: 12),
            ] else if (m == 'phone') ...[
              _MethodChoiceCard(
                key: const ValueKey('register_method_phone'),
                icon: Icons.phone_android_rounded,
                title: isAr
                    ? 'التسجيل باستخدام رقم الهاتف'
                    : 'Sign up with Phone Number',
                subtitle: isAr
                    ? 'تحقق برمز OTP عبر واتساب أو الرسائل النصية'
                    : 'Verify with an OTP code via WhatsApp or SMS',
                highlighted: _methods.defaultMethod == 'phone',
                onTap: () => _selectMethod('phone'),
              ),
              const SizedBox(height: 12),
            ],
          ],
        ],
        if (_error != null)
          _buildErrorBanner(_error!, isAr, showSignInLink: _showSignInAction),
        const SizedBox(height: 10),
        TextButton(
          onPressed: () => context.go('/login'),
          child: Text(
            isAr
                ? 'لديك حساب بالفعل؟ تسجيل الدخول'
                : 'Already have an account? Sign in',
          ),
        ),
      ],
    );
  }

  Widget _buildAllDisabledCard(bool isAr) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      key: const ValueKey('register_all_disabled_card'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.warningSoft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark
              ? AppColors.darkOutline
              : AppColors.warning.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.pause_circle_outline_rounded,
            size: 42,
            color: AppColors.warning,
          ),
          const SizedBox(height: 12),
          Text(
            isAr
                ? 'إنشاء الحسابات الجديدة متوقف حاليًا'
                : 'New registrations are paused',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          const SizedBox(height: 6),
          Text(
            isAr
                ? 'تم إيقاف جميع طرق التسجيل مؤقتًا من إدارة المنصة. يرجى المحاولة لاحقًا أو تسجيل الدخول إذا كان لديك حساب.'
                : 'All registration methods are temporarily disabled by the administrator.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _refreshAvailability,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: Text(isAr ? 'تحديث الحالة' : 'Refresh'),
          ),
        ],
      ),
    );
  }

  Widget _buildIdentityStep(bool isAr) {
    final isPhone = _selectedMethod == 'phone';
    final channelOpts = _channelsForMethod(_selectedMethod);

    return Form(
      key: _identityFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isPhone
                ? (isAr ? 'أدخل رقم هاتفك' : 'Enter your phone number')
                : (isAr ? 'أدخل بريدك الإلكتروني' : 'Enter your email address'),
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            isPhone
                ? (isAr
                      ? 'اختر الدولة وأدخل رقمك؛ سنرسل لك رمز تحقق لإثبات ملكية الرقم قبل إكمال البيانات.'
                      : 'Select your country and enter your phone number to verify ownership first.')
                : (isAr
                      ? 'سنرسل رمز تحقق إلى بريدك للتأكد من ملكيته قبل إكمال بقية بياناتك.'
                      : 'We will send a verification code to confirm your email before completing registration.'),
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),
          if (isPhone)
            PhoneWithCountryField(
              fieldKey: const ValueKey('register_identity_phone_field'),
              controller: _phoneCtrl,
              countries: _phoneCountries,
              selectedCode: _dialCode,
              onCodeChanged: (c) => setState(() => _dialCode = c),
              isArabic: isAr,
              validator: (v) {
                final normalized = Validators.normalizeE164Phone(
                  v ?? '',
                  countryCode: _dialCode,
                );
                return Validators.isValidPhone(normalized)
                    ? null
                    : (isAr
                          ? 'أدخل رقم هاتف صحيحًا.'
                          : 'Enter a valid phone number.');
              },
            )
          else
            TextFormField(
              key: const ValueKey('register_identity_email_field'),
              controller: _emailCtrl,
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
          if (channelOpts.length > 1) ...[
            const SizedBox(height: 16),
            Text(
              isAr ? 'اختر قناة استلام الرمز' : 'Choose delivery channel',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
              ),
            ),
            const SizedBox(height: 8),
            OtpChannelChips(
              options: channelOpts,
              selected: _selectedChannel,
              isArabic: isAr,
              onSelect: (ch) => setState(() => _selectedChannel = ch),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            _buildErrorBanner(_error!, isAr, showSignInLink: _showSignInAction),
          ],
          const SizedBox(height: 20),
          ElevatedButton(
            key: const ValueKey('register_send_otp_button'),
            onPressed: _loading ? null : _submitIdentity,
            child: _loading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(isAr ? 'متابعة والتحقق' : 'Continue & Verify'),
          ),
        ],
      ),
    );
  }

  Widget _buildOtpStep(bool isAr) {
    final codeLen = _otpSettings.codeLength;
    final channelOpts = _channelsForMethod(_selectedMethod);
    final isPhone = _selectedMethod == 'phone';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          isAr ? 'تأكيد رمز التحقق' : 'Verify Code',
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          isAr
              ? 'أرسلنا رمزًا مكوّنًا من $codeLen أرقام إلى:'
              : 'We sent a $codeLen-digit code to:',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Text(
            _maskedDestination.isNotEmpty
                ? _maskedDestination
                : _verifiedIdentity,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Icon(
              _expirySeconds > 0
                  ? Icons.timer_outlined
                  : Icons.timer_off_outlined,
              size: 18,
              color: _expirySeconds > 0 ? AppColors.brandBlue : AppColors.error,
            ),
            const SizedBox(width: 6),
            Text(
              _expirySeconds > 0
                  ? (isAr
                        ? 'صالح لمدة ${formatCountdownMmSs(_expirySeconds)}'
                        : 'Expires in ${formatCountdownMmSs(_expirySeconds)}')
                  : (isAr
                        ? 'انتهت صلاحية الرمز، اطلب رمزًا جديدًا.'
                        : 'Code expired.'),
              style: TextStyle(
                color: _expirySeconds > 0
                    ? AppColors.brandBlue
                    : AppColors.error,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        OtpPinBoxes(
          key: const ValueKey('register_otp_code_field'),
          controller: _otpCodeCtrl,
          length: codeLen,
          enabled: !_loading,
          onCompleted: (_) => _verifyIdentityOtp(),
        ),
        if (channelOpts.length > 1) ...[
          const SizedBox(height: 16),
          OtpChannelChips(
            options: channelOpts,
            selected: _selectedChannel,
            isArabic: isAr,
            onSelect: (ch) => setState(() => _selectedChannel = ch),
          ),
        ],
        if (_info != null) ...[
          const SizedBox(height: 12),
          Text(
            _info!,
            style: const TextStyle(
              color: AppColors.success,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: 12),
          _buildErrorBanner(_error!, isAr),
        ],
        const SizedBox(height: 20),
        ElevatedButton(
          key: const ValueKey('register_verify_otp_button'),
          onPressed: _loading ? null : _verifyIdentityOtp,
          child: _loading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(isAr ? 'تأكيد الرمز والمتابعة' : 'Verify & Continue'),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TextButton.icon(
              onPressed: _handleBack,
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: Text(
                isPhone
                    ? (isAr ? 'تعديل رقم الهاتف' : 'Edit phone')
                    : (isAr ? 'تعديل البريد' : 'Edit email'),
              ),
            ),
            TextButton.icon(
              onPressed: (_loading || _resendCooldown > 0) ? null : _resendOtp,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(
                _resendCooldown > 0
                    ? (isAr
                          ? 'إعادة الإرسال ($_resendCooldownث)'
                          : 'Resend (${_resendCooldown}s)')
                    : (isAr ? 'إعادة الإرسال' : 'Resend'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCompleteStep(bool isAr) {
    final isPhone = _selectedMethod == 'phone';
    final isGoogle = _selectedMethod == 'google';
    final minLen = _regSettings.passwordMinLength;
    final policyCode = _regSettings.passwordPolicyCode;
    final policyHint = _regSettings.passwordPolicyDescription.isNotEmpty
        ? _regSettings.passwordPolicyDescription
        : (minLen > 0
              ? (isAr
                    ? '$minLen أحرف على الأقل'
                    : 'At least $minLen characters')
              : '');

    final identityBadgeText = _otpSkippedDisabled
        ? (isAr
              ? 'المتابعة باستخدام: $_verifiedIdentity'
              : 'Continuing with: $_verifiedIdentity')
        : isGoogle
        ? (isAr
              ? 'تم التحقق من حساب Google: $_verifiedIdentity'
              : 'Verified Google account: $_verifiedIdentity')
        : isPhone
        ? (isAr
              ? 'تم التحقق من رقم الهاتف: $_verifiedIdentity'
              : 'Verified phone: $_verifiedIdentity')
        : (isAr
              ? 'تم التحقق من البريد الإلكتروني: $_verifiedIdentity'
              : 'Verified email: $_verifiedIdentity');

    return Form(
      key: _completeFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isAr ? 'أكمل بيانات حسابك' : 'Complete Your Account',
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          // Read-only verified identity badge (cannot be edited without restarting verification).
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: _otpSkippedDisabled
                  ? AppColors.warningSoft
                  : AppColors.successSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  _otpSkippedDisabled
                      ? Icons.info_outline_rounded
                      : Icons.verified_rounded,
                  color: _otpSkippedDisabled
                      ? AppColors.warning
                      : AppColors.success,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    identityBadgeText,
                    style: TextStyle(
                      color: _otpSkippedDisabled
                          ? AppColors.warning
                          : AppColors.success,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
                const Icon(
                  Icons.lock_outline_rounded,
                  size: 16,
                  color: AppColors.success,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          // Optional profile picture picker.
          Center(
            child: Column(
              children: [
                InkWell(
                  onTap: _loading ? null : _pickAvatar,
                  borderRadius: BorderRadius.circular(44),
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 40,
                        backgroundColor: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest,
                        backgroundImage: _avatarPath != null
                            ? FileImage(File(_avatarPath!))
                            : (_googlePictureUrl.isNotEmpty
                                  ? NetworkImage(_googlePictureUrl)
                                        as ImageProvider
                                  : null),
                        child:
                            (_avatarPath == null && _googlePictureUrl.isEmpty)
                            ? const Icon(Icons.person_outline_rounded, size: 36)
                            : null,
                      ),
                      PositionedDirectional(
                        bottom: 0,
                        end: 0,
                        child: CircleAvatar(
                          radius: 14,
                          backgroundColor: AppColors.brandBlue,
                          child: const Icon(
                            Icons.camera_alt_rounded,
                            size: 15,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      isAr
                          ? 'صورة الحساب (اختياري)'
                          : 'Profile photo (optional)',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (_avatarPath != null) ...[
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: () => setState(() {
                          _avatarPath = null;
                          _avatarName = null;
                        }),
                        child: Text(isAr ? 'إزالة' : 'Remove'),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const ValueKey('register_complete_fullname_field'),
            controller: _nameCtrl,
            decoration: InputDecoration(
              labelText: isAr ? 'الاسم الكامل' : 'Full Name',
              prefixIcon: const Icon(Icons.person_outline_rounded),
            ),
            validator: (v) => _regSettings.fullNameRequired
                ? Validators.validateRequired(
                    v ?? '',
                    isAr,
                    'الاسم الكامل',
                    'Full name',
                  )
                : null,
          ),
          // STRICT RULE: Email field is NEVER shown on the phone registration path.
          if (!isPhone) ...[
            const SizedBox(height: 12),
            PhoneWithCountryField(
              fieldKey: const ValueKey('register_complete_phone_field'),
              controller: _complementPhoneCtrl,
              countries: _phoneCountries,
              selectedCode: _complementDialCode,
              onCodeChanged: (c) => setState(() => _complementDialCode = c),
              isArabic: isAr,
              labelText: isAr
                  ? 'رقم الهاتف (اختياري)'
                  : 'Phone Number (optional)',
              validator: (v) {
                final text = (v ?? '').trim();
                if (text.isEmpty) return null;
                final normalized = Validators.normalizeE164Phone(
                  text,
                  countryCode: _complementDialCode,
                );
                return Validators.isValidPhone(normalized)
                    ? null
                    : (isAr
                          ? 'أدخل رقم هاتف صحيحًا أو اترك الحقل فارغًا.'
                          : 'Enter a valid phone number.');
              },
            ),
          ],
          if (_countries.isNotEmpty) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<CountryOption>(
              value: _country,
              decoration: InputDecoration(
                labelText: isAr ? 'الدولة (اختياري)' : 'Country (optional)',
              ),
              items: _countries
                  .map(
                    (c) => DropdownMenuItem(
                      value: c,
                      child: Text(c.localizedName(isAr)),
                    ),
                  )
                  .toList(),
              onChanged: (val) {
                if (val == null) return;
                setState(() => _country = val);
                _loadCities(val.id);
              },
            ),
          ],
          if (_cities.isNotEmpty) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<CityOption>(
              value: _city,
              decoration: InputDecoration(
                labelText: isAr ? 'المدينة (اختياري)' : 'City (optional)',
              ),
              items: _cities
                  .map(
                    (c) => DropdownMenuItem(
                      value: c,
                      child: Text(c.localizedName(isAr)),
                    ),
                  )
                  .toList(),
              onChanged: (val) => setState(() => _city = val),
            ),
          ],
          const SizedBox(height: 12),
          TextFormField(
            key: const ValueKey('register_complete_password_field'),
            controller: _passwordCtrl,
            obscureText: _obscurePassword,
            decoration: InputDecoration(
              labelText: isAr ? 'كلمة المرور' : 'Password',
              helperText: policyHint.isNotEmpty ? policyHint : null,
              helperMaxLines: 2,
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                tooltip: isAr
                    ? 'إظهار أو إخفاء كلمة المرور'
                    : 'Toggle password',
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
            validator: (v) => Validators.validatePassword(
              v ?? '',
              isAr,
              minLength: minLen,
              policyCode: policyCode,
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: const ValueKey('register_complete_confirm_field'),
            controller: _confirmCtrl,
            obscureText: _obscureConfirm,
            decoration: InputDecoration(
              labelText: isAr ? 'تأكيد كلمة المرور' : 'Confirm Password',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                tooltip: isAr
                    ? 'إظهار أو إخفاء التأكيد'
                    : 'Toggle confirm password',
                icon: Icon(
                  _obscureConfirm
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: () =>
                    setState(() => _obscureConfirm = !_obscureConfirm),
              ),
            ),
            validator: (v) => (v ?? '') == _passwordCtrl.text
                ? null
                : (isAr
                      ? 'كلمتا المرور غير متطابقتين.'
                      : 'Passwords do not match.'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            _buildErrorBanner(_error!, isAr, showSignInLink: _showSignInAction),
          ],
          const SizedBox(height: 20),
          ElevatedButton(
            key: const ValueKey('register_complete_submit_button'),
            onPressed: _loading ? null : _completeRegistration,
            child: _loading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(isAr ? 'إنشاء الحساب' : 'Create Account'),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorBanner(
    String message,
    bool isAr, {
    bool showSignInLink = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.errorSoft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message,
            style: const TextStyle(
              color: AppColors.error,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (showSignInLink) ...[
            const SizedBox(height: 6),
            TextButton(
              onPressed: () => context.go('/login'),
              child: Text(isAr ? 'الانتقال لتسجيل الدخول' : 'Go to Sign In'),
            ),
          ],
        ],
      ),
    );
  }
}

class _WizardProgressBar extends StatelessWidget {
  const _WizardProgressBar({
    required this.step,
    required this.total,
    required this.isArabic,
  });

  final int step;
  final int total;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isArabic ? 'الخطوة $step من $total' : 'Step $step of $total',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: List.generate(
            total,
            (i) => Expanded(
              child: Container(
                height: 5,
                margin: EdgeInsetsDirectional.only(end: i == total - 1 ? 0 : 6),
                decoration: BoxDecoration(
                  color: i < step
                      ? AppColors.brandBlue
                      : Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MethodChoiceCard extends StatelessWidget {
  const _MethodChoiceCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.highlighted = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark ? AppColors.darkSurface : Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: highlighted
                  ? AppColors.brandBlue
                  : (isDark
                        ? AppColors.darkOutline
                        : AppColors.lightSurfaceBorder),
              width: highlighted ? 1.8 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.darkSurfaceAlt
                      : AppColors.brandSkyTint,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: AppColors.brandBlue, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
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
        extra: {
          'purpose': 'password_recovery',
          'challengeId': challenge.challengeId,
          'challenge': challenge,
        },
      ),
      onFailure: (e) => setState(
        () => _message = Validators.formatAuthErrorMessage(
          e,
          widget.app.isArabic,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.app.isArabic;
    return Scaffold(
      appBar: AppBar(
        title: Text(isAr ? 'استعادة كلمة المرور' : 'Forgot Password'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isAr ? 'أدخل بريدك الإلكتروني أو رقم هاتفك لإرسال رمز التحقق.' : 'Enter your email or phone number to receive a recovery code.',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _identifier,
              decoration: InputDecoration(
                labelText: isAr
                    ? 'البريد الإلكتروني أو رقم الهاتف'
                    : 'Email or Phone',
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
    this.initialChallenge,
    this.initialCodeLength,
  });

  final AppController app;
  final String challengeId;
  final String purpose;
  final OtpChallenge? initialChallenge;
  final int? initialCodeLength;

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  final _code = TextEditingController();
  final _identifier = TextEditingController();
  List<OtpChannelOption> _channelOptions = const [];
  String? _selectedChannel;
  late String _activeChallengeId = widget.challengeId;
  late String _maskedDestination =
      widget.initialChallenge?.maskedDestination ?? '';
  late int _codeLength = widget.initialCodeLength ?? 6;
  bool _loading = false;
  bool _resending = false;
  int _cooldownSeconds = 0;
  int _expirySeconds = 0;
  Timer? _timer;
  String? _error;
  String? _info;

  @override
  void initState() {
    super.initState();
    final initCh = widget.initialChallenge;
    if (initCh != null) {
      _selectedChannel = initCh.channel;
      if (initCh.channelOptions.isNotEmpty) {
        _channelOptions = initCh.channelOptions;
      }
    }
    _loadChannels();
    if (_activeChallengeId.isNotEmpty) {
      _startTimers(
        resendSeconds: initCh?.resendAfterSeconds ?? 60,
        expiresAt: initCh?.expiresAt,
      );
    }
  }

  Future<void> _loadChannels() async {
    final res = await widget.app.repository.getOtpChannelsBundle();
    if (!mounted || !res.isSuccess || res.data == null) return;
    final bundle = res.data!;
    setState(() {
      _codeLength = widget.initialCodeLength ?? bundle.settings.codeLength;
      if (_channelOptions.isEmpty && bundle.channels.isNotEmpty) {
        _channelOptions = bundle.channels;
      }
      if ((_selectedChannel == null || _selectedChannel!.isEmpty) &&
          _channelOptions.isNotEmpty) {
        _selectedChannel = _channelOptions.first.channel;
      }
    });
  }

  void _startTimers({int resendSeconds = 60, String? expiresAt}) {
    _timer?.cancel();
    final expDt = parseServerExpiry(expiresAt);
    final expSecs = expDt != null
        ? expDt.difference(DateTime.now()).inSeconds.clamp(0, 3600)
        : 0;
    setState(() {
      _cooldownSeconds = resendSeconds.clamp(0, 600);
      if (expSecs > 0) _expirySeconds = expSecs;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_cooldownSeconds <= 0 && _expirySeconds <= 0) {
        t.cancel();
        return;
      }
      setState(() {
        if (_cooldownSeconds > 0) _cooldownSeconds--;
        if (_expirySeconds > 0) _expirySeconds--;
      });
    });
  }

  Future<void> _requestInitialChallenge() async {
    final id = _identifier.text.trim();
    if (id.isEmpty) {
      setState(
        () => _error = widget.app.isArabic
            ? 'أدخل البريد أو رقم الهاتف.'
            : 'Enter your email or phone.',
      );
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
        if (_selectedChannel != null && _selectedChannel!.isNotEmpty)
          'channel': _selectedChannel,
      },
      purpose: widget.purpose,
    );
    if (!mounted) return;
    setState(() => _resending = false);
    res.fold(
      onSuccess: (challenge) {
        setState(() {
          _activeChallengeId = challenge.challengeId;
          _maskedDestination = challenge.maskedDestination;
          _selectedChannel = challenge.channel;
          if (challenge.channelOptions.isNotEmpty) {
            _channelOptions = challenge.channelOptions;
          }
          _info = widget.app.isArabic
              ? 'تم إرسال رمز التحقق.'
              : 'Verification code sent.';
        });
        _startTimers(
          resendSeconds: challenge.resendAfterSeconds,
          expiresAt: challenge.expiresAt,
        );
      },
      onFailure: (e) => setState(
        () =>
            _error = Validators.formatAuthErrorMessage(e, widget.app.isArabic),
      ),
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
        setState(
          () => _info = widget.app.isArabic
              ? 'أُعيد إرسال رمز التحقق.'
              : 'Verification code resent.',
        );
        _startTimers(
          resendSeconds: challenge.resendAfterSeconds,
          expiresAt: challenge.expiresAt,
        );
      },
      onFailure: (e) {
        final retryAfter = int.tryParse(
          (e.details['retry_after'] ?? '').toString(),
        );
        if (e.code.toUpperCase() == 'OTP_RESEND_WAIT' &&
            retryAfter != null &&
            retryAfter > 0) {
          _startTimers(resendSeconds: retryAfter);
        }
        setState(
          () => _error = Validators.formatAuthErrorMessage(
            e,
            widget.app.isArabic,
          ),
        );
      },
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
      setState(
        () => _error = widget.app.isArabic
            ? 'اطلب رمز التحقق أولًا.'
            : 'Please request a code first.',
      );
      return;
    }
    final code = _code.text.trim();
    if (code.length < _codeLength) {
      setState(
        () => _error = widget.app.isArabic
            ? 'أدخل رمز التحقق المكوّن من $_codeLength أرقام.'
            : 'Enter the $_codeLength-digit verification code.',
      );
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    final res = await widget.app.repository.verifyOtp(
      challengeId: _activeChallengeId,
      code: code,
    );
    if (!mounted) return;
    setState(() => _loading = false);
    res.fold(
      onSuccess: (data) async {
        if (widget.purpose == 'password_recovery') {
          context.push('/reset-password', extra: _activeChallengeId);
          return;
        }
        if (widget.purpose == 'email_change' ||
            widget.purpose == 'phone_change' ||
            widget.purpose == 'verification') {
          final meRes = await widget.app.repository.getCurrentUser();
          if (meRes.isSuccess && meRes.data != null) {
            widget.app.onAuthenticated(meRes.data!);
          }
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  widget.app.isArabic
                      ? 'تم توثيق البيانات وتحديث حسابك بنجاح.'
                      : 'Verified and updated successfully.',
                ),
              ),
            );
            context.pop(true);
          }
          return;
        }
        final userMap = data['user'];
        if (userMap is Map<String, dynamic>) {
          widget.app.onAuthenticated(UserProfile.fromJson(userMap));
        }
        final resume = widget.app.consumePendingReturnRoute();
        context.go(resume ?? '/home');
      },
      onFailure: (e) => setState(
        () =>
            _error = Validators.formatAuthErrorMessage(e, widget.app.isArabic),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.app.isArabic;
    return Scaffold(
      appBar: AppBar(
        title: Text(isAr ? 'أدخل رمز التحقق' : 'OTP Verification'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _maskedDestination.isNotEmpty
                  ? (isAr
                        ? 'أدخل الرمز المرسل إلى $_maskedDestination'
                        : 'Enter the code sent to $_maskedDestination')
                  : (isAr
                        ? 'أدخل رمز التحقق المرسل إليك.'
                        : 'Enter the verification code sent to you.'),
            ),
            if (_expirySeconds > 0) ...[
              const SizedBox(height: 8),
              Text(
                isAr
                    ? 'تنتهي الصلاحية خلال ${formatCountdownMmSs(_expirySeconds)}'
                    : 'Expires in ${formatCountdownMmSs(_expirySeconds)}',
                style: const TextStyle(
                  color: AppColors.brandBlue,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            if (_channelOptions.length > 1) ...[
              const SizedBox(height: 14),
              OtpChannelChips(
                options: _channelOptions,
                selected: _selectedChannel,
                isArabic: isAr,
                onSelect: (ch) => setState(() => _selectedChannel = ch),
              ),
            ],
            if (_activeChallengeId.isEmpty) ...[
              const SizedBox(height: 14),
              TextField(
                controller: _identifier,
                decoration: InputDecoration(
                  labelText: isAr
                      ? 'البريد الإلكتروني أو رقم الهاتف'
                      : 'Email or Phone',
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
              key: const ValueKey('otp_code_field'),
              controller: _code,
              keyboardType: TextInputType.number,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.center,
              maxLength: _codeLength,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: const TextStyle(
                fontSize: 22,
                letterSpacing: 6,
                fontWeight: FontWeight.w800,
              ),
              decoration: InputDecoration(
                labelText: isAr ? 'رمز التحقق' : 'Verification Code',
                counterText: '',
              ),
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
              key: const ValueKey('otp_verify_button'),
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
  const ResetPasswordScreen({
    super.key,
    required this.app,
    required this.challengeId,
  });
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
    setState(
      () => _passwordMinLength = res.data!.passwordMinLength.clamp(6, 32),
    );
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
      onFailure: (e) => setState(
        () =>
            _status = Validators.formatAuthErrorMessage(e, widget.app.isArabic),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.app.isArabic;
    return Scaffold(
      appBar: AppBar(
        title: Text(isAr ? 'إعادة تعيين كلمة المرور' : 'Reset Password'),
      ),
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
                validator: (v) => Validators.validatePassword(
                  v ?? '',
                  isAr,
                  minLength: _passwordMinLength,
                ),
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
