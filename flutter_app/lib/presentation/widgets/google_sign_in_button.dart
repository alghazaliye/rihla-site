import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/models/config_models.dart';
import '../state/app_controller.dart';

/// زر «المتابعة باستخدام Google» لواجهة التطبيق.
///
/// - يظهر فقط عند تفعيل الخدمة من لوحة التحكم (`enabled`) و`show_app`
///   وتوفر `web_client_id`.
/// - يطلب رمز التعريف (id_token) من Google باستخدام Web Client ID كـ
///   `serverClientId`، ثم يرسله إلى الخادم (`auth/google/login`) حيث يُتحقَّق منه.
/// - لا يُخزَّن أي Client Secret داخل التطبيق.
/// - عند طلب الخادم تحققًا إضافيًا لجهاز جديد (`otp_required`) ينتقل إلى شاشة OTP الحالية.
class GoogleSignInButton extends StatefulWidget {
  const GoogleSignInButton({super.key, required this.app, this.mode = 'login'});

  final AppController app;

  /// `login` أو `register` — يُستخدم لاختيار النص الافتراضي والتحقق من توفّر التسجيل.
  final String mode;

  @override
  State<GoogleSignInButton> createState() => _GoogleSignInButtonState();
}

class _GoogleSignInButtonState extends State<GoogleSignInButton> {
  GoogleAuthConfig? _config;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadConfig();
  }

  Future<void> _loadConfig() async {
    final res = await widget.app.repository.getGoogleAuthSettings();
    if (!mounted) return;
    setState(() => _config = res.isSuccess ? res.data : null);
  }

  Future<void> _handleSignIn() async {
    final config = _config;
    if (config == null || !config.canShow) return;
    final isAr = widget.app.isArabic;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final googleSignIn = GoogleSignIn(
        scopes: const ['email', 'profile'],
        serverClientId: config.webClientId,
      );
      final account = await googleSignIn.signIn();
      if (account == null) {
        // ألغى المستخدم العملية.
        if (mounted) setState(() => _busy = false);
        return;
      }
      final authentication = await account.authentication;
      final idToken = authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        if (mounted) {
          setState(() {
            _busy = false;
            _error = isAr ? 'تعذّر الحصول على رمز Google. حاول مجددًا.' : 'Could not obtain a Google token.';
          });
        }
        return;
      }
      final res = await widget.app.repository.loginWithGoogle(idToken: idToken, channel: 'app');
      if (!mounted) return;
      setState(() => _busy = false);
      res.fold(
        onSuccess: (outcome) {
          if (outcome.otpRequired) {
            context.push('/otp', extra: {
              'purpose': 'login',
              'challengeId': outcome.challengeId,
            });
            return;
          }
          final user = outcome.user;
          if (user != null) {
            widget.app.onAuthenticated(user);
          }
          final resume = widget.app.consumePendingReturnRoute();
          context.go(resume ?? '/home');
        },
        onFailure: (e) => setState(() => _error = e.message),
      );
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.code == 'sign_in_canceled'
            ? (isAr ? 'أُلغيت عملية تسجيل الدخول.' : 'Sign-in cancelled.')
            : (isAr ? 'تعذّر تسجيل الدخول باستخدام Google.' : 'Google sign-in failed.');
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = isAr ? 'تعذّر تسجيل الدخول باستخدام Google.' : 'Google sign-in failed.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final config = _config;
    if (config == null || !config.canShow) return const SizedBox.shrink();
    // في سياق التسجيل لا يظهر الزر إن كان التسجيل عبر Google معطّلًا على الخادم.
    if (widget.mode == 'register' && !config.registrationEnabled) {
      return const SizedBox.shrink();
    }
    final isAr = widget.app.isArabic;
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Row(
          children: [
            const Expanded(child: Divider()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text(isAr ? 'أو' : 'OR', style: TextStyle(color: colorScheme.onSurfaceVariant)),
            ),
            const Expanded(child: Divider()),
          ],
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _busy ? null : _handleSignIn,
          icon: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.g_mobiledata_rounded, size: 26),
          label: Text(config.localizedButtonText(isAr)),
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error!, style: const TextStyle(color: AppColors.error)),
        ],
      ],
    );
  }
}
