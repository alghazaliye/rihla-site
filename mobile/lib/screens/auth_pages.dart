import 'package:flutter/material.dart';
import '../app_state.dart';
import '../models.dart';

class LoginPage extends StatefulWidget {
  const LoginPage(this.state, {super.key});
  final AppState state;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submitPasswordLogin() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await widget.state.login(_identifier.text, _password.text);
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.state.successMessage ?? 'تم تسجيل الدخول بنجاح')),
      );
      Navigator.pop(context, true);
    } else if (widget.state.pendingOtp != null) {
      final verified = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => OtpPage(widget.state, identifier: _identifier.text.trim())),
      );
      if (verified == true && mounted) {
        Navigator.pop(context, true);
      }
    }
  }

  Future<void> _submitOtpLogin() async {
    final id = _identifier.text.trim();
    if (id.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أدخل البريد الإلكتروني أو رقم الهاتف أولًا.')),
      );
      return;
    }
    final sent = await widget.state.requestOtpLogin(id);
    if (!mounted) return;
    if (sent && widget.state.pendingOtp != null) {
      final verified = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => OtpPage(widget.state, identifier: id)),
      );
      if (verified == true && mounted) {
        Navigator.pop(context, true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تسجيل الدخول')),
      body: ListenableBuilder(
        listenable: widget.state,
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'أهلاً بك في رحلة',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              const Text('سجّل دخولك لإتمام الحجوزات وعرض تذاكرك.'),
              const SizedBox(height: 20),
              if (widget.state.error != null) ...[
                _ErrorBanner(widget.state.error!),
                const SizedBox(height: 16),
              ],
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _identifier,
                      textDirection: TextDirection.ltr,
                      decoration: const InputDecoration(
                        labelText: 'البريد الإلكتروني أو رقم الهاتف',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'هذا الحقل مطلوب' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _password,
                      obscureText: _obscure,
                      decoration: InputDecoration(
                        labelText: 'كلمة المرور',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          onPressed: () => setState(() => _obscure = !_obscure),
                          icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                        ),
                      ),
                      validator: (v) =>
                          (v == null || v.isEmpty) ? 'أدخل كلمة المرور' : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: widget.state.loading ? null : _submitPasswordLogin,
                child: widget.state.loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('دخول'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: widget.state.loading ? null : _submitOtpLogin,
                icon: const Icon(Icons.sms_outlined),
                label: const Text('الدخول برمز التحقق OTP'),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: widget.state.loading
                    ? null
                    : () async {
                        final registered = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(builder: (_) => RegisterPage(widget.state)),
                        );
                        if (registered == true && context.mounted) {
                          Navigator.pop(context, true);
                        }
                      },
                child: const Text('ليس لديك حساب؟ إنشاء حساب جديد'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class RegisterPage extends StatefulWidget {
  const RegisterPage(this.state, {super.key});
  final AppState state;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _fullName = TextEditingController();
  final _phoneCode = TextEditingController(text: '+967');
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  Country? _country;
  City? _city;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void initState() {
    super.initState();
    _country = widget.state.selectedCountry;
    if (widget.state.cities.isNotEmpty) {
      _city = widget.state.cities.first;
    }
    if (widget.state.countries.isEmpty) {
      widget.state.loadCountriesAndCities().then((_) {
        if (!mounted) return;
        setState(() {
          _country ??= widget.state.selectedCountry;
          if (_city == null && widget.state.cities.isNotEmpty) {
            _city = widget.state.cities.first;
          }
        });
      });
    }
  }

  @override
  void dispose() {
    _fullName.dispose();
    _phoneCode.dispose();
    _phone.dispose();
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final ok = await widget.state.register(
      fullName: _fullName.text,
      phoneCountryCode: _phoneCode.text,
      phone: _phone.text,
      countryId: _country?.id,
      cityId: _city?.id,
      email: _email.text,
      password: _password.text,
    );
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.state.successMessage ?? 'تم إنشاء الحساب بنجاح')),
      );
      Navigator.pop(context, true);
    } else if (widget.state.pendingOtp != null) {
      final verified = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => OtpPage(widget.state, identifier: _email.text.trim()),
        ),
      );
      if (verified == true && mounted) {
        Navigator.pop(context, true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('إنشاء حساب مسافر')),
      body: ListenableBuilder(
        listenable: widget.state,
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (widget.state.error != null) ...[
                _ErrorBanner(widget.state.error!),
                const SizedBox(height: 16),
              ],
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _fullName,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(labelText: 'الاسم الكامل'),
                      validator: (v) =>
                          (v == null || v.trim().length < 3) ? 'أدخل الاسم الكامل' : null,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        SizedBox(
                          width: 110,
                          child: TextFormField(
                            controller: _phoneCode,
                            textDirection: TextDirection.ltr,
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(labelText: 'رمز الدولة'),
                            validator: (v) =>
                                (v == null || v.trim().isEmpty) ? 'مطلوب' : null,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: _phone,
                            keyboardType: TextInputType.phone,
                            textDirection: TextDirection.ltr,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(labelText: 'رقم الهاتف'),
                            validator: (v) =>
                                (v == null || v.trim().isEmpty) ? 'أدخل رقم الهاتف' : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      textDirection: TextDirection.ltr,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(labelText: 'البريد الإلكتروني'),
                      validator: (v) =>
                          (v == null || !v.contains('@')) ? 'أدخل بريدًا إلكترونيًا صحيحًا' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _password,
                      obscureText: _obscurePassword,
                      textDirection: TextDirection.ltr,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: 'الرمز السري',
                        suffixIcon: IconButton(
                          onPressed: () =>
                              setState(() => _obscurePassword = !_obscurePassword),
                          icon: Icon(
                            _obscurePassword ? Icons.visibility : Icons.visibility_off,
                          ),
                        ),
                      ),
                      validator: (v) => (v == null || v.length < 8)
                          ? 'الرمز السري يجب ألا يقل عن 8 أحرف'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _confirmPassword,
                      obscureText: _obscureConfirmPassword,
                      textDirection: TextDirection.ltr,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => widget.state.loading ? null : _submit(),
                      decoration: InputDecoration(
                        labelText: 'تأكيد الرمز السري',
                        suffixIcon: IconButton(
                          onPressed: () => setState(
                            () => _obscureConfirmPassword = !_obscureConfirmPassword,
                          ),
                          icon: Icon(
                            _obscureConfirmPassword
                                ? Icons.visibility
                                : Icons.visibility_off,
                          ),
                        ),
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) {
                          return 'يرجى تأكيد الرمز السري';
                        }
                        if (v != _password.text) {
                          return 'حقلتا الرمز السري غير متطابقتين';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: widget.state.loading ? null : _submit,
                child: widget.state.loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('إنشاء الحساب'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class OtpPage extends StatefulWidget {
  const OtpPage(this.state, {super.key, required this.identifier});
  final AppState state;
  final String identifier;

  @override
  State<OtpPage> createState() => _OtpPageState();
}

class _OtpPageState extends State<OtpPage> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('التحقق عبر OTP')),
      body: ListenableBuilder(
        listenable: widget.state,
        builder: (context, _) {
          final challenge = widget.state.pendingOtp;
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'أدخل رمز التحقق',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                challenge?.maskedDestination.isNotEmpty == true
                    ? 'تم إرسال الرمز إلى: ${challenge!.maskedDestination}'
                    : 'أدخل الرمز المرسل إلى ${widget.identifier}',
              ),
              if (widget.state.error != null) ...[
                const SizedBox(height: 16),
                _ErrorBanner(widget.state.error!),
              ],
              const SizedBox(height: 18),
              TextField(
                controller: _code,
                keyboardType: TextInputType.number,
                textDirection: TextDirection.ltr,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'رمز التحقق (OTP)',
                  prefixIcon: Icon(Icons.pin_outlined),
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: widget.state.loading || _code.text.trim().isEmpty
                    ? null
                    : () async {
                        final ok = await widget.state.verifyOtp(_code.text);
                        if (ok && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                widget.state.successMessage ?? 'تم التحقق بنجاح',
                              ),
                            ),
                          );
                          Navigator.pop(context, true);
                        }
                      },
                child: widget.state.loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('تأكيد الرمز'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner(this.message);
  final String message;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.errorContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, color: cs.onErrorContainer),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: cs.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }
}
