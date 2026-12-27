class Validators {
  Validators._();

  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final _phoneRegex = RegExp(r'^[0-9]{7,15}$');

  static bool isValidEmail(String value) => _emailRegex.hasMatch(value.trim());

  static bool isValidPhone(String value) {
    final digits = value.replaceAll(RegExp(r'[\s\-\(\)]'), '');
    return _phoneRegex.hasMatch(digits);
  }

  static String? validateRequired(String value, bool isArabic, String labelAr, String labelEn) {
    if (value.trim().isEmpty) {
      return isArabic ? 'حقل $labelAr مطلوب.' : '$labelEn is required.';
    }
    return null;
  }

  static String? validatePassword(String value, bool isArabic, {int minLength = 8}) {
    if (value.length < minLength) {
      return isArabic
          ? 'يجب أن تتكون كلمة المرور من $minLength أحرف على الأقل.'
          : 'Password must be at least $minLength characters.';
    }
    return null;
  }
}
