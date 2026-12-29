/// نماذج محرك التصميم المرئي (Visual App Builder) — تطابق عقد الخادم الفعلي.
///
/// المصدر المرجعي: `includes/AndroidVisualBuilderService.php`
///   - `sanitizeElements()` يحدد بنية كل عنصر وخصائصه (props) بدقة.
///   - `ELEMENT_CATALOG` يسرد أنواع المكونات الـ 21 المدعومة.
///   - `SAFE_ACTIONS` يسرد الإجراءات الداخلية الآمنة الـ 18.
///   - `publish()`/`rollback()` يخزنان/يسترجعان `layout_json`.
///   - `settings/android-app/sync` يمرّر `layouts` + `since_revision`.
///
/// هذه الطبقة لا تعرض شيئًا؛ هي تحويل بيانات فقط، والعرض في `visual_layout_section.dart`.

import 'config_models.dart';

/// أنواع المكونات المدعومة في المصمم الحالي (نسخة الخادم schema_version=1).
class VisualElementTypes {
  VisualElementTypes._();

  static const String logo = 'logo';
  static const String image = 'image';
  static const String banner = 'banner';
  static const String heading = 'heading';
  static const String text = 'text';
  static const String button = 'button';
  static const String searchField = 'search_field';
  static const String inputField = 'input_field';
  static const String card = 'card';
  static const String companyCard = 'company_card';
  static const String tripCard = 'trip_card';
  static const String destinationCard = 'destination_card';
  static const String offerCard = 'offer_card';
  static const String announcement = 'announcement';
  static const String icon_ = 'icon';
  static const String list = 'list';
  static const String bottomNav = 'bottom_nav';
  static const String divider = 'divider';
  static const String background = 'background';
  static const String section = 'section';
  static const String infoBox = 'info_box';

  /// كل الأنواع التي يفهمها الخادم حاليًا.
  static const Set<String> all = {
    logo,
    image,
    banner,
    heading,
    text,
    button,
    searchField,
    inputField,
    card,
    companyCard,
    tripCard,
    destinationCard,
    offerCard,
    announcement,
    icon_,
    list,
    bottomNav,
    divider,
    background,
    section,
    infoBox,
  };
}

/// مصادر البيانات الحية المسموح بربطها بالعناصر (لا بيانات وهمية).
class VisualDataSources {
  VisualDataSources._();

  static const String none = 'static';
  static const String upcomingTrips = 'upcoming_trips';
  static const String companies = 'companies';
  static const String offers = 'offers';
  static const String destinations = 'destinations';

  static const Set<String> all = {
    none,
    upcomingTrips,
    companies,
    offers,
    destinations,
  };
}

/// الإجراءات الداخلية الآمنة (المطابقة لـ SAFE_ACTIONS في الخادم).
class VisualActions {
  VisualActions._();

  static const String none = 'none';
  static const String home = 'home';
  static const String trips = 'trips';
  static const String search = 'search';
  static const String bookings = 'bookings';
  static const String tickets = 'tickets';
  static const String savedPassengers = 'saved_passengers';
  static const String profile = 'profile';
  static const String settings = 'settings';
  static const String notifications = 'notifications';
  static const String security = 'security';
  static const String support = 'support';
  static const String about = 'about';
  static const String faq = 'faq';
  static const String privacy = 'privacy';
  static const String terms = 'terms';
  static const String externalUrl = 'external_url';

  static const Set<String> all = {
    none,
    home,
    trips,
    search,
    bookings,
    tickets,
    savedPassengers,
    profile,
    settings,
    notifications,
    security,
    support,
    about,
    faq,
    privacy,
    terms,
    externalUrl,
  };
}

/// خصائص عنصر التصميم بعد التنقية على الخادم (props).
class VisualLayoutProps {
  const VisualLayoutProps({
    this.titleAr = '',
    this.titleEn = '',
    this.bodyAr = '',
    this.bodyEn = '',
    this.fontSize = 15,
    this.fontWeight = 'normal',
    this.align = 'start',
    this.textColor = '#0F172A',
    this.bgColor = '#FFFFFF',
    this.borderColor = '#E2E8F0',
    this.borderWidth = 0,
    this.cornerRadius = 16,
    this.paddingDp = 16,
    this.marginBottomDp = 12,
    this.widthPercent = 100,
    this.heightDp = 0,
    this.aspectRatio = '16:9',
    this.imageUrl = '',
    this.imageFit = 'cover',
    this.altText = '',
    this.icon = 'info',
    this.buttonShape = 'rounded',
    this.action = VisualActions.none,
    this.actionUrl = '',
    this.dataSource = VisualDataSources.none,
  });

  final String titleAr;
  final String titleEn;
  final String bodyAr;
  final String bodyEn;
  final int fontSize;
  final String fontWeight;
  final String align;
  final String textColor;
  final String bgColor;
  final String borderColor;
  final int borderWidth;
  final int cornerRadius;
  final int paddingDp;
  final int marginBottomDp;
  final int widthPercent;
  final int heightDp;
  final String aspectRatio;
  final String imageUrl;
  final String imageFit;
  final String altText;
  final String icon;
  final String buttonShape;
  final String action;
  final String actionUrl;
  final String dataSource;

  bool get hasImage => imageUrl.trim().isNotEmpty;
  bool get hasAction => action.isNotEmpty && action != VisualActions.none;
  double get widthFactor => (widthPercent.clamp(25, 100)) / 100.0;

  /// يحوّل "16:9" إلى قيمة double، ويعيد null عند عدم الصلاحية.
  double? get aspectRatioValue {
    final parts = aspectRatio.split(':');
    if (parts.length != 2) return null;
    final w = double.tryParse(parts[0].trim());
    final h = double.tryParse(parts[1].trim());
    if (w == null || h == null || w <= 0 || h <= 0) return null;
    return w / h;
  }

  String localizedTitle(bool isArabic) => isArabic
      ? (titleAr.isNotEmpty ? titleAr : titleEn)
      : (titleEn.isNotEmpty ? titleEn : titleAr);

  String localizedBody(bool isArabic) => isArabic
      ? (bodyAr.isNotEmpty ? bodyAr : bodyEn)
      : (bodyEn.isNotEmpty ? bodyEn : bodyAr);

  factory VisualLayoutProps.fromJson(Map<String, dynamic> json) =>
      VisualLayoutProps(
        titleAr: _vStr(json['title_ar']),
        titleEn: _vStr(json['title_en']),
        bodyAr: _vStr(json['body_ar']),
        bodyEn: _vStr(json['body_en']),
        fontSize: _vInt(json['font_size'], 15),
        fontWeight: _vStr(json['font_weight'], 'normal').toLowerCase(),
        align: _vStr(json['align'], 'start').toLowerCase(),
        textColor: _vStr(json['text_color'], '#0F172A'),
        bgColor: _vStr(json['bg_color'], '#FFFFFF'),
        borderColor: _vStr(json['border_color'], '#E2E8F0'),
        borderWidth: _vInt(json['border_width'], 0),
        cornerRadius: _vInt(json['corner_radius'], 16),
        paddingDp: _vInt(json['padding_dp'], 16),
        marginBottomDp: _vInt(json['margin_bottom_dp'], 12),
        widthPercent: _vInt(json['width_percent'], 100),
        heightDp: _vInt(json['height_dp'], 0),
        aspectRatio: _vStr(json['aspect_ratio'], '16:9'),
        imageUrl: _vStr(json['image_url']),
        imageFit: _vStr(json['image_fit'], 'cover').toLowerCase(),
        altText: _vStr(json['alt_text']),
        icon: _vStr(json['icon'], 'info').toLowerCase(),
        buttonShape: _vStr(json['button_shape'], 'rounded').toLowerCase(),
        action: _vStr(json['action'], VisualActions.none).toLowerCase(),
        actionUrl: _vStr(json['action_url']),
        dataSource: _vStr(
          json['data_source'],
          VisualDataSources.none,
        ).toLowerCase(),
      );

  /// تسلسل مطابق لعقد الخادم (يُستخدم للتخزين المؤقت دون اتصال).
  Map<String, dynamic> toJson() => {
    'title_ar': titleAr,
    'title_en': titleEn,
    'body_ar': bodyAr,
    'body_en': bodyEn,
    'font_size': fontSize,
    'font_weight': fontWeight,
    'align': align,
    'text_color': textColor,
    'bg_color': bgColor,
    'border_color': borderColor,
    'border_width': borderWidth,
    'corner_radius': cornerRadius,
    'padding_dp': paddingDp,
    'margin_bottom_dp': marginBottomDp,
    'width_percent': widthPercent,
    'height_dp': heightDp,
    'aspect_ratio': aspectRatio,
    'image_url': imageUrl,
    'image_fit': imageFit,
    'alt_text': altText,
    'icon': icon,
    'button_shape': buttonShape,
    'action': action,
    'action_url': actionUrl,
    'data_source': dataSource,
  };
}

/// عنصر واحد في تصميم شاشة (مطابق لمخرجات `sanitizeElements`).
class VisualLayoutElement {
  const VisualLayoutElement({
    required this.id,
    required this.type,
    required this.sortOrder,
    this.isVisible = true,
    this.props = const VisualLayoutProps(),
  });

  final String id;
  final String type;
  final int sortOrder;
  final bool isVisible;
  final VisualLayoutProps props;

  factory VisualLayoutElement.fromJson(Map<String, dynamic> json) {
    final rawProps = json['props'];
    return VisualLayoutElement(
      id: _vStr(json['id']),
      type: _vStr(json['type']).toLowerCase(),
      sortOrder: _vInt(json['sort_order'], 0),
      isVisible: json['is_visible'] == null ? true : _vBool(json['is_visible']),
      props: VisualLayoutProps.fromJson(
        rawProps is Map<String, dynamic> ? rawProps : const {},
      ),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'sort_order': sortOrder,
    'is_visible': isVisible,
    'props': props.toJson(),
  };
}

/// تصميم شاشة واحدة منشور من مصمم التطبيق المرئي.
class VisualLayoutScreen {
  const VisualLayoutScreen({
    required this.screenKey,
    this.id = '',
    this.versionNumber = 0,
    this.status = 'published',
    this.minAppVersion = '1.0',
    this.schemaVersion = 1,
    this.changeNote = '',
    this.elements = const [],
    this.publishedAt,
    this.createdAt,
    this.updatedAt,
  });

  final String screenKey;
  final String id;
  final int versionNumber;
  final String status;
  final String minAppVersion;
  final int schemaVersion;
  final String changeNote;
  final List<VisualLayoutElement> elements;
  final String? publishedAt;
  final String? createdAt;
  final String? updatedAt;

  /// العناصر الظاهرة مرتبة حسب sort_order (مطابق لسلوك الخادم والتطبيق الأصلي).
  List<VisualLayoutElement> visibleElements() {
    final list = elements.where((e) => e.isVisible).toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return list;
  }

  factory VisualLayoutScreen.fromJson(Map<String, dynamic> json) {
    final rawElements = json['elements'];
    final elements = <VisualLayoutElement>[];
    if (rawElements is List) {
      for (final item in rawElements) {
        if (item is Map<String, dynamic>) {
          elements.add(VisualLayoutElement.fromJson(item));
        }
      }
    }
    return VisualLayoutScreen(
      screenKey: _vStr(json['screen_key']),
      id: json['id']?.toString() ?? '',
      versionNumber: _vInt(json['version_number'], 0),
      status: _vStr(json['status'], 'published'),
      minAppVersion: _vStr(json['min_app_version'], '1.0'),
      schemaVersion: _vInt(json['schema_version'], 1),
      changeNote: _vStr(json['change_note']),
      elements: elements,
      publishedAt: json['published_at']?.toString(),
      createdAt: json['created_at']?.toString(),
      updatedAt: json['updated_at']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'screen_key': screenKey,
    'version_number': versionNumber,
    'status': status,
    'min_app_version': minAppVersion,
    'schema_version': schemaVersion,
    'change_note': changeNote,
    'published_at': publishedAt,
    'created_at': createdAt,
    'updated_at': updatedAt,
    'elements': elements.map((e) => e.toJson()).toList(),
  };
}

/// حزمة المزامنة الموحّدة القادمة من `settings/android-app/sync`.
///
/// تعكس بنية `AndroidAppSettingsService::syncBundle()`:
///  - عند `up_to_date = true` تُعاد حزمة خفيفة بدون `layouts`.
///  - عند التغيير تُعاد `layouts` كاملة + `config_revision` + `up_to_date=false`.
class AppLayoutBundle {
  const AppLayoutBundle({
    this.configRevision = 0,
    this.upToDate = false,
    this.syncIntervalMinutes = 60,
    this.layouts = const {},
    this.homeElements = const [],
    this.splashPolicy,
  });

  final int configRevision;
  final bool upToDate;
  final int syncIntervalMinutes;

  /// مفاتيح الشاشات (home, search, ...) إلى التصميم المنشور.
  final Map<String, VisualLayoutScreen> layouts;

  /// جميع عناصر/صور التطبيق النشطة والمجدولة (splash, hero_banner, home_ad, offer_campaign, extra).
  final List<HomeBannerItem> homeElements;

  /// سياسة شاشة البداية القادمة من الخادم (إن توفرت في الحزمة).
  final SplashDisplaySettings? splashPolicy;

  VisualLayoutScreen? screen(String key) => layouts[key];

  factory AppLayoutBundle.fromJson(Map<String, dynamic> json) {
    final map = <String, VisualLayoutScreen>{};
    final raw = json['layouts'];
    if (raw is List) {
      for (final item in raw) {
        if (item is Map<String, dynamic>) {
          final screen = VisualLayoutScreen.fromJson(item);
          if (screen.screenKey.isNotEmpty) map[screen.screenKey] = screen;
        }
      }
    } else if (raw is Map) {
      raw.forEach((k, v) {
        if (v is Map<String, dynamic>) {
          final screen = VisualLayoutScreen.fromJson(v);
          map[screen.screenKey.isNotEmpty ? screen.screenKey : k.toString()] =
              screen;
        }
      });
    }

    final elements = <HomeBannerItem>[];
    final rawElements = json['home_elements'];
    if (rawElements is List) {
      for (final item in rawElements) {
        if (item is Map<String, dynamic>) {
          elements.add(HomeBannerItem.fromJson(item));
        }
      }
      elements.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    }

    SplashDisplaySettings? splashPolicy;
    final rawPolicy = json['splash_policy'];
    if (rawPolicy is Map<String, dynamic>) {
      splashPolicy = SplashDisplaySettings.fromJson(rawPolicy);
    } else if (json['settings'] is Map<String, dynamic>) {
      final sMap = json['settings'] as Map<String, dynamic>;
      if (sMap['splash_policy'] is Map<String, dynamic>) {
        splashPolicy = SplashDisplaySettings.fromJson(
          sMap['splash_policy'] as Map<String, dynamic>,
        );
      }
    }

    return AppLayoutBundle(
      configRevision: _vInt(json['config_revision'], 0),
      upToDate: _vBool(json['up_to_date']),
      syncIntervalMinutes: _vInt(json['sync_interval_minutes'], 60),
      layouts: map,
      homeElements: elements,
      splashPolicy: splashPolicy,
    );
  }
}

String _vStr(Object? v, [String fallback = '']) {
  final s = (v ?? '').toString().trim();
  return s.isEmpty ? fallback : s;
}

int _vInt(Object? v, int fallback) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse((v ?? '').toString().trim()) ?? fallback;
}

bool _vBool(Object? v) {
  if (v is bool) return v;
  if (v is num) return v != 0;
  final s = (v ?? '').toString().trim().toLowerCase();
  return s == '1' || s == 'true' || s == 'yes';
}
