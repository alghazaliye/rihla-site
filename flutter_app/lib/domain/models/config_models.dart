class AppStatusInfo {
  const AppStatusInfo({
    this.maintenanceMode = false,
    this.maintenanceMessage = '',
    this.appName = 'هيّا نسافر',
  });

  final bool maintenanceMode;
  final String maintenanceMessage;
  final String appName;
}

class AppVersionInfo {
  const AppVersionInfo({
    this.updateType = 'none',
    this.latestVersion = '',
    this.updateMessage = '',
    this.updateUrl,
    this.forceUpdate = false,
  });

  final String updateType;
  final String latestVersion;
  final String updateMessage;
  final String? updateUrl;
  final bool forceUpdate;

  bool get isForced => forceUpdate || updateType.toLowerCase() == 'forced';
  bool get isOptional => !isForced && updateType.toLowerCase() == 'optional';
}

class AppRemoteSettings {
  const AppRemoteSettings({
    this.appName = 'هيّا نسافر',
    this.introText = '',
    this.supportEmail = '',
    this.supportPhone = '',
    this.privacyUrl,
    this.termsUrl,
    this.playStoreUrl,
    this.allowGuestBrowsing = true,
    this.showSupportContact = true,
    this.maintenanceMode = false,
    this.maintenanceMessage = '',
    this.seatMapMaxColumns = 4,
    this.seatMapShowLegend = true,
    this.seatMapShowPrices = true,
  });

  final String appName;
  final String introText;
  final String supportEmail;
  final String supportPhone;
  final String? privacyUrl;
  final String? termsUrl;
  final String? playStoreUrl;
  final bool allowGuestBrowsing;
  final bool showSupportContact;
  final bool maintenanceMode;
  final String maintenanceMessage;
  final int seatMapMaxColumns;
  final bool seatMapShowLegend;
  final bool seatMapShowPrices;
}

class HomeBannerItem {
  const HomeBannerItem({
    required this.id,
    required this.titleAr,
    this.titleEn = '',
    this.bodyAr = '',
    this.bodyEn = '',
    this.imageUrl,
    this.linkUrl,
  });

  final String id;
  final String titleAr;
  final String titleEn;
  final String bodyAr;
  final String bodyEn;
  final String? imageUrl;
  final String? linkUrl;

  String localizedTitle(bool isArabic) =>
      isArabic ? (titleAr.isNotEmpty ? titleAr : titleEn) : (titleEn.isNotEmpty ? titleEn : titleAr);

  String localizedBody(bool isArabic) =>
      isArabic ? (bodyAr.isNotEmpty ? bodyAr : bodyEn) : (bodyEn.isNotEmpty ? bodyEn : bodyAr);
}

class UserSessionItem {
  const UserSessionItem({
    required this.id,
    required this.deviceName,
    required this.ipAddress,
    required this.lastActiveAt,
    required this.isCurrent,
  });

  final String id;
  final String deviceName;
  final String ipAddress;
  final String lastActiveAt;
  final bool isCurrent;

  factory UserSessionItem.fromJson(Map<String, dynamic> json) => UserSessionItem(
        id: (json['id'] ?? '').toString(),
        deviceName: (json['device_name'] ?? json['user_agent'] ?? 'جهاز').toString(),
        ipAddress: (json['ip_address'] ?? '').toString(),
        lastActiveAt: (json['last_active_at'] ?? json['created_at'] ?? '').toString(),
        isCurrent: json['is_current'] == true || json['is_current'] == 1,
      );
}

class TrustedDeviceItem {
  const TrustedDeviceItem({
    required this.id,
    required this.deviceName,
    required this.trusted,
    required this.lastSeenAt,
  });

  final String id;
  final String deviceName;
  final bool trusted;
  final String lastSeenAt;

  factory TrustedDeviceItem.fromJson(Map<String, dynamic> json) => TrustedDeviceItem(
        id: (json['device_id'] ?? json['id'] ?? '').toString(),
        deviceName: (json['device_name'] ?? json['label'] ?? 'جهاز').toString(),
        trusted: json['is_trusted'] == true || json['is_trusted'] == 1,
        lastSeenAt: (json['last_seen_at'] ?? json['created_at'] ?? '').toString(),
      );
}

class CmsPageItem {
  const CmsPageItem({
    required this.slug,
    required this.title,
    this.content = '',
  });

  final String slug;
  final String title;
  final String content;

  factory CmsPageItem.fromJson(Map<String, dynamic> json) => CmsPageItem(
        slug: (json['slug'] ?? '').toString(),
        title: (json['title_ar'] ?? json['title'] ?? '').toString(),
        content: (json['content_ar'] ?? json['content'] ?? json['body'] ?? '').toString(),
      );
}

class ContactChannelItem {
  const ContactChannelItem({
    required this.type,
    required this.label,
    required this.value,
  });

  final String type;
  final String label;
  final String value;

  factory ContactChannelItem.fromJson(Map<String, dynamic> json) => ContactChannelItem(
        type: (json['type'] ?? json['channel'] ?? 'info').toString(),
        label: (json['label_ar'] ?? json['label'] ?? '').toString(),
        value: (json['value'] ?? '').toString(),
      );
}

class TimezoneOption {
  const TimezoneOption({required this.id, required this.labelAr, required this.labelEn});
  final String id;
  final String labelAr;
  final String labelEn;

  String localizedLabel(bool isArabic) =>
      isArabic ? (labelAr.isNotEmpty ? labelAr : id) : (labelEn.isNotEmpty ? labelEn : id);
}

class AppSectionItem {
  const AppSectionItem({
    required this.sectionKey,
    required this.titleAr,
    this.titleEn = '',
    this.isVisible = true,
    this.showOnHome = true,
    this.showInNav = true,
    this.sortOrder = 0,
  });

  final String sectionKey;
  final String titleAr;
  final String titleEn;
  final bool isVisible;
  final bool showOnHome;
  final bool showInNav;
  final int sortOrder;

  String localizedTitle(bool isArabic) =>
      isArabic ? (titleAr.isNotEmpty ? titleAr : titleEn) : (titleEn.isNotEmpty ? titleEn : titleAr);

  factory AppSectionItem.fromJson(Map<String, dynamic> json) => AppSectionItem(
        sectionKey: (json['section_key'] ?? json['key'] ?? '').toString().toLowerCase(),
        titleAr: (json['title_ar'] ?? json['title'] ?? '').toString(),
        titleEn: (json['title_en'] ?? '').toString(),
        isVisible: json['is_visible'] == null ? true : _cfgBool(json['is_visible']),
        showOnHome: json['show_on_home'] == null ? true : _cfgBool(json['show_on_home']),
        showInNav: json['show_in_nav'] == null ? true : _cfgBool(json['show_in_nav']),
        sortOrder: int.tryParse((json['sort_order'] ?? '0').toString()) ?? 0,
      );
}

class ContactBranchItem {
  const ContactBranchItem({
    required this.name,
    this.address = '',
    this.phone = '',
    this.workingHours = '',
  });

  final String name;
  final String address;
  final String phone;
  final String workingHours;

  factory ContactBranchItem.fromJson(Map<String, dynamic> json) => ContactBranchItem(
        name: (json['name_ar'] ?? json['name'] ?? json['title'] ?? '').toString(),
        address: (json['address_ar'] ?? json['address'] ?? '').toString(),
        phone: (json['phone'] ?? '').toString(),
        workingHours: (json['working_hours_ar'] ?? json['working_hours'] ?? '').toString(),
      );
}

class UserActivityItem {
  const UserActivityItem({
    required this.id,
    required this.action,
    required this.description,
    required this.createdAt,
  });

  final String id;
  final String action;
  final String description;
  final String createdAt;

  factory UserActivityItem.fromJson(Map<String, dynamic> json) => UserActivityItem(
        id: (json['id'] ?? '').toString(),
        action: (json['action'] ?? '').toString(),
        description: (json['description'] ?? json['details'] ?? json['action'] ?? '').toString(),
        createdAt: (json['created_at'] ?? '').toString(),
      );
}

class CustomerSavedProfile {
  const CustomerSavedProfile({
    this.fullNameAr = '',
    this.fullNameEn = '',
    this.gender = 'male',
    this.phoneCountryCode = '+967',
    this.phone = '',
    this.passportNumber = '',
    this.nationality = '',
    this.birthDate = '',
  });

  final String fullNameAr;
  final String fullNameEn;
  final String gender;
  final String phoneCountryCode;
  final String phone;
  final String passportNumber;
  final String nationality;
  final String birthDate;

  factory CustomerSavedProfile.fromJson(Map<String, dynamic> json) => CustomerSavedProfile(
        fullNameAr: (json['full_name_ar'] ?? '').toString(),
        fullNameEn: (json['full_name_en'] ?? '').toString(),
        gender: (json['gender'] ?? 'male').toString(),
        phoneCountryCode: (json['phone_country_code'] ?? '+967').toString(),
        phone: (json['phone'] ?? '').toString(),
        passportNumber: (json['passport_number'] ?? '').toString(),
        nationality: (json['nationality'] ?? json['nationality_code'] ?? '').toString(),
        birthDate: (json['birth_date'] ?? '').toString(),
      );

  Map<String, dynamic> toJson() => {
        'full_name_ar': fullNameAr.trim(),
        'full_name_en': fullNameEn.trim(),
        'gender': gender,
        'phone_country_code': phoneCountryCode.trim(),
        'phone': phone.trim(),
        'passport_number': passportNumber.trim(),
        'nationality': nationality.trim(),
        'birth_date': birthDate.trim(),
      };
}

class RegistrationSettings {
  const RegistrationSettings({
    this.passwordMinLength = 8,
    this.emailRequired = true,
    this.phoneRequired = true,
  });

  final int passwordMinLength;
  final bool emailRequired;
  final bool phoneRequired;
}

/// إعدادات تسجيل الدخول باستخدام Google كما تظهر للتطبيق (بلا أسرار).
///
/// `enabled` من الخادم يعني بالفعل أن الخدمة مفعّلة **وأن Web Client ID مضبوط**،
/// لذا يكفي هذا الحقل لإظهار الزر. `webClientId` يُمرَّر إلى حزمة Google كـ
/// `serverClientId` حتى يعود رمز التعريف (id_token) بجهة إصدار يقبلها الخادم.
class GoogleAuthConfig {
  const GoogleAuthConfig({
    this.enabled = false,
    this.showApp = false,
    this.webClientId = '',
    this.registrationEnabled = true,
    this.buttonTextAr = '',
    this.buttonTextEn = '',
  });

  final bool enabled;
  final bool showApp;
  final String webClientId;
  final bool registrationEnabled;
  final String buttonTextAr;
  final String buttonTextEn;

  /// هل يمكن إظهار الزر في التطبيق؟
  bool get canShow => enabled && showApp && webClientId.isNotEmpty;

  String localizedButtonText(bool isArabic) => isArabic
      ? (buttonTextAr.isNotEmpty ? buttonTextAr : 'المتابعة باستخدام Google')
      : (buttonTextEn.isNotEmpty ? buttonTextEn : 'Continue with Google');

  factory GoogleAuthConfig.fromJson(Map<String, dynamic> json) => GoogleAuthConfig(
        enabled: _cfgBool(json['enabled']),
        showApp: _cfgBool(json['show_app']),
        webClientId: (json['web_client_id'] ?? '').toString(),
        registrationEnabled: json['registration_enabled'] == null
            ? true
            : _cfgBool(json['registration_enabled']),
        buttonTextAr: (json['button_text_ar'] ?? '').toString(),
        buttonTextEn: (json['button_text_en'] ?? '').toString(),
      );
}

/// نتيجة محاولة الدخول باستخدام Google: إما مستخدم مُصادَق، أو طلب تحقق OTP.
class GoogleLoginOutcome {
  const GoogleLoginOutcome({
    required this.otpRequired,
    this.challengeId = '',
    this.user,
  });

  final bool otpRequired;
  final String challengeId;
  final UserProfile? user;
}

class PassengerFieldRule {
  const PassengerFieldRule({
    required this.key,
    required this.labelAr,
    this.labelEn = '',
    this.required = false,
    this.visible = true,
  });

  final String key;
  final String labelAr;
  final String labelEn;
  final bool required;
  final bool visible;

  String localizedLabel(bool isArabic) =>
      isArabic ? (labelAr.isNotEmpty ? labelAr : key) : (labelEn.isNotEmpty ? labelEn : labelAr);

  factory PassengerFieldRule.fromJson(Map<String, dynamic> json) => PassengerFieldRule(
        key: (json['field_key'] ?? json['key'] ?? json['name'] ?? '').toString(),
        labelAr: (json['label_ar'] ?? json['label'] ?? '').toString(),
        labelEn: (json['label_en'] ?? '').toString(),
        required: _cfgBool(json['is_required'] ?? json['required']),
        visible: json['is_visible'] == null ? true : _cfgBool(json['is_visible']),
      );
}

bool _cfgBool(Object? v) {
  if (v is bool) return v;
  if (v is num) return v != 0;
  final s = (v ?? '').toString().trim().toLowerCase();
  return s == '1' || s == 'true' || s == 'yes';
}
