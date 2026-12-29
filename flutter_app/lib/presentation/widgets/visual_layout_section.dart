import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/network_config.dart';
import '../../domain/models/core_models.dart';
import '../../domain/models/visual_layout_models.dart';

/// محرك عرض التصميم المنشور من مصمم التطبيق المرئي على لوحة التحكم.
///
/// يعكس سلوك المرجع الأصلي `DynamicVisualLayoutSection.kt` بدقة:
///   - عناصر `divider` تُعرض كفواصل.
///   - عناصر `button` تُعرض بأشكال rounded/pill/outline/square.
///   - بقية الأنواع تُعرض كبطاقة (خلفية + حدود + حواف + صورة + عنوان + نص).
///   - الربط الحي يعتمد APIs حقيقية فقط: upcoming_trips / destinations / companies،
///     و`offers` يعرض ملاحظة فارغة صادقة لعدم وجود نقطة نهاية مخصّصة.
///
/// لا يُنشئ أي بيانات وهمية، ولا يعرض أي مسودة (الخادم يخدم المنشور فقط).
class VisualLayoutSection extends StatelessWidget {
  const VisualLayoutSection({
    super.key,
    required this.layout,
    required this.isArabic,
    required this.onAction,
    this.liveTrips = const [],
    this.isLoadingTrips = false,
    this.tripsError,
    this.liveDestinations = const [],
    this.isLoadingDestinations = false,
    this.destinationsError,
    this.onSelectTrip,
    this.onSelectDestination,
    this.horizontalPadding = 16,
  });

  final VisualLayoutScreen? layout;
  final bool isArabic;

  /// يُستدعى عند النقر على عنصر له إجراء آمن (أو فتح رابط خارجي).
  final void Function(String action, String? actionUrl) onAction;

  final List<TripSummary> liveTrips;
  final bool isLoadingTrips;
  final String? tripsError;
  final List<CityOption> liveDestinations;
  final bool isLoadingDestinations;
  final String? destinationsError;
  final void Function(TripSummary trip)? onSelectTrip;
  final void Function(CityOption city)? onSelectDestination;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    final elements = layout?.visibleElements() ?? const [];
    if (elements.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final element in elements)
            _VisualElementCard(
              key: ValueKey('vb_el_${element.id}'),
              element: element,
              isArabic: isArabic,
              onAction: onAction,
              liveTrips: liveTrips,
              isLoadingTrips: isLoadingTrips,
              tripsError: tripsError,
              liveDestinations: liveDestinations,
              isLoadingDestinations: isLoadingDestinations,
              destinationsError: destinationsError,
              onSelectTrip: onSelectTrip,
              onSelectDestination: onSelectDestination,
            ),
        ],
      ),
    );
  }
}

class _VisualElementCard extends StatelessWidget {
  const _VisualElementCard({
    super.key,
    required this.element,
    required this.isArabic,
    required this.onAction,
    required this.liveTrips,
    required this.isLoadingTrips,
    required this.tripsError,
    required this.liveDestinations,
    required this.isLoadingDestinations,
    required this.destinationsError,
    required this.onSelectTrip,
    required this.onSelectDestination,
  });

  final VisualLayoutElement element;
  final bool isArabic;
  final void Function(String action, String? actionUrl) onAction;
  final List<TripSummary> liveTrips;
  final bool isLoadingTrips;
  final String? tripsError;
  final List<CityOption> liveDestinations;
  final bool isLoadingDestinations;
  final String? destinationsError;
  final void Function(TripSummary trip)? onSelectTrip;
  final void Function(CityOption city)? onSelectDestination;

  @override
  Widget build(BuildContext context) {
    final p = element.props;
    final theme = Theme.of(context);
    final bgColor = parseSafeHexColor(p.bgColor, theme.colorScheme.surface);
    final textColor = parseSafeHexColor(
      p.textColor,
      theme.colorScheme.onSurface,
    );
    final borderColor = parseSafeHexColor(
      p.borderColor,
      theme.colorScheme.outlineVariant,
    );
    final title = p.localizedTitle(isArabic);
    final body = p.localizedBody(isArabic);
    final align = switch (p.align) {
      'center' => TextAlign.center,
      'end' => TextAlign.end,
      _ => TextAlign.start,
    };
    final weight = switch (p.fontWeight) {
      'bold' => FontWeight.w700,
      'semibold' => FontWeight.w600,
      'medium' => FontWeight.w500,
      _ => FontWeight.w400,
    };
    final radius = BorderRadius.circular(p.cornerRadius.toDouble());
    final type = element.type;

    if (type == VisualElementTypes.divider) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Divider(
          color: bgColor,
          thickness: (p.borderWidth > 0 ? p.borderWidth : 1).toDouble(),
          height: 8,
        ),
      );
    }

    if (type == VisualElementTypes.button) {
      return _buildButton(
        context,
        p,
        title,
        textColor,
        bgColor,
        radius,
        weight,
      );
    }

    // كل الأنواع الأخرى تُعرض كبطاقة (مطابق للفرع الافتراضي في المرجع الأصلي).
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (p.hasImage) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: _buildImage(p),
          ),
          if (title.isNotEmpty || body.isNotEmpty) const SizedBox(height: 8),
        ],
        if (title.isNotEmpty)
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(
                _iconFor(type, p.icon),
                size: p.fontSize + 4,
                color: textColor,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  textAlign: align,
                  style: TextStyle(
                    color: textColor,
                    fontSize: p.fontSize.toDouble(),
                    fontWeight: weight,
                  ),
                ),
              ),
            ],
          ),
        if (body.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            body,
            textAlign: align,
            style: TextStyle(
              color: textColor.withOpacity(0.88),
              fontSize: (p.fontSize - 2).clamp(11, 36).toDouble(),
            ),
          ),
        ],
        ..._buildLiveBlock(context, element, textColor),
      ],
    );

    final box = Container(
      width: double.infinity,
      constraints: BoxConstraints(
        minHeight: p.heightDp > 0 ? p.heightDp.toDouble() : 0,
      ),
      padding: EdgeInsets.all(p.paddingDp.toDouble()),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: radius,
        border: p.borderWidth > 0
            ? Border.all(color: borderColor, width: p.borderWidth.toDouble())
            : null,
      ),
      child: content,
    );

    final withAction = p.hasAction
        ? InkWell(
            borderRadius: radius,
            onTap: () =>
                onAction(p.action, p.actionUrl.isEmpty ? null : p.actionUrl),
            child: box,
          )
        : box;

    return Padding(
      padding: EdgeInsets.only(bottom: p.marginBottomDp.toDouble()),
      child: Align(
        alignment: isArabic ? Alignment.centerRight : Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: p.widthFactor,
          alignment: isArabic ? Alignment.centerRight : Alignment.centerLeft,
          child: withAction,
        ),
      ),
    );
  }

  Widget _buildImage(VisualLayoutProps p) {
    final resolved = NetworkConfig.resolveMediaUrl(p.imageUrl);
    final fit = switch (p.imageFit) {
      'contain' => BoxFit.contain,
      'fill' => BoxFit.fill,
      _ => BoxFit.cover,
    };
    // مطابق للمرجع الأصلي: ارتفاع الصورة ثابت 148dp؛ height_dp يخصّ ارتفاع البطاقة لا الصورة.
    const height = 148.0;
    if (resolved == null) {
      return SizedBox(
        height: height,
        child: const Center(child: Icon(Icons.image_outlined, size: 32)),
      );
    }
    return Image.network(
      resolved,
      height: height,
      width: double.infinity,
      fit: fit,
      errorBuilder: (_, __, ___) => SizedBox(
        height: height,
        child: const Center(child: Icon(Icons.broken_image_outlined, size: 32)),
      ),
    );
  }

  Widget _buildButton(
    BuildContext context,
    VisualLayoutProps p,
    String title,
    Color textColor,
    Color bgColor,
    BorderRadius radius,
    FontWeight weight,
  ) {
    final shape = switch (p.buttonShape) {
      'pill' => BorderRadius.circular(999),
      'square' => BorderRadius.circular(4),
      _ => radius,
    };
    final label = title.isNotEmpty ? title : (isArabic ? 'متابعة' : 'Continue');
    final child = Text(
      label,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: p.fontSize.toDouble(),
        fontWeight: weight,
        color: textColor,
      ),
    );
    final isOutline = p.buttonShape == 'outline';
    final button = SizedBox(
      width: double.infinity,
      height: 48,
      child: isOutline
          ? OutlinedButton(
              onPressed: () =>
                  onAction(p.action, p.actionUrl.isEmpty ? null : p.actionUrl),
              style: OutlinedButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: shape),
                side: BorderSide(color: bgColor, width: 1.5),
              ),
              child: child,
            )
          : ElevatedButton(
              onPressed: () =>
                  onAction(p.action, p.actionUrl.isEmpty ? null : p.actionUrl),
              style: ElevatedButton.styleFrom(
                backgroundColor: bgColor,
                foregroundColor: textColor,
                shape: RoundedRectangleBorder(borderRadius: shape),
              ),
              child: child,
            ),
    );
    return Padding(
      padding: EdgeInsets.only(bottom: p.marginBottomDp.toDouble()),
      child: Align(
        alignment: isArabic ? Alignment.centerRight : Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: p.widthFactor,
          alignment: isArabic ? Alignment.centerRight : Alignment.centerLeft,
          child: KeyedSubtree(
            key: ValueKey('vb_button_${element.id}'),
            child: button,
          ),
        ),
      ),
    );
  }

  List<Widget> _buildLiveBlock(
    BuildContext context,
    VisualLayoutElement element,
    Color textColor,
  ) {
    switch (element.props.dataSource) {
      case VisualDataSources.upcomingTrips:
        return [
          const SizedBox(height: 8),
          _LiveUpcomingTrips(
            elementId: element.id,
            trips: liveTrips,
            isLoading: isLoadingTrips,
            errorMessage: tripsError,
            isArabic: isArabic,
            accent: textColor,
            onSelectTrip: onSelectTrip,
          ),
        ];
      case VisualDataSources.destinations:
        return [
          const SizedBox(height: 8),
          _LiveDestinations(
            elementId: element.id,
            cities: liveDestinations,
            isLoading: isLoadingDestinations,
            errorMessage: destinationsError,
            isArabic: isArabic,
            accent: textColor,
            onSelectDestination: onSelectDestination,
          ),
        ];
      case VisualDataSources.companies:
        return [
          const SizedBox(height: 8),
          _LiveCompanies(
            elementId: element.id,
            trips: liveTrips,
            isLoading: isLoadingTrips,
            errorMessage: tripsError,
            isArabic: isArabic,
            accent: textColor,
          ),
        ];
      case VisualDataSources.offers:
        return [
          const SizedBox(height: 6),
          Text(
            isArabic
                ? 'لا توجد عروض متاحة حاليًا.'
                : 'No offers available right now.',
            key: ValueKey('vb_offers_empty_${element.id}'),
            style: TextStyle(fontSize: 12, color: textColor.withOpacity(0.72)),
          ),
        ];
      default:
        return const [];
    }
  }
}

class _LiveUpcomingTrips extends StatelessWidget {
  const _LiveUpcomingTrips({
    required this.elementId,
    required this.trips,
    required this.isLoading,
    required this.errorMessage,
    required this.isArabic,
    required this.accent,
    required this.onSelectTrip,
  });

  final String elementId;
  final List<TripSummary> trips;
  final bool isLoading;
  final String? errorMessage;
  final bool isArabic;
  final Color accent;
  final void Function(TripSummary trip)? onSelectTrip;

  @override
  Widget build(BuildContext context) {
    if (isLoading && trips.isEmpty) {
      final row = Row(
        children: [
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: accent),
          ),
          const SizedBox(width: 8),
          Text(
            isArabic ? 'جارٍ تحميل الرحلات...' : 'Loading trips...',
            style: TextStyle(fontSize: 12, color: accent.withOpacity(0.8)),
          ),
        ],
      );
      return row;
    }
    if (errorMessage != null && trips.isEmpty) {
      return Text(
        errorMessage!,
        style: TextStyle(
          fontSize: 12,
          color: Theme.of(context).colorScheme.error,
        ),
      );
    }
    if (trips.isEmpty) {
      return Text(
        isArabic
            ? 'لا توجد رحلات قادمة حاليًا.'
            : 'No upcoming trips available.',
        style: TextStyle(fontSize: 12, color: accent.withOpacity(0.72)),
      );
    }
    return SizedBox(
      height: 62,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: trips.take(5).length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final trip = trips[i];
          return InkWell(
            key: ValueKey('vb_live_trip_${trip.id}'),
            borderRadius: BorderRadius.circular(12),
            onTap: onSelectTrip == null ? null : () => onSelectTrip!(trip),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${trip.originCityName} ← ${trip.destinationCityName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '${trip.carrierName} · ${trip.priceAmount.toInt()} ${trip.currencyCode}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _LiveDestinations extends StatelessWidget {
  const _LiveDestinations({
    required this.elementId,
    required this.cities,
    required this.isLoading,
    required this.errorMessage,
    required this.isArabic,
    required this.accent,
    required this.onSelectDestination,
  });

  final String elementId;
  final List<CityOption> cities;
  final bool isLoading;
  final String? errorMessage;
  final bool isArabic;
  final Color accent;
  final void Function(CityOption city)? onSelectDestination;

  @override
  Widget build(BuildContext context) {
    if (isLoading && cities.isEmpty) {
      return SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(strokeWidth: 2, color: accent),
      );
    }
    if (errorMessage != null && cities.isEmpty) {
      return Text(
        errorMessage!,
        style: TextStyle(
          fontSize: 12,
          color: Theme.of(context).colorScheme.error,
        ),
      );
    }
    if (cities.isEmpty) {
      return Text(
        isArabic ? 'لا توجد وجهات متاحة حاليًا.' : 'No destinations available.',
        style: TextStyle(fontSize: 12, color: accent.withOpacity(0.72)),
      );
    }
    final shown = cities.take(8).toList();
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: shown.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final city = shown[i];
          return InkWell(
            key: ValueKey('vb_live_city_${city.id}'),
            borderRadius: BorderRadius.circular(999),
            onTap: onSelectDestination == null
                ? null
                : () => onSelectDestination!(city),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                children: [
                  const Icon(Icons.location_city_rounded, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    city.localizedName(isArabic),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _LiveCompanies extends StatelessWidget {
  const _LiveCompanies({
    required this.elementId,
    required this.trips,
    required this.isLoading,
    required this.errorMessage,
    required this.isArabic,
    required this.accent,
  });

  final String elementId;
  final List<TripSummary> trips;
  final bool isLoading;
  final String? errorMessage;
  final bool isArabic;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final carriers = <String, String?>{};
    for (final t in trips) {
      final name = t.carrierName.trim();
      if (name.isEmpty) continue;
      carriers.putIfAbsent(name, () => t.carrierLogoUrl);
      if (carriers.length >= 8) break;
    }

    if (isLoading && carriers.isEmpty) {
      return SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(strokeWidth: 2, color: accent),
      );
    }
    if (errorMessage != null && carriers.isEmpty) {
      return Text(
        errorMessage!,
        style: TextStyle(
          fontSize: 12,
          color: Theme.of(context).colorScheme.error,
        ),
      );
    }
    if (carriers.isEmpty) {
      return Text(
        isArabic
            ? 'لا توجد شركات نقل معروضة حاليًا.'
            : 'No carriers available right now.',
        style: TextStyle(fontSize: 12, color: accent.withOpacity(0.72)),
      );
    }
    final names = carriers.keys.toList();
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: names.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final name = names[i];
          final logo = NetworkConfig.resolveMediaUrl(carriers[name]);
          return Container(
            key: ValueKey('vb_live_company_${name.hashCode}'),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                if (logo != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.network(
                      logo,
                      width: 22,
                      height: 22,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          const Icon(Icons.directions_bus_rounded, size: 18),
                    ),
                  )
                else
                  const Icon(Icons.directions_bus_rounded, size: 18),
                const SizedBox(width: 8),
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// يحوّل "#RRGGBB" إلى Color بأمان، ويعيد fallback عند عدم الصلاحية (مطابق لـ parseSafeHexColor).
Color parseSafeHexColor(String hex, Color fallback) {
  final cleaned = hex.trim().replaceFirst('#', '');
  if (cleaned.length != 6) return fallback;
  final value = int.tryParse(cleaned, radix: 16);
  if (value == null) return fallback;
  return Color(0xFF000000 | value);
}

IconData _iconFor(String type, String iconToken) {
  // أولوية الرمز الصريح من المصمم ثم النوع.
  final byIcon = _iconTokens[iconToken];
  if (byIcon != null) return byIcon;
  return _iconByType[type] ?? Icons.widgets_outlined;
}

const Map<String, IconData> _iconTokens = {
  'megaphone': Icons.campaign_rounded,
  'campaign': Icons.campaign_rounded,
  'info': Icons.info_outline_rounded,
  'offer': Icons.local_offer_rounded,
  'tag': Icons.local_offer_rounded,
  'search': Icons.search_rounded,
  'bus': Icons.directions_bus_rounded,
  'location': Icons.location_city_rounded,
  'image': Icons.image_outlined,
  'star': Icons.star_rounded,
  'list': Icons.list_rounded,
  'check': Icons.check_circle_outline_rounded,
  'phone': Icons.phone_rounded,
  'mail': Icons.mail_outline_rounded,
  'shield': Icons.shield_outlined,
  'ticket': Icons.confirmation_number_outlined,
};

const Map<String, IconData> _iconByType = {
  VisualElementTypes.announcement: Icons.campaign_rounded,
  VisualElementTypes.infoBox: Icons.info_outline_rounded,
  VisualElementTypes.offerCard: Icons.local_offer_rounded,
  VisualElementTypes.searchField: Icons.search_rounded,
  VisualElementTypes.companyCard: Icons.directions_bus_rounded,
  VisualElementTypes.tripCard: Icons.directions_bus_rounded,
  VisualElementTypes.destinationCard: Icons.location_city_rounded,
  VisualElementTypes.banner: Icons.campaign_rounded,
  VisualElementTypes.image: Icons.image_outlined,
  VisualElementTypes.logo: Icons.directions_bus_rounded,
  VisualElementTypes.icon_: Icons.star_rounded,
  VisualElementTypes.list: Icons.list_rounded,
  VisualElementTypes.section: Icons.grid_view_rounded,
  VisualElementTypes.background: Icons.palette_outlined,
  VisualElementTypes.inputField: Icons.input_rounded,
};

/// يُنفّذ فتح رابط خارجي آمن (https فقط) — يُستخدم في الإجراء `external_url`.
Future<bool> openSafeExternalUrl(String? url) async {
  final resolved = NetworkConfig.resolveLinkUrl(url);
  if (resolved == null) return false;
  final uri = Uri.tryParse(resolved);
  if (uri == null || uri.scheme != 'https') return false;
  return launchUrl(uri, mode: LaunchMode.externalApplication);
}
