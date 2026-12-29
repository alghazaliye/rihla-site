import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/google_id_token_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../domain/models/config_models.dart';
import '../state/app_controller.dart';

/// زر «المتابعة باستخدام Google» لواجهة التطبيق.
///
/// - يظهر فقط عند تفعيل الخدمة من لوحة التحكم (`enabled`) و`show_app`
///   وتوفر `web_client_id`.
/// - يطلب رمز التعريف (id_token) عبر [GoogleIdTokenProvider] ويرسله إلى
///   `auth/google/login` حيث يُتحقَّق منه على الخادم دون أي Client Secret.
/// - عند طلب الخادم تحققًا إضافيًا لجهاز جديد (`requiresOtp`) ينتقل إلى شاشة OTP.
class GoogleSignInButton extends StatefulWidget {
  const GoogleSignInButton({super.key, required this.app, this.mode = 'login'});

  final AppController app;

  /// `login` أو `register` — يُستخدم للتحقق من إتاحة التسجيل عبر Google.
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

    final tokenRes = await GoogleIdTokenProvider.requestIdToken(
      config,
      isArabic: isAr,
    );
    if (!mounted) return;
    if (tokenRes.isFailure) {
      setState(() {
        _busy = false;
        _error = tokenRes.error?.code == 'GOOGLE_SIGN_IN_CANCELLED'
            ? null
            : Validators.formatAuthErrorMessage(tokenRes.error!, isAr);
      });
      return;
    }

    final res = await widget.app.repository.loginWithGoogle(
      idToken: tokenRes.data!,
      channel: 'app',
    );
    if (!mounted) return;
    setState(() => _busy = false);
    res.fold(
      onSuccess: (outcome) {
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
        final user = outcome.user;
        if (user != null) {
          widget.app.onAuthenticated(user);
        }
        final resume = widget.app.consumePendingReturnRoute();
        context.go(resume ?? '/home');
      },
      onFailure: (e) => setState(
        () => _error = Validators.formatAuthErrorMessage(e, isAr),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final config = _config;
    if (config == null || !config.canShow) return const SizedBox.shrink();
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
              child: Text(
                isAr ? 'أو' : 'OR',
                style: TextStyle(color: colorScheme.onSurfaceVariant),
              ),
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
