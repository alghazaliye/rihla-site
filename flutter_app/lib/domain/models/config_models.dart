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

class SplashDisplaySettings {
  const SplashDisplaySettings({
    this.displayPolicy = 'every_launch',
    this.maxTotalMs = 8000,
    this.allowSkip = true,
    this.bgColor = '#0B2D5D',
    this.scaleMode = 'cover',
    this.focalPoint = 'center',
    this.showLogo = true,
    this.showText = true,
    this.showLoader = true,
    this.transitionType = 'fade',
    this.fallbackLogoPath,
    this.fallbackImagePath,
  });

  final String displayPolicy;
  final int maxTotalMs;
  final bool allowSkip;
  final String bgColor;
  final String scaleMode;
  final String focalPoint;
  final bool showLogo;
  final bool showText;
  final bool showLoader;
  final String transitionType;
  final String? fallbackLogoPath;
  final String? fallbackImagePath;

  factory SplashDisplaySettings.fromJson(Map<String, dynamic> json) {
    final policyRaw = (json['display_policy'] ?? json['splash_display_policy'] ?? 'every_launch')
        .toString()
        .trim()
        .toLowerCase();
    const validPolicies = {
      'every_launch',
      'once_per_session',
      'daily',
      'first_launch',
      'campaign_only',
    };
    return SplashDisplaySettings(
      displayPolicy: validPolicies.contains(policyRaw) ? policyRaw : 'every_launch',
      maxTotalMs: _cfgInt(json['max_total_ms'] ?? json['splash_max_total_ms'], 8000).clamp(1500, 20000),
      allowSkip: json['allow_skip'] == null && json['splash_allow_skip'] == null
          ? true
          : _cfgBool(json['allow_skip'] ?? json['splash_allow_skip']),
      bgColor: _cfgHex(json['bg_color'] ?? json['splash_bg_color'], '#0B2D5D'),
      scaleMode: _cfgScaleMode(json['scale_mode'] ?? json['splash_scale_mode']),
      focalPoint: _cfgFocalPoint(json['focal_point'] ?? json['splash_focal_point']),
      showLogo: json['show_logo'] == null && json['splash_show_logo'] == null
          ? true
          : _cfgBool(json['show_logo'] ?? json['splash_show_logo']),
      showText: json['show_text'] == null && json['splash_show_text'] == null
          ? true
          : _cfgBool(json['show_text'] ?? json['splash_show_text']),
      showLoader: json['show_loader'] == null && json['splash_show_loader'] == null
          ? true
          : _cfgBool(json['show_loader'] ?? json['splash_show_loader']),
      transitionType: _cfgTransition(json['transition_type'] ?? json['splash_transition_type']),
      fallbackLogoPath: _cfgNullableStr(json['fallback_logo_path'] ?? json['splash_logo_path']),
      fallbackImagePath: _cfgNullableStr(json['fallback_image_path'] ?? json['splash_image_path']),
    );
  }

  Map<String, dynamic> toJson() => {
        'display_policy': displayPolicy,
        'max_total_ms': maxTotalMs,
        'allow_skip': allowSkip,
        'bg_color': bgColor,
        'scale_mode': scaleMode,
        'focal_point': focalPoint,
        'show_logo': showLogo,
        'show_text': showText,
        'show_loader': showLoader,
        'transition_type': transitionType,
        'fallback_logo_path': fallbackLogoPath,
        'fallback_image_path': fallbackImagePath,
      };
}

class SplashPolicyEvaluator {
  SplashPolicyEvaluator._();

  /// Determines whether dynamic splash media slides should play on this launch.
  static bool shouldShowDynamicSlides({
    required SplashDisplaySettings policy,
    required bool hasActiveSlides,
    required bool shownInCurrentSession,
    required DateTime? lastShownAt,
    required DateTime now,
  }) {
    if (!hasActiveSlides) return false;
    switch (policy.displayPolicy) {
      case 'once_per_session':
        return !shownInCurrentSession;
      case 'daily':
        if (lastShownAt == null) return true;
        return lastShownAt.year != now.year ||
            lastShownAt.month != now.month ||
            lastShownAt.day != now.day;
      case 'first_launch':
        return lastShownAt == null;
      case 'campaign_only':
        return hasActiveSlides;
      case 'every_launch':
      default:
        return true;
    }
  }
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
    this.logoPath,
    this.splashLogoPath,
    this.splashImagePath,
    this.splashPolicy = const SplashDisplaySettings(),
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
  final String? logoPath;
  final String? splashLogoPath;
  final String? splashImagePath;
  final SplashDisplaySettings splashPolicy;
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
    this.ctaTextAr = '',
    this.ctaTextEn = '',
    this.imageUrl,
    this.linkUrl,
    this.elementType = 'banner',
    this.category = 'hero_banner',
    this.placement = 'home_hero',
    this.startsAt,
    this.endsAt,
    this.durationMs = 3500,
    this.scaleMode = 'cover',
    this.focalPoint = 'center',
    this.showLogo = true,
    this.showText = true,
    this.showLoader = true,
    this.textColor = '#FFFFFF',
    this.overlayOpacity = 30,
    this.transitionType = 'fade',
    this.isVisible = true,
    this.sortOrder = 0,
  });

  final String id;
  final String titleAr;
  final String titleEn;
  final String bodyAr;
  final String bodyEn;
  final String ctaTextAr;
  final String ctaTextEn;
  final String? imageUrl;
  final String? linkUrl;
  final String elementType;
  final String category;
  final String placement;
  final String? startsAt;
  final String? endsAt;
  final int durationMs;
  final String scaleMode;
  final String focalPoint;
  final bool showLogo;
  final bool showText;
  final bool showLoader;
  final String textColor;
  final int overlayOpacity;
  final String transitionType;
  final bool isVisible;
  final int sortOrder;

  bool get isSplash => category == 'splash';
  bool get isHeroBanner => category == 'hero_banner';
  bool get isHomeAd => category == 'home_ad';
  bool get isOffer => category == 'offer_campaign';
  bool get hasImage => imageUrl != null && imageUrl!.trim().isNotEmpty;

  String localizedTitle(bool isArabic) =>
      isArabic ? (titleAr.isNotEmpty ? titleAr : titleEn) : (titleEn.isNotEmpty ? titleEn : titleAr);

  String localizedBody(bool isArabic) =>
      isArabic ? (bodyAr.isNotEmpty ? bodyAr : bodyEn) : (bodyEn.isNotEmpty ? bodyEn : bodyAr);

  String localizedCta(bool isArabic) =>
      isArabic ? (ctaTextAr.isNotEmpty ? ctaTextAr : ctaTextEn) : (ctaTextEn.isNotEmpty ? ctaTextEn : ctaTextAr);

  /// Checks visibility and optional start/end publishing schedule window.
  bool isScheduleActive(DateTime now) {
    if (!isVisible) return false;
    final start = _cfgParseDate(startsAt);
    if (start != null && start.isAfter(now)) return false;
    final end = _cfgParseDate(endsAt);
    if (end != null && end.isBefore(now)) return false;
    return true;
  }

  factory HomeBannerItem.fromJson(Map<String, dynamic> json) {
    final elType = (json['element_type'] ?? 'banner').toString().trim().toLowerCase();
    final rawCat = (json['category'] ?? '').toString().trim().toLowerCase();
    const validCats = {'splash', 'hero_banner', 'home_ad', 'offer_campaign', 'extra'};
    final category = validCats.contains(rawCat)
        ? rawCat
        : (elType == 'banner' ? 'hero_banner' : 'extra');
    final rawPlace = (json['placement'] ?? '').toString().trim().toLowerCase();
    final placement = rawPlace.isNotEmpty
        ? rawPlace
        : (category == 'splash'
            ? 'splash_fullscreen'
            : category == 'home_ad'
                ? 'home_after_search'
                : category == 'offer_campaign'
                    ? 'offers_section'
                    : category == 'hero_banner'
                        ? 'home_hero'
                        : 'general');

    return HomeBannerItem(
      id: (json['id'] ?? '').toString(),
      titleAr: (json['title_ar'] ?? json['title'] ?? '').toString(),
      titleEn: (json['title_en'] ?? '').toString(),
      bodyAr: (json['body_ar'] ?? json['body'] ?? '').toString(),
      bodyEn: (json['body_en'] ?? '').toString(),
      ctaTextAr: (json['cta_text_ar'] ?? '').toString(),
      ctaTextEn: (json['cta_text_en'] ?? '').toString(),
      imageUrl: _cfgNullableStr(json['image_path'] ?? json['image_url']),
      linkUrl: _cfgNullableStr(json['link_url'] ?? json['link_target']),
      elementType: elType.isEmpty ? 'banner' : elType,
      category: category,
      placement: placement,
      startsAt: _cfgNullableStr(json['starts_at']),
      endsAt: _cfgNullableStr(json['ends_at']),
      durationMs: _cfgInt(json['duration_ms'], 3500).clamp(1000, 15000),
      scaleMode: _cfgScaleMode(json['scale_mode']),
      focalPoint: _cfgFocalPoint(json['focal_point']),
      showLogo: json['show_logo'] == null ? true : _cfgBool(json['show_logo']),
      showText: json['show_text'] == null ? true : _cfgBool(json['show_text']),
      showLoader: json['show_loader'] == null ? true : _cfgBool(json['show_loader']),
      textColor: _cfgHex(json['text_color'], '#FFFFFF'),
      overlayOpacity: _cfgInt(json['overlay_opacity'], 30).clamp(0, 90),
      transitionType: _cfgTransition(json['transition_type']),
      isVisible: json['is_visible'] == null ? true : _cfgBool(json['is_visible']),
      sortOrder: _cfgInt(json['sort_order'], 0),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title_ar': titleAr,
        'title_en': titleEn,
        'body_ar': bodyAr,
        'body_en': bodyEn,
        'cta_text_ar': ctaTextAr,
        'cta_text_en': ctaTextEn,
        'image_path': imageUrl,
        'link_url': linkUrl,
        'element_type': elementType,
        'category': category,
        'placement': placement,
        'starts_at': startsAt,
        'ends_at': endsAt,
        'duration_ms': durationMs,
        'scale_mode': scaleMode,
        'focal_point': focalPoint,
        'show_logo': showLogo,
        'show_text': showText,
        'show_loader': showLoader,
        'text_color': textColor,
        'overlay_opacity': overlayOpacity,
        'transition_type': transitionType,
        'is_visible': isVisible,
        'sort_order': sortOrder,
      };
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

int _cfgInt(Object? v, int fallback) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse((v ?? '').toString().trim()) ?? fallback;
}

String? _cfgNullableStr(Object? v) {
  final s = (v ?? '').toString().trim();
  if (s.isEmpty || s.toLowerCase() == 'null') return null;
  return s;
}

String _cfgHex(Object? v, String fallback) {
  final s = (v ?? '').toString().trim();
  return RegExp(r'^#[0-9a-fA-F]{3,8}$').hasMatch(s) ? s : fallback;
}

String _cfgScaleMode(Object? v) {
  final s = (v ?? '').toString().trim().toLowerCase();
  const valid = {'cover', 'contain', 'fill', 'full_screen'};
  return valid.contains(s) ? s : 'cover';
}

String _cfgFocalPoint(Object? v) {
  final s = (v ?? '').toString().trim().toLowerCase();
  const valid = {'center', 'top', 'bottom', 'left', 'right', 'top_center', 'bottom_center'};
  return valid.contains(s) ? s : 'center';
}

String _cfgTransition(Object? v) {
  final s = (v ?? '').toString().trim().toLowerCase();
  const valid = {'fade', 'slide', 'zoom', 'none'};
  return valid.contains(s) ? s : 'fade';
}

DateTime? _cfgParseDate(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  final normalized = raw.trim().replaceFirst(' ', 'T');
  return DateTime.tryParse(normalized);
}
