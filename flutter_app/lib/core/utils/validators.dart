import '../network/api_error.dart';

class Validators {
  Validators._();

  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final _phoneRegex = RegExp(r'^[0-9]{7,15}$');

  static bool isValidEmail(String value) => _emailRegex.hasMatch(value.trim());

  static bool isValidPhone(String value) {
    final digits = value.replaceAll(RegExp(r'[\s\-\(\)\+]'), '');
    return _phoneRegex.hasMatch(digits);
  }

  /// Normalizes a local or international phone number into E.164 format (default +967),
  /// preventing duplicated dial codes when the user pastes/types the prefix manually.
  static String normalizeE164Phone(
    String rawPhone, {
    String countryCode = '+967',
  }) {
    final trimmed = rawPhone.trim().replaceAll(RegExp(r'[\s\-\(\)]'), '');
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('+')) {
      final digits = trimmed.substring(1).replaceAll(RegExp(r'\D'), '');
      return digits.isEmpty ? '' : '+$digits';
    }
    if (trimmed.startsWith('00')) {
      final digits = trimmed.substring(2).replaceAll(RegExp(r'\D'), '');
      return digits.isEmpty ? '' : '+$digits';
    }
    final cleanCode = countryCode.trim().replaceAll(RegExp(r'[^\d+]'), '');
    final prefix = cleanCode.startsWith('+')
        ? cleanCode
        : (cleanCode.isNotEmpty ? '+$cleanCode' : '+967');
    final prefixDigits = prefix.substring(1);
    var local = trimmed.replaceAll(RegExp(r'\D'), '');
    if (local.isEmpty) return '';
    // Strip leading trunk 0 when prefixing an international dial code.
    if (local.startsWith('0')) {
      local = local.replaceFirst(RegExp(r'^0+'), '');
    }
    // Guard against duplicate country code (e.g., typing "967777123456" while "+967" is selected).
    if (prefixDigits.isNotEmpty &&
        local.startsWith(prefixDigits) &&
        local.length >= prefixDigits.length + 7) {
      local = local.substring(prefixDigits.length);
    }
    return local.isEmpty ? '' : '$prefix$local';
  }

  /// Maps API error codes from login/registration/OTP/Google/linking flows to clear localized text.
  static String formatAuthErrorMessage(ApiError error, bool isArabic) {
    final code = error.code.toUpperCase();
    final retryAfter = int.tryParse(
      (error.details['retry_after'] ?? '').toString(),
    );
    switch (code) {
      case 'METHOD_REGISTRATION_DISABLED':
        return error.message.isNotEmpty
            ? error.message
            : (isArabic
                  ? 'طريقة التسجيل هذه متوقفة حاليًا من إدارة المنصة.'
                  : 'This registration method is currently disabled.');
      case 'GOOGLE_REGISTRATION_DISABLED':
        return isArabic
            ? 'إنشاء حساب جديد عبر Google متوقف حاليًا. يمكنك اختيار طريقة أخرى.'
            : 'Signing up with Google is currently disabled.';
      case 'GOOGLE_DISABLED':
        return isArabic
            ? 'خدمة Google غير مفعلة حاليًا من إدارة المنصة.'
            : 'Google Sign-In is currently disabled.';
      case 'GOOGLE_EMAIL_EXISTS_SIGN_IN_TO_LINK':
        return isArabic
            ? 'هذا البريد الإلكتروني مرتبط بحساب موجود بالفعل. سجّل الدخول بحسابك أولًا ثم اربط Google من إعدادات الأمان.'
            : 'This email is already used by an existing account. Sign in first and link Google from Security settings.';
      case 'GOOGLE_DOMAIN_RESTRICTED':
        return isArabic
            ? 'يُسمح فقط بحسابات Google التابعة للنطاق المعتمد من الإدارة.'
            : 'Only Google accounts from the allowed domain are permitted.';
      case 'GOOGLE_SIGN_IN_CANCELLED':
        return isArabic
            ? 'تم إلغاء اختيار حساب Google. يمكنك المحاولة مرة أخرى أو اختيار طريقة أخرى.'
            : 'Google account selection was cancelled.';
      case 'DUPLICATE_ACCOUNT':
        return isArabic
            ? 'البريد أو الهاتف مسجّل مسبقًا. يمكنك تسجيل الدخول مباشرة.'
            : 'This email or phone is already registered. Please sign in instead.';
      case 'DUPLICATE_EMAIL':
        return isArabic
            ? 'هذا البريد الإلكتروني مرتبط بحساب آخر بالفعل. سجّل الدخول أو استخدم بريدًا مختلفًا.'
            : 'This email address is already linked to another account.';
      case 'DUPLICATE_PHONE':
        return isArabic
            ? 'رقم الهاتف هذا مرتبط بحساب آخر بالفعل. سجّل الدخول أو استخدم رقمًا مختلفًا.'
            : 'This phone number is already linked to another account.';
      case 'PASSWORD_POLICY_ERROR':
        return error.message.isNotEmpty
            ? error.message
            : (isArabic
                  ? 'كلمة المرور لا تطابق متطلبات الأمان المعتمدة.'
                  : 'Password does not meet the security policy.');
      case 'OTP_DISABLED':
        return isArabic
            ? 'خدمة التحقق عبر OTP غير مفعلة حاليًا.'
            : 'OTP verification is currently disabled.';
      case 'OTP_DELIVERY_FAILED':
        return isArabic
            ? 'تعذّر إرسال رمز التحقق حاليًا. حاول لاحقًا أو اختر قناة أخرى.'
            : 'Unable to send the verification code right now. Please try again.';
      case 'OTP_CHANNEL_UNAVAILABLE':
        return isArabic
            ? 'قناة الإرسال المختارة غير متاحة حاليًا. اختر قناة أخرى.'
            : 'The selected delivery channel is unavailable. Please choose another channel.';
      case 'OTP_EMAIL_NOT_CONFIGURED':
        return isArabic
            ? 'إرسال رمز البريد الإلكتروني غير مفعّل حاليًا.'
            : 'Email OTP delivery is not configured right now.';
      case 'OTP_PHONE_CHANNEL_UNAVAILABLE':
        return isArabic
            ? 'قنوات واتساب والرسائل النصية غير مفعلة حاليًا.'
            : 'WhatsApp/SMS OTP channels are currently unavailable.';
      case 'OTP_INVALID':
      case 'OTP_NOT_ACTIVE':
        return isArabic
            ? 'رمز التحقق غير صحيح أو لم يعد صالحًا.'
            : 'The verification code is invalid or no longer active.';
      case 'OTP_EXPIRED':
        return isArabic
            ? 'انتهت صلاحية رمز التحقق. يرجى طلب رمز جديد.'
            : 'The verification code has expired. Please request a new one.';
      case 'OTP_LOCKED':
        return isArabic
            ? 'تم تجاوز عدد المحاولات المسموح بها. اطلب رمزًا جديدًا لاحقًا.'
            : 'Too many failed attempts. Please request a new code later.';
      case 'OTP_RESEND_WAIT':
        if (retryAfter != null && retryAfter > 0) {
          return isArabic
              ? 'يرجى الانتظار $retryAfter ثانية قبل إعادة إرسال الرمز.'
              : 'Please wait ${retryAfter}s before resending the code.';
        }
        return isArabic
            ? 'يرجى الانتظار قليلًا قبل إعادة إرسال الرمز.'
            : 'Please wait a moment before resending the code.';
      case 'OTP_RATE_LIMITED':
      case 'RATE_LIMITED':
        return isArabic
            ? 'تم تجاوز الحد المسموح من المحاولات. يرجى الانتظار قليلًا.'
            : 'Rate limit exceeded. Please wait before trying again.';
      case 'REGISTRATION_VERIFICATION_REQUIRED':
        return isArabic
            ? 'انتهت صلاحية جلسة التحقق. يرجى إعادة تأكيد هويتك للمتابعة.'
            : 'Verification session expired. Please verify your identity again.';
      case 'REGISTRATION_VERIFICATION_MISMATCH':
        return isArabic
            ? 'البيانات المرسلة لا تطابق الهوية الموثّقة. يرجى إعادة التحقق.'
            : 'The submitted data does not match the verified identity.';
      case 'INVALID_CREDENTIALS':
        return isArabic
            ? 'بيانات الدخول غير صحيحة. تحقق من المعرّف وكلمة المرور.'
            : 'Invalid credentials. Please check your identifier and password.';
      case 'OTP_LOGIN_PASSWORD_REQUIRED':
        return isArabic
            ? 'يرجى إدخال كلمة المرور أولًا قبل طلب رمز الدخول.'
            : 'Please enter your password before requesting a login code.';
      case 'ACCOUNT_INACTIVE':
        return isArabic
            ? 'هذا الحساب غير نشط حاليًا. تواصل مع الدعم.'
            : 'This account is inactive. Please contact support.';
      case 'DEVICE_BLOCKED':
        return isArabic
            ? 'تم حظر هذا الجهاز من تسجيل الدخول لأسباب أمنية.'
            : 'This device is blocked from signing in for security reasons.';
      case 'GOOGLE_TOKEN_MISSING':
        return isArabic
            ? 'تعذّر استلام رمز الدخول من Google.'
            : 'Google sign-in token is missing.';
      case 'GOOGLE_TOKEN_INVALID':
        return isArabic
            ? 'تعذّر التحقق من حساب Google من الخادم. حاول مجددًا.'
            : 'Unable to verify Google token. Please try again.';
      case 'GOOGLE_ALREADY_LINKED':
        return isArabic
            ? 'حساب Google هذا مرتبط بمستخدم آخر بالفعل.'
            : 'This Google account is already linked to another user.';
      case 'GOOGLE_ALREADY_LINKED_SELF':
        return isArabic
            ? 'حسابك مرتبط بحساب Google مسبقًا. افصل الربط أولًا لتغييره.'
            : 'Your account is already linked to Google. Unlink it first.';
      case 'GOOGLE_NOT_LINKED':
        return isArabic
            ? 'لا يوجد حساب Google مرتبط بهذا الحساب.'
            : 'No Google account is linked to this profile.';
      case 'GOOGLE_UNLINK_BLOCKED':
        return isArabic
            ? 'لا يمكن فصل Google لأن حسابك لا يملك كلمة مرور. عيّن كلمة مرور أولًا.'
            : 'Cannot unlink Google because this account has no password set yet.';
      case 'VERIFICATION_STALE':
        return isArabic
            ? 'تغيّرت البيانات منذ طلب الرمز. يرجى طلب رمز تحقق جديد.'
            : 'The value changed since requesting the code. Please request a new code.';
      case 'ACCOUNT_NOT_FOUND':
        return isArabic
            ? 'لا يوجد حساب مطابق للبيانات المدخلة.'
            : 'No matching account was found.';
      case 'PHONE_INVALID':
        return isArabic
            ? 'صيغة رقم الهاتف غير صحيحة.'
            : 'Invalid phone number format.';
      case 'PASSWORD_RESET_INVALID':
        return isArabic
            ? 'تعذّر إعادة تعيين كلمة المرور. يرجى بدء الطلب من جديد.'
            : 'Password reset session is invalid. Please start again.';
      case 'NETWORK_ERROR':
      case 'NETWORK_OFFLINE':
      case 'CONNECTION_ERROR':
      case 'NO_INTERNET':
        return isArabic
            ? 'لا يوجد اتصال بالإنترنت. تحقق من الشبكة وحاول مرة أخرى.'
            : 'No internet connection. Please check your network and try again.';
      case 'TIMEOUT':
      case 'CONNECTION_TIMEOUT':
        return isArabic
            ? 'انتهت مهلة الاتصال بالخادم. يرجى المحاولة مرة أخرى.'
            : 'Connection timed out. Please try again.';
      default:
        return error.message;
    }
  }

  static String? validateRequired(
    String value,
    bool isArabic,
    String labelAr,
    String labelEn,
  ) {
    if (value.trim().isEmpty) {
      return isArabic ? 'حقل $labelAr مطلوب.' : '$labelEn is required.';
    }
    return null;
  }

  static String? validatePassword(
    String value,
    bool isArabic, {
    int minLength = 8,
    String policyCode = 'medium',
  }) {
    if (value.isEmpty) {
      return isArabic ? 'كلمة المرور مطلوبة.' : 'Password is required.';
    }
    final code = policyCode.trim().toLowerCase();
    if (code == 'optional') {
      return null;
    }
    if (code == 'numeric') {
      if (!RegExp(r'^\d+$').hasMatch(value)) {
        return isArabic
            ? 'يجب أن تتكون كلمة المرور من أرقام فقط.'
            : 'Password must contain digits only.';
      }
      if (minLength > 0 && value.length < minLength) {
        return isArabic
            ? 'يجب أن تتكون كلمة المرور من $minLength أرقام على الأقل.'
            : 'Password must be at least $minLength digits.';
      }
      return null;
    }
    final effectiveMin = minLength > 0 ? minLength : 8;
    if (value.length < effectiveMin) {
      return isArabic
          ? 'يجب أن تتكون كلمة المرور من $effectiveMin أحرف على الأقل.'
          : 'Password must be at least $effectiveMin characters.';
    }
    if (code == 'medium') {
      final hasLetter = RegExp(r'[A-Za-z]').hasMatch(value);
      final hasDigit = RegExp(r'\d').hasMatch(value);
      if (!hasLetter || !hasDigit) {
        return isArabic
            ? 'يجب أن تحتوي كلمة المرور على حروف وأرقام.'
            : 'Password must include letters and numbers.';
      }
    } else if (code == 'complex') {
      final ok =
          RegExp(r'[a-z]').hasMatch(value) &&
          RegExp(r'[A-Z]').hasMatch(value) &&
          RegExp(r'\d').hasMatch(value) &&
          RegExp(r'[^A-Za-z\d]').hasMatch(value);
      if (!ok) {
        return isArabic
            ? 'يجب أن تحتوي كلمة المرور على حرف كبير وصغير ورقم ورمز.'
            : 'Password must include upper, lower, digit, and symbol.';
      }
    }
    return null;
  }
}
