class TrustedDevicePolicy {
  const TrustedDevicePolicy({
    this.trustedDevicesEnabled = false,
    this.trustDays = 30,
    this.sessionDays = 30,
    this.requireOtpNewDevice = false,
    this.reverifyOnSecurityEvent = true,
  });

  final bool trustedDevicesEnabled;
  final int trustDays;
  final int sessionDays;
  final bool requireOtpNewDevice;
  final bool reverifyOnSecurityEvent;

  factory TrustedDevicePolicy.fromJson(Map<String, dynamic> json) =>
      TrustedDevicePolicy(
        trustedDevicesEnabled: _cfgBool(json['trusted_devices_enabled']),
        trustDays: _cfgInt(json['trust_days'], 30).clamp(1, 365),
        sessionDays: _cfgInt(json['session_days'], 30).clamp(1, 365),
        requireOtpNewDevice: _cfgBool(json['require_otp_new_device']),
        reverifyOnSecurityEvent: json['reverify_on_security_event'] == null
            ? true
            : _cfgBool(json['reverify_on_security_event']),
      );
}

class DeviceStatusResult {
  const DeviceStatusResult({
    required this.deviceIdentifier,
    this.known = false,
    this.trusted = false,
    this.blocked = false,
    this.trustExpiresAt,
    this.requiresOtp = false,
    this.policy = const TrustedDevicePolicy(),
  });

  final String deviceIdentifier;
  final bool known;
  final bool trusted;
  final bool blocked;
  final String? trustExpiresAt;
  final bool requiresOtp;
  final TrustedDevicePolicy policy;

  factory DeviceStatusResult.fromJson(Map<String, dynamic> json) {
    final statusMap = json['status'] is Map<String, dynamic>
        ? json['status'] as Map<String, dynamic>
        : json;
    final policyMap = statusMap['policy'] is Map<String, dynamic>
        ? statusMap['policy'] as Map<String, dynamic>
        : const <String, dynamic>{};
    return DeviceStatusResult(
      deviceIdentifier: (statusMap['device_identifier'] ?? '').toString(),
      known: _cfgBool(statusMap['known']),
      trusted: _cfgBool(statusMap['trusted']),
      blocked: _cfgBool(statusMap['blocked']),
      trustExpiresAt: _cfgNullableStr(statusMap['trust_expires_at']),
      requiresOtp: _cfgBool(statusMap['requires_otp']),
      policy: TrustedDevicePolicy.fromJson(policyMap),
    );
  }
}

class AppStatusInfo {
  const AppStatusInfo({
    this.maintenanceMode = false,
    this.maintenanceMessage = '',
    this.appName = 'هيّا نسافر',
    this.serverTimeUtc,
    this.trustedDevicePolicy = const TrustedDevicePolicy(),
  });

  final bool maintenanceMode;
  final String maintenanceMessage;
  final String appName;
  final String? serverTimeUtc;
  final TrustedDevicePolicy trustedDevicePolicy;

  factory AppStatusInfo.fromJson(Map<String, dynamic> json) {
    final policyMap = json['trusted_device_policy'] is Map<String, dynamic>
        ? json['trusted_device_policy'] as Map<String, dynamic>
        : const <String, dynamic>{};
    return AppStatusInfo(
      maintenanceMode: _cfgBool(json['maintenance_mode']),
      maintenanceMessage: (json['maintenance_message'] ?? '').toString(),
      appName: (json['app_name'] ?? 'هيّا نسافر').toString(),
      serverTimeUtc: _cfgNullableStr(json['server_time_utc']),
      trustedDevicePolicy: TrustedDevicePolicy.fromJson(policyMap),
    );
  }
}

class AppVersionInfo {
  const AppVersionInfo({
    this.updateType = 'none',
    this.latestVersion = '',
    this.latestBuildNumber = 0,
    this.minSupportedVersion = '',
    this.minBuildNumber = 0,
    this.updateMessage = '',
    this.updateUrl,
    this.forceUpdate = false,
  });

  final String updateType;
  final String latestVersion;
  final int latestBuildNumber;
  final String minSupportedVersion;
  final int minBuildNumber;
  final String updateMessage;
  final String? updateUrl;
  final bool forceUpdate;

  bool get isForced => forceUpdate || updateType.toLowerCase() == 'forced';
  bool get isOptional => !isForced && updateType.toLowerCase() == 'optional';

  /// Returns true only when the server enforces an update AND the running
  /// app version/build is actually older than the minimum supported release
  /// (or when no minimum version/build constraint was specified).
  bool requiresForcedUpdate({
    required String currentVersion,
    required int currentBuildNumber,
  }) {
    if (!isForced) return false;
    final hasMinVersion = minSupportedVersion.trim().isNotEmpty;
    final hasMinBuild = minBuildNumber > 0;
    if (!hasMinVersion && !hasMinBuild) {
      return true;
    }
    if (hasMinBuild && currentBuildNumber > 0 && currentBuildNumber < minBuildNumber) {
      return true;
    }
    if (hasMinVersion && currentVersion.trim().isNotEmpty) {
      final cmp = _compareSemver(currentVersion.trim(), minSupportedVersion.trim());
      if (cmp < 0) return true;
    }
    return false;
  }

  static int _compareSemver(String a, String b) {
    final pa = a
        .split(RegExp(r'[^0-9]+'))
        .where((s) => s.isNotEmpty)
        .map((s) => int.tryParse(s) ?? 0)
        .toList();
    final pb = b
        .split(RegExp(r'[^0-9]+'))
        .where((s) => s.isNotEmpty)
        .map((s) => int.tryParse(s) ?? 0)
        .toList();
    final len = pa.length > pb.length ? pa.length : pb.length;
    for (var i = 0; i < len; i++) {
      final va = i < pa.length ? pa[i] : 0;
      final vb = i < pb.length ? pb[i] : 0;
      if (va != vb) return va.compareTo(vb);
    }
    return 0;
  }

  factory AppVersionInfo.fromJson(Map<String, dynamic> json) {
    final v = json['version'] is Map<String, dynamic>
        ? json['version'] as Map<String, dynamic>
        : json;
    return AppVersionInfo(
      updateType: (v['update_type'] ?? 'none').toString(),
      latestVersion: (v['latest_version'] ?? '').toString(),
      latestBuildNumber: _cfgInt(v['latest_build_number'], 0),
      minSupportedVersion: (v['min_supported_version'] ?? '').toString(),
      minBuildNumber: _cfgInt(v['min_build_number'], 0),
      updateMessage: (v['update_message'] ?? v['message'] ?? '').toString(),
      updateUrl: _cfgNullableStr(v['update_url']),
      forceUpdate: _cfgBool(v['force_update']),
    );
  }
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
    final policyRaw =
        (json['display_policy'] ??
                json['splash_display_policy'] ??
                'every_launch')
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
      displayPolicy: validPolicies.contains(policyRaw)
          ? policyRaw
          : 'every_launch',
      maxTotalMs: _cfgInt(
        json['max_total_ms'] ?? json['splash_max_total_ms'],
        8000,
      ).clamp(1500, 20000),
      allowSkip: json['allow_skip'] == null && json['splash_allow_skip'] == null
          ? true
          : _cfgBool(json['allow_skip'] ?? json['splash_allow_skip']),
      bgColor: _cfgHex(json['bg_color'] ?? json['splash_bg_color'], '#0B2D5D'),
      scaleMode: _cfgScaleMode(json['scale_mode'] ?? json['splash_scale_mode']),
      focalPoint: _cfgFocalPoint(
        json['focal_point'] ?? json['splash_focal_point'],
      ),
      showLogo: json['show_logo'] == null && json['splash_show_logo'] == null
          ? true
          : _cfgBool(json['show_logo'] ?? json['splash_show_logo']),
      showText: json['show_text'] == null && json['splash_show_text'] == null
          ? true
          : _cfgBool(json['show_text'] ?? json['splash_show_text']),
      showLoader:
          json['show_loader'] == null && json['splash_show_loader'] == null
          ? true
          : _cfgBool(json['show_loader'] ?? json['splash_show_loader']),
      transitionType: _cfgTransition(
        json['transition_type'] ?? json['splash_transition_type'],
      ),
      fallbackLogoPath: _cfgNullableStr(
        json['fallback_logo_path'] ?? json['splash_logo_path'],
      ),
      fallbackImagePath: _cfgNullableStr(
        json['fallback_image_path'] ?? json['splash_image_path'],
      ),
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
    this.primaryColor,
    this.secondaryColor,
    this.backgroundColor,
    this.supportEmail = '',
    this.supportPhone = '',
    this.privacyUrl,
    this.termsUrl,
    this.playStoreUrl,
    this.logoPath,
    this.splashLogoPath,
    this.splashImagePath,
    this.splashPolicy = const SplashDisplaySettings(),
    this.defaultLanguage = 'ar',
    this.allowGuestBrowsing = true,
    this.pushNotificationsEnabled = true,
    this.showSupportContact = true,
    this.apiVersion = 'v1',
    this.connectTimeoutSeconds = 20,
    this.responseTimeoutSeconds = 25,
    this.maintenanceMode = false,
    this.maintenanceMessage = '',
    this.seatMapStyle = 'compact',
    this.seatMapTemplate = 'mobile_compact',
    this.seatMapOrientation = 'portrait',
    this.seatMapMaxColumns = 4,
    this.seatMapShowLegend = true,
    this.seatMapShowPrices = true,
    this.seatMapShowGender = true,
    this.seatMapShowVehicleShell = false,
    this.seatNumberingVisible = true,
    this.seatNumberingFormat = 'western',
    this.seatNumberingPrefix = '',
    this.seatNumberingStart = 1,
    this.seatNumberingOrder = 'row_major',
    this.seatNumberingShowRowLabel = false,
  });

  final String appName;
  final String introText;
  final String? primaryColor;
  final String? secondaryColor;
  final String? backgroundColor;
  final String supportEmail;
  final String supportPhone;
  final String? privacyUrl;
  final String? termsUrl;
  final String? playStoreUrl;
  final String? logoPath;
  final String? splashLogoPath;
  final String? splashImagePath;
  final SplashDisplaySettings splashPolicy;
  final String defaultLanguage;
  final bool allowGuestBrowsing;
  final bool pushNotificationsEnabled;
  final bool showSupportContact;
  final String apiVersion;
  final int connectTimeoutSeconds;
  final int responseTimeoutSeconds;
  final bool maintenanceMode;
  final String maintenanceMessage;
  final String seatMapStyle;
  final String seatMapTemplate;
  final String seatMapOrientation;
  final int seatMapMaxColumns;
  final bool seatMapShowLegend;
  final bool seatMapShowPrices;
  final bool seatMapShowGender;
  final bool seatMapShowVehicleShell;
  final bool seatNumberingVisible;
  final String seatNumberingFormat;
  final String seatNumberingPrefix;
  final int seatNumberingStart;
  final String seatNumberingOrder;
  final bool seatNumberingShowRowLabel;

  factory AppRemoteSettings.fromJson(Map<String, dynamic> json) {
    final s = json['settings'] is Map<String, dynamic>
        ? json['settings'] as Map<String, dynamic>
        : json;
    final splashPolicyMap = s['splash_policy'] is Map<String, dynamic>
        ? s['splash_policy'] as Map<String, dynamic>
        : s;
    final rawStyle = (s['seat_map_style'] ?? 'compact')
        .toString()
        .trim()
        .toLowerCase();
    final rawTemplate = (s['seat_map_template'] ?? 'mobile_compact')
        .toString()
        .trim()
        .toLowerCase();
    final rawOrient = (s['seat_map_orientation'] ?? 'portrait')
        .toString()
        .trim()
        .toLowerCase();
    final rawNumFmt = (s['seat_numbering_format'] ?? 'western')
        .toString()
        .trim()
        .toLowerCase();
    final rawNumOrder = (s['seat_numbering_order'] ?? 'row_major')
        .toString()
        .trim()
        .toLowerCase();
    final rawLang = (s['default_language'] ?? 'ar')
        .toString()
        .trim()
        .toLowerCase();

    return AppRemoteSettings(
      appName: (s['app_name'] ?? 'هيّا نسافر').toString(),
      introText: (s['intro_text'] ?? '').toString(),
      primaryColor: _cfgNullableHex(s['primary_color']),
      secondaryColor: _cfgNullableHex(s['secondary_color']),
      backgroundColor: _cfgNullableHex(s['background_color']),
      supportEmail: (s['support_email'] ?? '').toString(),
      supportPhone: (s['support_phone'] ?? '').toString(),
      privacyUrl: _cfgNullableStr(s['privacy_url']),
      termsUrl: _cfgNullableStr(s['terms_url']),
      playStoreUrl: _cfgNullableStr(s['play_store_url']),
      logoPath: _cfgNullableStr(s['logo_path']),
      splashLogoPath: _cfgNullableStr(s['splash_logo_path']),
      splashImagePath: _cfgNullableStr(s['splash_image_path']),
      splashPolicy: SplashDisplaySettings.fromJson(splashPolicyMap),
      defaultLanguage: rawLang == 'en' ? 'en' : 'ar',
      allowGuestBrowsing: s['allow_guest_browsing'] == null
          ? true
          : _cfgBool(s['allow_guest_browsing']),
      pushNotificationsEnabled: s['push_notifications_enabled'] == null
          ? true
          : _cfgBool(s['push_notifications_enabled']),
      showSupportContact: s['show_support_contact'] == null
          ? true
          : _cfgBool(s['show_support_contact']),
      apiVersion: (s['api_version'] ?? 'v1').toString(),
      connectTimeoutSeconds: _cfgInt(
        s['connect_timeout_seconds'],
        20,
      ).clamp(5, 90),
      responseTimeoutSeconds: _cfgInt(
        s['response_timeout_seconds'],
        25,
      ).clamp(5, 120),
      maintenanceMode: _cfgBool(s['maintenance_mode']),
      maintenanceMessage: (s['maintenance_message'] ?? '').toString(),
      seatMapStyle: const {'compact', 'grid', 'coach'}.contains(rawStyle)
          ? rawStyle
          : 'compact',
      seatMapTemplate:
          const {
            'web_like',
            'mobile_compact',
            'coach_shell',
          }.contains(rawTemplate)
          ? rawTemplate
          : 'mobile_compact',
      seatMapOrientation: rawOrient == 'landscape' ? 'landscape' : 'portrait',
      seatMapMaxColumns: _cfgInt(s['seat_map_max_columns'], 4).clamp(2, 6),
      seatMapShowLegend: s['seat_map_show_legend'] == null
          ? true
          : _cfgBool(s['seat_map_show_legend']),
      seatMapShowPrices: s['seat_map_show_prices'] == null
          ? true
          : _cfgBool(s['seat_map_show_prices']),
      seatMapShowGender: s['seat_map_show_gender'] == null
          ? true
          : _cfgBool(s['seat_map_show_gender']),
      seatMapShowVehicleShell: s['seat_map_show_vehicle_shell'] == null
          ? false
          : _cfgBool(s['seat_map_show_vehicle_shell']),
      seatNumberingVisible: s['seat_numbering_visible'] == null
          ? true
          : _cfgBool(s['seat_numbering_visible']),
      seatNumberingFormat: rawNumFmt == 'arabic' ? 'arabic' : 'western',
      seatNumberingPrefix: (s['seat_numbering_prefix'] ?? '').toString().trim(),
      seatNumberingStart: _cfgInt(s['seat_numbering_start'], 1).clamp(1, 999),
      seatNumberingOrder: rawNumOrder == 'column_major'
          ? 'column_major'
          : 'row_major',
      seatNumberingShowRowLabel: _cfgBool(s['seat_numbering_show_row_label']),
    );
  }
}

class VisaTypeOption {
  const VisaTypeOption({
    required this.id,
    required this.code,
    required this.nameAr,
    this.nameEn = '',
    this.requiresVisaNumber = false,
    this.isResident = false,
  });

  final String id;
  final String code;
  final String nameAr;
  final String nameEn;
  final bool requiresVisaNumber;
  final bool isResident;

  String localizedName(bool isArabic) => isArabic
      ? (nameAr.isNotEmpty ? nameAr : nameEn)
      : (nameEn.isNotEmpty ? nameEn : nameAr);

  factory VisaTypeOption.fromJson(Map<String, dynamic> json) => VisaTypeOption(
    id: (json['id'] ?? '').toString(),
    code: (json['code'] ?? '').toString(),
    nameAr: (json['name_ar'] ?? '').toString(),
    nameEn: (json['name_en'] ?? '').toString(),
    requiresVisaNumber: _cfgBool(json['requires_visa_number']),
    isResident: _cfgBool(json['is_resident']),
  );
}

class PassportRuleItem {
  const PassportRuleItem({
    this.countryCode = '',
    this.isEnabled = true,
    this.minLength = 5,
    this.maxLength = 20,
    this.allowedChars = '',
    this.regex = '',
    this.errorMessageAr = '',
    this.errorMessageEn = '',
  });

  final String countryCode;
  final bool isEnabled;
  final int minLength;
  final int maxLength;
  final String allowedChars;
  final String regex;
  final String errorMessageAr;
  final String errorMessageEn;

  factory PassportRuleItem.fromJson(Map<String, dynamic> json) =>
      PassportRuleItem(
        countryCode: (json['country_code'] ?? '').toString().toUpperCase(),
        isEnabled: json['is_enabled'] == null
            ? true
            : _cfgBool(json['is_enabled']),
        minLength: _cfgInt(json['min_length'], 5),
        maxLength: _cfgInt(json['max_length'], 20),
        allowedChars: (json['allowed_chars'] ?? '').toString(),
        regex: (json['regex'] ?? '').toString(),
        errorMessageAr: (json['error_message_ar'] ?? '').toString(),
        errorMessageEn: (json['error_message_en'] ?? '').toString(),
      );
}

class PassportRulesBundle {
  const PassportRulesBundle({
    this.general = const PassportRuleItem(),
    this.byCountry = const [],
  });

  final PassportRuleItem general;
  final List<PassportRuleItem> byCountry;

  PassportRuleItem ruleFor(String? countryCode) {
    final code = (countryCode ?? '').trim().toUpperCase();
    if (code.isNotEmpty) {
      for (final item in byCountry) {
        if (item.countryCode == code && item.isEnabled) return item;
      }
    }
    return general;
  }

  factory PassportRulesBundle.fromJson(Map<String, dynamic> json) {
    final rules = json['rules'] is Map<String, dynamic>
        ? json['rules'] as Map<String, dynamic>
        : json;
    final genMap = rules['general'] is Map<String, dynamic>
        ? rules['general'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final list = rules['by_country'] is List
        ? (rules['by_country'] as List)
              .whereType<Map<String, dynamic>>()
              .map(PassportRuleItem.fromJson)
              .toList()
        : const <PassportRuleItem>[];
    return PassportRulesBundle(
      general: PassportRuleItem.fromJson(genMap),
      byCountry: list,
    );
  }
}

class CurrencyOption {
  const CurrencyOption({
    required this.id,
    required this.code,
    required this.nameAr,
    this.symbolAr = '',
    this.decimalPlaces = 2,
  });

  final String id;
  final String code;
  final String nameAr;
  final String symbolAr;
  final int decimalPlaces;

  factory CurrencyOption.fromJson(Map<String, dynamic> json) => CurrencyOption(
    id: (json['id'] ?? '').toString(),
    code: (json['code'] ?? '').toString(),
    nameAr: (json['name_ar'] ?? '').toString(),
    symbolAr: (json['symbol_ar'] ?? '').toString(),
    decimalPlaces: _cfgInt(json['decimal_places'], 2),
  );
}

class StationOption {
  const StationOption({
    required this.id,
    required this.cityId,
    required this.nameAr,
    this.address = '',
    this.latitude,
    this.longitude,
  });

  final String id;
  final String cityId;
  final String nameAr;
  final String address;
  final double? latitude;
  final double? longitude;

  factory StationOption.fromJson(Map<String, dynamic> json) => StationOption(
    id: (json['id'] ?? '').toString(),
    cityId: (json['city_id'] ?? '').toString(),
    nameAr: (json['name_ar'] ?? '').toString(),
    address: (json['address'] ?? '').toString(),
    latitude: double.tryParse((json['latitude'] ?? '').toString()),
    longitude: double.tryParse((json['longitude'] ?? '').toString()),
  );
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

  String localizedTitle(bool isArabic) => isArabic
      ? (titleAr.isNotEmpty ? titleAr : titleEn)
      : (titleEn.isNotEmpty ? titleEn : titleAr);

  String localizedBody(bool isArabic) => isArabic
      ? (bodyAr.isNotEmpty ? bodyAr : bodyEn)
      : (bodyEn.isNotEmpty ? bodyEn : bodyAr);

  String localizedCta(bool isArabic) => isArabic
      ? (ctaTextAr.isNotEmpty ? ctaTextAr : ctaTextEn)
      : (ctaTextEn.isNotEmpty ? ctaTextEn : ctaTextAr);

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
    final elType = (json['element_type'] ?? 'banner')
        .toString()
        .trim()
        .toLowerCase();
    final rawCat = (json['category'] ?? '').toString().trim().toLowerCase();
    const validCats = {
      'splash',
      'hero_banner',
      'home_ad',
      'offer_campaign',
      'extra',
    };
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
      showLoader: json['show_loader'] == null
          ? true
          : _cfgBool(json['show_loader']),
      textColor: _cfgHex(json['text_color'], '#FFFFFF'),
      overlayOpacity: _cfgInt(json['overlay_opacity'], 30).clamp(0, 90),
      transitionType: _cfgTransition(json['transition_type']),
      isVisible: json['is_visible'] == null
          ? true
          : _cfgBool(json['is_visible']),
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

  factory UserSessionItem.fromJson(Map<String, dynamic> json) =>
      UserSessionItem(
        id: (json['id'] ?? '').toString(),
        deviceName: (json['device_name'] ?? json['user_agent'] ?? 'جهاز')
            .toString(),
        ipAddress: (json['ip_address'] ?? '').toString(),
        lastActiveAt: (json['last_active_at'] ?? json['created_at'] ?? '')
            .toString(),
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

  factory TrustedDeviceItem.fromJson(Map<String, dynamic> json) =>
      TrustedDeviceItem(
        id: (json['device_id'] ?? json['id'] ?? '').toString(),
        deviceName: (json['device_name'] ?? json['label'] ?? 'جهاز').toString(),
        trusted: json['is_trusted'] == true || json['is_trusted'] == 1,
        lastSeenAt: (json['last_seen_at'] ?? json['created_at'] ?? '')
            .toString(),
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
    content: (json['content_ar'] ?? json['content'] ?? json['body'] ?? '')
        .toString(),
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

  factory ContactChannelItem.fromJson(Map<String, dynamic> json) =>
      ContactChannelItem(
        type: (json['type'] ?? json['channel'] ?? 'info').toString(),
        label: (json['label_ar'] ?? json['label'] ?? '').toString(),
        value: (json['value'] ?? '').toString(),
      );
}

class TimezoneOption {
  const TimezoneOption({
    required this.id,
    required this.labelAr,
    required this.labelEn,
  });
  final String id;
  final String labelAr;
  final String labelEn;

  String localizedLabel(bool isArabic) => isArabic
      ? (labelAr.isNotEmpty ? labelAr : id)
      : (labelEn.isNotEmpty ? labelEn : id);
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

  String localizedTitle(bool isArabic) => isArabic
      ? (titleAr.isNotEmpty ? titleAr : titleEn)
      : (titleEn.isNotEmpty ? titleEn : titleAr);

  factory AppSectionItem.fromJson(Map<String, dynamic> json) => AppSectionItem(
    sectionKey: (json['section_key'] ?? json['key'] ?? '')
        .toString()
        .toLowerCase(),
    titleAr: (json['title_ar'] ?? json['title'] ?? '').toString(),
    titleEn: (json['title_en'] ?? '').toString(),
    isVisible: json['is_visible'] == null ? true : _cfgBool(json['is_visible']),
    showOnHome: json['show_on_home'] == null
        ? true
        : _cfgBool(json['show_on_home']),
    showInNav: json['show_in_nav'] == null
        ? true
        : _cfgBool(json['show_in_nav']),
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

  factory ContactBranchItem.fromJson(Map<String, dynamic> json) =>
      ContactBranchItem(
        name: (json['name_ar'] ?? json['name'] ?? json['title'] ?? '')
            .toString(),
        address: (json['address_ar'] ?? json['address'] ?? '').toString(),
        phone: (json['phone'] ?? '').toString(),
        workingHours: (json['working_hours_ar'] ?? json['working_hours'] ?? '')
            .toString(),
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

  factory UserActivityItem.fromJson(Map<String, dynamic> json) =>
      UserActivityItem(
        id: (json['id'] ?? '').toString(),
        action: (json['action'] ?? '').toString(),
        description:
            (json['description'] ?? json['details'] ?? json['action'] ?? '')
                .toString(),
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

  factory CustomerSavedProfile.fromJson(Map<String, dynamic> json) =>
      CustomerSavedProfile(
        fullNameAr: (json['full_name_ar'] ?? '').toString(),
        fullNameEn: (json['full_name_en'] ?? '').toString(),
        gender: (json['gender'] ?? 'male').toString(),
        phoneCountryCode: (json['phone_country_code'] ?? '+967').toString(),
        phone: (json['phone'] ?? '').toString(),
        passportNumber: (json['passport_number'] ?? '').toString(),
        nationality: (json['nationality'] ?? json['nationality_code'] ?? '')
            .toString(),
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
    this.emailVisible = true,
    this.emailRequired = true,
    this.phoneVisible = true,
    this.phoneRequired = true,
    this.fullNameRequired = true,
    this.usernameEnabled = false,
    this.passwordMinLength = 8,
    this.passwordPolicyCode = 'medium',
    this.passwordPolicyDescription = '',
  });

  final bool emailVisible;
  final bool emailRequired;
  final bool phoneVisible;
  final bool phoneRequired;
  final bool fullNameRequired;
  final bool usernameEnabled;
  final int passwordMinLength;
  final String passwordPolicyCode;
  final String passwordPolicyDescription;

  factory RegistrationSettings.fromJson(Map<String, dynamic> json) {
    final s = json['settings'] is Map<String, dynamic>
        ? json['settings'] as Map<String, dynamic>
        : json;
    final policy = s['password_policy'] is Map<String, dynamic>
        ? s['password_policy'] as Map<String, dynamic>
        : s;
    final policyCode = (policy['code'] ?? 'medium')
        .toString()
        .trim()
        .toLowerCase();
    final rawMin = _cfgInt(policy['min_length'] ?? s['password_min_length'], 8);
    final isFree = policyCode == 'numeric' || policyCode == 'optional';
    return RegistrationSettings(
      emailVisible: s['email_visible'] == null
          ? true
          : _cfgBool(s['email_visible']),
      emailRequired: s['email_required'] == null
          ? true
          : _cfgBool(s['email_required']),
      phoneVisible: s['phone_visible'] == null
          ? true
          : _cfgBool(s['phone_visible']),
      phoneRequired: s['phone_required'] == null
          ? true
          : _cfgBool(s['phone_required']),
      fullNameRequired: s['full_name_required'] == null
          ? true
          : _cfgBool(s['full_name_required']),
      usernameEnabled: _cfgBool(s['username_enabled']),
      passwordMinLength: isFree ? rawMin.clamp(0, 64) : rawMin.clamp(6, 64),
      passwordPolicyCode: policyCode.isEmpty ? 'medium' : policyCode,
      passwordPolicyDescription: (policy['description'] ?? '')
          .toString()
          .trim(),
    );
  }
}

class LoginMethodsConfig {
  const LoginMethodsConfig({
    this.emailEnabled = true,
    this.phoneEnabled = false,
    this.googleEnabled = false,
    this.emailRegisterEnabled = true,
    this.phoneRegisterEnabled = true,
    this.googleRegisterEnabled = false,
    this.emailOtpEnabled = true,
    this.phoneOtpEnabled = true,
    this.defaultMethod = 'email',
  });

  final bool emailEnabled;
  final bool phoneEnabled;
  final bool googleEnabled;
  final bool emailRegisterEnabled;
  final bool phoneRegisterEnabled;
  final bool googleRegisterEnabled;
  final bool emailOtpEnabled;
  final bool phoneOtpEnabled;
  final String defaultMethod;

  bool get anyEnabled => emailEnabled || phoneEnabled || googleEnabled;
  bool get anyRegisterEnabled =>
      emailRegisterEnabled || phoneRegisterEnabled || googleRegisterEnabled;

  /// Returns enabled login methods ordered with `defaultMethod` first.
  List<String> get orderedMethods {
    final enabled = <String>[
      if (googleEnabled) 'google',
      if (emailEnabled) 'email',
      if (phoneEnabled) 'phone',
    ];
    if (enabled.isEmpty) return const ['email'];
    if (enabled.contains(defaultMethod)) {
      return [defaultMethod, ...enabled.where((m) => m != defaultMethod)];
    }
    return enabled;
  }

  /// Returns ONLY enabled registration methods (empty when admin disables all registration).
  List<String> get orderedRegisterMethods {
    final enabled = <String>[
      if (googleRegisterEnabled) 'google',
      if (emailRegisterEnabled) 'email',
      if (phoneRegisterEnabled) 'phone',
    ];
    if (enabled.contains(defaultMethod)) {
      return [defaultMethod, ...enabled.where((m) => m != defaultMethod)];
    }
    return enabled;
  }

  factory LoginMethodsConfig.fromJson(Map<String, dynamic> json) {
    final s = json['settings'] is Map<String, dynamic>
        ? json['settings'] as Map<String, dynamic>
        : json;
    var email = _cfgBool(s['email_login_enabled']);
    final phone = _cfgBool(s['phone_login_enabled']);
    final google = _cfgBool(s['google_login_enabled']);
    // Login fallback only (do NOT force email on for registration).
    if (!email && !phone && !google) {
      email = true;
    }
    final emailReg = s.containsKey('email_register_enabled')
        ? _cfgBool(s['email_register_enabled'])
        : _cfgBool(s['email_login_enabled']);
    final phoneReg = s.containsKey('phone_register_enabled')
        ? _cfgBool(s['phone_register_enabled'])
        : _cfgBool(s['phone_login_enabled']);
    final googleReg = s.containsKey('google_register_enabled')
        ? _cfgBool(s['google_register_enabled'])
        : _cfgBool(s['google_login_enabled']);
    final emailOtp = s.containsKey('email_otp_enabled')
        ? _cfgBool(s['email_otp_enabled'])
        : true;
    final phoneOtp = s.containsKey('phone_otp_enabled')
        ? _cfgBool(s['phone_otp_enabled'])
        : true;
    final defRaw = (s['default_method'] ?? 'email')
        .toString()
        .trim()
        .toLowerCase();
    final def = (defRaw == 'phone' || defRaw == 'google' || defRaw == 'email')
        ? defRaw
        : 'email';
    return LoginMethodsConfig(
      emailEnabled: email,
      phoneEnabled: phone,
      googleEnabled: google,
      emailRegisterEnabled: emailReg,
      phoneRegisterEnabled: phoneReg,
      googleRegisterEnabled: googleReg,
      emailOtpEnabled: emailOtp,
      phoneOtpEnabled: phoneOtp,
      defaultMethod: def,
    );
  }
}

class PhoneCountryOption {
  const PhoneCountryOption({
    required this.code,
    required this.nameAr,
    this.nameEn = '',
    this.flag = '',
  });

  final String code;
  final String nameAr;
  final String nameEn;
  final String flag;

  String localizedName(bool isArabic) => isArabic
      ? (nameAr.isNotEmpty ? nameAr : nameEn)
      : (nameEn.isNotEmpty ? nameEn : nameAr);

  String displayLabel(bool isArabic) {
    final f = flag.trim().isNotEmpty ? '${flag.trim()} ' : '';
    final n = localizedName(isArabic);
    return n.isNotEmpty ? '$f$code ($n)' : '$f$code';
  }

  factory PhoneCountryOption.fromJson(Map<String, dynamic> json) {
    final rawCode =
        (json['code'] ?? json['dial_code'] ?? json['phone_code'] ?? '+967')
            .toString()
            .trim();
    final normalizedCode = rawCode.startsWith('+') ? rawCode : '+$rawCode';
    return PhoneCountryOption(
      code: normalizedCode,
      nameAr: (json['name_ar'] ?? json['name'] ?? '').toString(),
      nameEn: (json['name_en'] ?? '').toString(),
      flag: (json['flag'] ?? '').toString(),
    );
  }
}

class GoogleAuthConfig {
  const GoogleAuthConfig({
    this.enabled = false,
    this.registrationEnabled = false,
    this.showApp = false,
    this.webClientId = '',
    this.buttonTextAr = 'المتابعة باستخدام Google',
    this.buttonTextEn = 'Continue with Google',
    this.hostedDomain = '',
  });

  final bool enabled;
  final bool registrationEnabled;
  final bool showApp;
  final String webClientId;
  final String buttonTextAr;
  final String buttonTextEn;
  final String hostedDomain;

  String localizedButtonText(bool isArabic) => isArabic
      ? (buttonTextAr.isNotEmpty ? buttonTextAr : 'المتابعة باستخدام Google')
      : (buttonTextEn.isNotEmpty ? buttonTextEn : 'Continue with Google');

  /// Whether the button can be displayed based on Google config alone.
  bool get canShow => enabled && showApp && webClientId.trim().isNotEmpty;

  /// Login button visibility in Flutter.
  bool isAvailableInApp(LoginMethodsConfig methods) =>
      canShow && methods.googleEnabled;

  /// Registration button visibility in Flutter (checks separated registration flags).
  bool isAvailableForRegistration(LoginMethodsConfig methods) =>
      canShow && registrationEnabled && methods.googleRegisterEnabled;

  factory GoogleAuthConfig.fromJson(Map<String, dynamic> json) {
    final s = json['settings'] is Map<String, dynamic>
        ? json['settings'] as Map<String, dynamic>
        : json;
    return GoogleAuthConfig(
      enabled: _cfgBool(s['enabled']),
      registrationEnabled: _cfgBool(s['registration_enabled']),
      showApp: _cfgBool(s['show_app']),
      webClientId: (s['web_client_id'] ?? '').toString().trim(),
      buttonTextAr: (s['button_text_ar'] ?? 'المتابعة باستخدام Google')
          .toString()
          .trim(),
      buttonTextEn: (s['button_text_en'] ?? 'Continue with Google')
          .toString()
          .trim(),
      hostedDomain: (s['hosted_domain'] ?? '').toString().trim(),
    );
  }
}

class GoogleLinkStatus {
  const GoogleLinkStatus({
    this.linked = false,
    this.settings = const GoogleAuthConfig(),
    this.email,
    this.displayName,
    this.linkedVia,
    this.lastLoginAt,
  });

  final bool linked;
  final GoogleAuthConfig settings;
  final String? email;
  final String? displayName;
  final String? linkedVia;
  final String? lastLoginAt;

  factory GoogleLinkStatus.fromJson(Map<String, dynamic> json) {
    final identity = json['identity'] is Map<String, dynamic>
        ? json['identity'] as Map<String, dynamic>
        : null;
    final settingsMap = json['settings'] is Map<String, dynamic>
        ? json['settings'] as Map<String, dynamic>
        : const <String, dynamic>{};
    return GoogleLinkStatus(
      linked: _cfgBool(json['linked']),
      settings: GoogleAuthConfig.fromJson(settingsMap),
      email: _cfgNullableStr(identity?['email']),
      displayName: _cfgNullableStr(identity?['display_name']),
      linkedVia: _cfgNullableStr(identity?['linked_via']),
      lastLoginAt: _cfgNullableStr(identity?['last_login_at']),
    );
  }
}

class OtpPublicSettings {
  const OtpPublicSettings({
    this.enabled = false,
    this.codeLength = 6,
    this.ttlMinutes = 5,
    this.resendAfterSeconds = 60,
    this.maxAttempts = 5,
    this.defaultChannel = '',
    this.channels = const {'whatsapp': false, 'sms': false, 'email': false},
  });

  final bool enabled;
  final int codeLength;
  final int ttlMinutes;
  final int resendAfterSeconds;
  final int maxAttempts;
  final String defaultChannel;
  final Map<String, bool> channels;

  factory OtpPublicSettings.fromJson(Map<String, dynamic> json) {
    final rawChannels = json['channels'] is Map
        ? json['channels'] as Map
        : const {};
    return OtpPublicSettings(
      enabled: json['enabled'] == null ? false : _cfgBool(json['enabled']),
      codeLength: _cfgInt(json['code_length'], 6).clamp(4, 8),
      ttlMinutes: _cfgInt(json['ttl_minutes'], 5).clamp(1, 60),
      resendAfterSeconds: _cfgInt(
        json['resend_after_seconds'],
        60,
      ).clamp(5, 600),
      maxAttempts: _cfgInt(json['max_attempts'], 5).clamp(1, 20),
      defaultChannel: (json['default_channel'] ?? '')
          .toString()
          .trim()
          .toLowerCase(),
      channels: {
        'whatsapp': _cfgBool(rawChannels['whatsapp']),
        'sms': _cfgBool(rawChannels['sms']),
        'email': _cfgBool(rawChannels['email']),
      },
    );
  }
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

  String localizedLabel(bool isArabic) => isArabic
      ? (labelAr.isNotEmpty ? labelAr : key)
      : (labelEn.isNotEmpty ? labelEn : labelAr);

  factory PassengerFieldRule.fromJson(
    Map<String, dynamic> json,
  ) => PassengerFieldRule(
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

String? _cfgNullableHex(Object? v) {
  final s = (v ?? '').toString().trim();
  return RegExp(r'^#[0-9a-fA-F]{3,8}$').hasMatch(s) ? s : null;
}

String _cfgScaleMode(Object? v) {
  final s = (v ?? '').toString().trim().toLowerCase();
  const valid = {'cover', 'contain', 'fill', 'full_screen'};
  return valid.contains(s) ? s : 'cover';
}

String _cfgFocalPoint(Object? v) {
  final s = (v ?? '').toString().trim().toLowerCase();
  const valid = {
    'center',
    'top',
    'bottom',
    'left',
    'right',
    'top_center',
    'bottom_center',
  };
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
