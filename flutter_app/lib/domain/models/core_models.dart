enum AppLanguage {
  arabic('ar'),
  english('en');

  const AppLanguage(this.code);
  final String code;

  static AppLanguage fromCode(String? code) =>
      code == 'en' ? AppLanguage.english : AppLanguage.arabic;
}

enum AppThemeSetting {
  system('system'),
  light('light'),
  dark('dark');

  const AppThemeSetting(this.code);
  final String code;

  static AppThemeSetting fromCode(String? code) {
    switch (code) {
      case 'dark':
        return AppThemeSetting.dark;
      case 'system':
        return AppThemeSetting.system;
      default:
        return AppThemeSetting.light;
    }
  }
}

class UserProfile {
  const UserProfile({
    required this.id,
    required this.fullName,
    required this.email,
    this.username,
    this.phoneCountryCode = '+967',
    this.phone = '',
    this.countryId,
    this.countryName,
    this.cityId,
    this.cityName,
    this.profileImageUrl,
    this.emailVerified = false,
    this.phoneVerified = false,
  });

  final String id;
  final String fullName;
  final String? username;
  final String email;
  final String phoneCountryCode;
  final String phone;
  final String? countryId;
  final String? countryName;
  final String? cityId;
  final String? cityName;
  final String? profileImageUrl;
  final bool emailVerified;
  final bool phoneVerified;

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
    id: (json['id'] ?? '').toString(),
    fullName: (json['full_name'] ?? json['name'] ?? '').toString(),
    username: json['username']?.toString(),
    email: (json['email'] ?? '').toString(),
    phoneCountryCode: (json['phone_country_code'] ?? '+967').toString(),
    phone: (json['phone'] ?? '').toString(),
    countryId: json['country_id']?.toString(),
    countryName: (json['country_name_ar'] ?? json['country_name'])?.toString(),
    cityId: json['city_id']?.toString(),
    cityName: (json['city_name_ar'] ?? json['city_name'])?.toString(),
    profileImageUrl: (json['profile_image_url'] ?? json['profile_image'])
        ?.toString(),
    emailVerified: _asBool(json['email_verified']),
    phoneVerified: _asBool(json['phone_verified']),
  );
}

class CountryOption {
  const CountryOption({
    required this.id,
    required this.name,
    this.nameEn = '',
    this.phoneCode = '',
  });

  final String id;
  final String name;
  final String nameEn;
  final String phoneCode;

  String localizedName(bool isArabic) => isArabic
      ? (name.isNotEmpty ? name : nameEn)
      : (nameEn.isNotEmpty ? nameEn : name);

  factory CountryOption.fromJson(Map<String, dynamic> json) => CountryOption(
    id: (json['id'] ?? '').toString(),
    name: (json['name_ar'] ?? json['name'] ?? '').toString(),
    nameEn: (json['name_en'] ?? json['name'] ?? '').toString(),
    phoneCode: (json['phone_code'] ?? '').toString(),
  );
}

class CityOption {
  const CityOption({
    required this.id,
    required this.name,
    this.nameEn = '',
    this.countryId,
  });

  final String id;
  final String name;
  final String nameEn;
  final String? countryId;

  String localizedName(bool isArabic) => isArabic
      ? (name.isNotEmpty ? name : nameEn)
      : (nameEn.isNotEmpty ? nameEn : name);

  factory CityOption.fromJson(Map<String, dynamic> json) => CityOption(
    id: (json['id'] ?? '').toString(),
    name: (json['name_ar'] ?? json['name'] ?? '').toString(),
    nameEn: (json['name_en'] ?? json['name'] ?? '').toString(),
    countryId: json['country_id']?.toString(),
  );
}

class TripSummary {
  const TripSummary({
    required this.id,
    required this.carrierName,
    required this.originCityName,
    required this.destinationCityName,
    required this.departureTime,
    required this.arrivalTime,
    required this.priceAmount,
    required this.currencyCode,
    required this.availableSeats,
    this.carrierLogoUrl,
    this.originStationName = '',
    this.destinationStationName = '',
    this.attendanceTime = '',
    this.durationText = '',
    this.busClassLabel,
    this.defaultSegmentId,
    this.tripNumber,
    this.journeyType = '',
    this.routeType = '',
    this.tripType = '',
    this.pricePreviousAmount,
    this.priceChangeType = '',
    this.recommendationPercent = 0,
    this.totalSeats = 0,
    this.rating,
    this.ratingCount = 0,
    this.galleryImages = const [],
    this.currencySymbol,
    this.companyId,
  });

  final String id;
  final String? companyId;
  final String carrierName;
  final String? carrierLogoUrl;
  final String originCityName;
  final String originStationName;
  final String destinationCityName;
  final String destinationStationName;
  final String departureTime;
  final String arrivalTime;
  final String attendanceTime;
  final String durationText;
  final double priceAmount;
  final double? pricePreviousAmount;
  final String priceChangeType;
  final String currencyCode;
  final String? currencySymbol;
  final int availableSeats;
  final int totalSeats;
  final String? busClassLabel;
  final String? defaultSegmentId;
  final String? tripNumber;
  final String journeyType;
  final String routeType;
  final String tripType;
  final int recommendationPercent;
  final double? rating;
  final int ratingCount;
  final List<String> galleryImages;

  factory TripSummary.fromJson(Map<String, dynamic> json) {
    final galleryRaw = json['gallery_images'];
    final gallery = <String>[];
    if (galleryRaw is List) {
      for (final item in galleryRaw) {
        if (item is String && item.trim().isNotEmpty) {
          gallery.add(item.trim());
        } else if (item is Map && item['image_path'] != null) {
          gallery.add(item['image_path'].toString());
        } else if (item is Map && item['url'] != null) {
          gallery.add(item['url'].toString());
        }
      }
    }
    final rawBusType = json['bus_type']?.toString().trim();
    return TripSummary(
      id: (json['id'] ?? json['trip_id'] ?? '').toString(),
      companyId: json['company_id']?.toString(),
      carrierName: (json['company_name'] ?? json['carrier_name'] ?? '')
          .toString(),
      carrierLogoUrl: (json['logo_path'] ?? json['company_logo'])?.toString(),
      originCityName: (json['origin_city_name'] ?? json['origin_city'] ?? '')
          .toString(),
      originStationName: (json['origin_station'] ?? '').toString(),
      destinationCityName:
          (json['destination_city_name'] ?? json['destination_city'] ?? '')
              .toString(),
      destinationStationName: (json['destination_station'] ?? '').toString(),
      departureTime: (json['departure_at'] ?? json['departure_time'] ?? '')
          .toString(),
      arrivalTime: (json['arrival_at'] ?? json['arrival_time'] ?? '')
          .toString(),
      attendanceTime: (json['attendance_at'] ?? json['attendance_time'] ?? '')
          .toString(),
      durationText: (json['duration_text'] ?? '').toString(),
      priceAmount: _asDouble(
        json['min_price'] ?? json['price_amount'] ?? json['amount'],
      ),
      pricePreviousAmount: json['previous_price'] != null
          ? _asDouble(json['previous_price'])
          : (json['price_previous_amount'] != null
                ? _asDouble(json['price_previous_amount'])
                : null),
      priceChangeType: (json['price_change_type'] ?? '').toString(),
      currencyCode: (json['currency_code'] ?? 'SAR').toString(),
      currencySymbol: json['currency_symbol']?.toString(),
      availableSeats: _asInt(json['available_seats']),
      totalSeats: _asInt(json['seat_count'] ?? json['total_seats']),
      busClassLabel: (rawBusType != null && rawBusType.isNotEmpty)
          ? rawBusType
          : null,
      defaultSegmentId: (json['default_segment_id'] ?? json['segment_id'])
          ?.toString(),
      tripNumber: json['trip_number']?.toString(),
      journeyType: (json['journey_type'] ?? '').toString(),
      routeType: (json['route_type'] ?? '').toString(),
      tripType: (json['trip_type'] ?? '').toString(),
      recommendationPercent: _asInt(json['recommendation_percent']),
      rating: json['company_rating'] != null
          ? _asDouble(json['company_rating'])
          : null,
      ratingCount: _asInt(json['company_rating_count']),
      galleryImages: gallery,
    );
  }
}

/// Real carrier item returned by `GET companies` including server-aggregated `bus_types`.
class CompanyItem {
  const CompanyItem({
    required this.id,
    required this.tradeName,
    this.legalName = '',
    this.phone = '',
    this.email = '',
    this.logoPath,
    this.coverImagePath,
    this.currencyCode = 'SAR',
    this.currencySymbol,
    this.busTypes = const [],
    this.rating,
    this.ratingCount = 0,
  });

  final String id;
  final String tradeName;
  final String legalName;
  final String phone;
  final String email;
  final String? logoPath;
  final String? coverImagePath;
  final String currencyCode;
  final String? currencySymbol;
  final List<String> busTypes;
  final double? rating;
  final int ratingCount;

  String get displayName =>
      tradeName.trim().isNotEmpty ? tradeName.trim() : legalName.trim();

  factory CompanyItem.fromJson(Map<String, dynamic> json) {
    final parsedBusTypes = <String>[];
    final rawTypes = json['bus_types'];
    if (rawTypes is String && rawTypes.trim().isNotEmpty) {
      for (final part in rawTypes.split('|')) {
        final cleaned = part.trim();
        if (cleaned.isNotEmpty && !parsedBusTypes.contains(cleaned)) {
          parsedBusTypes.add(cleaned);
        }
      }
    } else if (rawTypes is List) {
      for (final item in rawTypes) {
        final cleaned = item?.toString().trim() ?? '';
        if (cleaned.isNotEmpty && !parsedBusTypes.contains(cleaned)) {
          parsedBusTypes.add(cleaned);
        }
      }
    }

    return CompanyItem(
      id: (json['id'] ?? '').toString(),
      tradeName:
          (json['trade_name'] ?? json['company_name'] ?? json['name'] ?? '')
              .toString(),
      legalName: (json['legal_name'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      logoPath: (json['logo_path'] ?? json['company_logo'])?.toString(),
      coverImagePath: json['cover_image_path']?.toString(),
      currencyCode: (json['currency_code'] ?? 'SAR').toString(),
      currencySymbol: json['currency_symbol']?.toString(),
      busTypes: parsedBusTypes,
      rating: json['company_rating'] != null
          ? _asDouble(json['company_rating'])
          : null,
      ratingCount: _asInt(json['company_rating_count']),
    );
  }
}

class TripStop {
  const TripStop({
    required this.id,
    required this.cityName,
    required this.stationName,
    required this.orderIndex,
    this.address,
  });

  final String id;
  final String cityName;
  final String stationName;
  final int orderIndex;
  final String? address;

  factory TripStop.fromJson(Map<String, dynamic> json) => TripStop(
    id: (json['id'] ?? '').toString(),
    cityName: (json['city_name'] ?? '').toString(),
    stationName: (json['station_name'] ?? '').toString(),
    orderIndex: _asInt(json['stop_order']),
    address: json['station_address']?.toString(),
  );
}

class TripSegment {
  const TripSegment({
    required this.id,
    required this.fromStation,
    required this.toStation,
    required this.priceAmount,
    required this.currencyCode,
    this.availableSeats = 0,
  });

  final String id;
  final String fromStation;
  final String toStation;
  final double priceAmount;
  final String currencyCode;
  final int availableSeats;

  factory TripSegment.fromJson(Map<String, dynamic> json) => TripSegment(
    id: (json['id'] ?? '').toString(),
    fromStation: (json['origin_station'] ?? '').toString(),
    toStation: (json['destination_station'] ?? '').toString(),
    priceAmount: _asDouble(json['amount'] ?? json['price']),
    currencyCode: (json['currency_code'] ?? 'SAR').toString(),
    availableSeats: _asInt(json['available_seats']),
  );
}

class TripDetail {
  const TripDetail({
    required this.summary,
    this.stops = const [],
    this.segments = const [],
    this.amenities = const [],
    this.policies = const [],
  });

  final TripSummary summary;
  final List<TripStop> stops;
  final List<TripSegment> segments;
  final List<String> amenities;
  final List<String> policies;
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.isRead,
    this.referenceType,
    this.referenceId,
  });

  final String id;
  final String title;
  final String body;
  final String createdAt;
  final bool isRead;
  final String? referenceType;
  final String? referenceId;

  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      AppNotification(
        id: (json['id'] ?? '').toString(),
        title: (json['title'] ?? '').toString(),
        body: (json['body'] ?? json['message'] ?? '').toString(),
        createdAt: (json['created_at'] ?? '').toString(),
        isRead:
            json['read_at'] != null && json['read_at'].toString().isNotEmpty ||
            _asBool(json['is_read']),
        referenceType: json['reference_type']?.toString(),
        referenceId: json['reference_id']?.toString(),
      );
}

class OtpChannelOption {
  const OtpChannelOption({required this.channel, required this.label});

  final String channel;
  final String label;

  String localizedLabel(bool isArabic) {
    if (label.trim().isNotEmpty) return label.trim();
    switch (channel.toLowerCase()) {
      case 'whatsapp':
        return isArabic ? 'واتساب' : 'WhatsApp';
      case 'sms':
        return isArabic ? 'رسالة نصية (SMS)' : 'SMS';
      case 'email':
        return isArabic ? 'البريد الإلكتروني' : 'Email';
      default:
        return channel;
    }
  }

  factory OtpChannelOption.fromJson(Object? raw) {
    if (raw is Map) {
      final ch = (raw['channel'] ?? raw['id'] ?? '')
          .toString()
          .trim()
          .toLowerCase();
      final lbl = (raw['label'] ?? raw['label_ar'] ?? raw['name'] ?? '')
          .toString()
          .trim();
      return OtpChannelOption(channel: ch, label: lbl);
    }
    final ch = raw.toString().trim().toLowerCase();
    return OtpChannelOption(channel: ch, label: '');
  }
}

class OtpChallenge {
  const OtpChallenge({
    required this.challengeId,
    required this.purpose,
    required this.maskedDestination,
    required this.channel,
    this.expiresAt = '',
    this.resendAfterSeconds = 60,
    this.availableChannels = const [],
    this.channelOptions = const [],
  });

  final String challengeId;
  final String purpose;
  final String maskedDestination;
  final String channel;
  final String expiresAt;
  final int resendAfterSeconds;
  final List<String> availableChannels;
  final List<OtpChannelOption> channelOptions;

  factory OtpChallenge.fromJson(Map<String, dynamic> json, String purpose) {
    final channels = <String>[];
    final options = <OtpChannelOption>[];
    final raw = json['available_channels'];
    if (raw is List) {
      for (final c in raw) {
        final opt = OtpChannelOption.fromJson(c);
        if (opt.channel.isNotEmpty) {
          channels.add(opt.channel);
          options.add(opt);
        }
      }
    }
    return OtpChallenge(
      challengeId: (json['challenge_id'] ?? '').toString(),
      purpose: purpose,
      maskedDestination:
          (json['masked_destination'] ?? json['destination'] ?? '').toString(),
      channel: (json['channel'] ?? 'email').toString(),
      expiresAt: (json['expires_at'] ?? '').toString(),
      resendAfterSeconds: _asInt(json['resend_after_seconds'], fallback: 60),
      availableChannels: channels,
      channelOptions: options,
    );
  }
}

/// Outcome of `POST auth/login` or `POST auth/google/login` (either direct user or OTP challenge).
class LoginOutcome {
  const LoginOutcome._({this.user, this.challenge});

  factory LoginOutcome.authenticated(UserProfile user) =>
      LoginOutcome._(user: user);
  factory LoginOutcome.otpRequired(OtpChallenge challenge) =>
      LoginOutcome._(challenge: challenge);

  final UserProfile? user;
  final OtpChallenge? challenge;

  bool get requiresOtp =>
      challenge != null && challenge!.challengeId.isNotEmpty;
}

/// Outcome of `POST auth/google/register`:
/// - `authenticated`: existing Google identity (`sub`) signed in directly
/// - `otp_required`: existing Google identity (`sub`) needs OTP for new device
/// - `complete_registration`: brand-new Google identity; navigate to unified profile completion screen
class GoogleRegisterOutcome {
  const GoogleRegisterOutcome._({
    required this.mode,
    this.user,
    this.challenge,
    this.email = '',
    this.emailVerified = false,
    this.fullName = '',
    this.pictureUrl = '',
    this.expiresIn = 1800,
  });

  factory GoogleRegisterOutcome.authenticated(UserProfile user) =>
      GoogleRegisterOutcome._(mode: 'login', user: user);

  factory GoogleRegisterOutcome.otpRequired(OtpChallenge challenge) =>
      GoogleRegisterOutcome._(mode: 'otp_required', challenge: challenge);

  factory GoogleRegisterOutcome.completeRegistration({
    required String email,
    bool emailVerified = false,
    String fullName = '',
    String pictureUrl = '',
    int expiresIn = 1800,
  }) => GoogleRegisterOutcome._(
    mode: 'complete_registration',
    email: email,
    emailVerified: emailVerified,
    fullName: fullName,
    pictureUrl: pictureUrl,
    expiresIn: expiresIn,
  );

  final String mode;
  final UserProfile? user;
  final OtpChallenge? challenge;
  final String email;
  final bool emailVerified;
  final String fullName;
  final String pictureUrl;
  final int expiresIn;

  bool get needsCompletion => mode == 'complete_registration';
  bool get requiresOtp =>
      mode == 'otp_required' &&
      challenge != null &&
      challenge!.challengeId.isNotEmpty;
}

bool _asBool(Object? v) {
  if (v is bool) return v;
  if (v is num) return v != 0;
  final s = (v ?? '').toString().toLowerCase().trim();
  return s == '1' || s == 'true' || s == 'yes';
}

int _asInt(Object? v, {int fallback = 0}) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse((v ?? '').toString().trim()) ?? fallback;
}

double _asDouble(Object? v) {
  if (v is double) return v;
  if (v is num) return v.toDouble();
  return double.tryParse((v ?? '').toString().trim()) ?? 0.0;
}
