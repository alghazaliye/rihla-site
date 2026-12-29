import 'package:flutter/widgets.dart';

/// Concise Arabic/English localization helper keeping RTL and LTR strictly accurate.
class AppStrings {
  const AppStrings(this.isArabic);
  final bool isArabic;

  static AppStrings of(BuildContext context) {
    final code = Localizations.localeOf(context).languageCode;
    return AppStrings(code == 'ar');
  }

  String t(String ar, String en) => isArabic ? ar : en;

  String get appName => t('هيّا نسافر', 'HAYYA NSAFFER');
  String get tagline => t('لا تلف.. قارن واحجز!', 'Compare & book with ease');

  String get navHome => t('الرئيسية', 'Home');
  String get navBookings => t('حجوزاتي', 'Bookings');
  String get navAccount => t('حسابي', 'Account');

  String get retry => t('إعادة المحاولة', 'Retry');
  String get cancel => t('إلغاء', 'Cancel');
  String get confirm => t('تأكيد', 'Confirm');
  String get save => t('حفظ', 'Save');
  String get close => t('إغلاق', 'Close');
  String get loading => t('جارٍ التحميل...', 'Loading...');
  String get offlineBanner => t(
    'انقطع الاتصال بالإنترنت — تحقق من الشبكة.',
    'You are offline — check your connection.',
  );
}
