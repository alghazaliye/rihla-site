import 'package:flutter/material.dart';

import '../../core/config/network_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../domain/models/core_models.dart';

/// Approved classic trip card ported to Flutter inside the HAYYA NSAFFER design system.
/// Displays 12-hour formatted times, bus gallery pager, meta badges, seat progress bar,
/// and intentionally omits raw bus names from the card footer.
class TripCard extends StatefulWidget {
  const TripCard({
    super.key,
    required this.trip,
    required this.isArabic,
    required this.onTap,
    this.onDetailsTap,
  });

  final TripSummary trip;
  final bool isArabic;
  final VoidCallback onTap;
  final VoidCallback? onDetailsTap;

  @override
  State<TripCard> createState() => _TripCardState();
}

class _TripCardState extends State<TripCard> {
  final _galleryController = PageController();
  int _galleryIndex = 0;

  @override
  void dispose() {
    _galleryController.dispose();
    super.dispose();
  }

  String _formatBusTypeLabel(String? raw, bool isAr) {
    final clean = (raw ?? '').trim();
    if (clean.isEmpty) return '';
    return switch (clean.toLowerCase()) {
      'vip' || 'tourist' || 'tourism' || 'سياحي' => isAr ? 'سياحي' : 'Tourist',
      'standard' ||
      'normal' ||
      'regular' ||
      'economy' ||
      'اقتصادي' => isAr ? 'اقتصادي' : 'Economy',
      _ => clean,
    };
  }

  String _companyInitials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return widget.isArabic ? 'ه' : 'H';
    if (parts.length == 1) {
      return String.fromCharCodes(parts.first.runes.take(2));
    }
    return '${String.fromCharCode(parts[0].runes.first)}${String.fromCharCode(parts[1].runes.first)}';
  }

  @override
  Widget build(BuildContext context) {
    final trip = widget.trip;
    final isAr = widget.isArabic;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final scheme = theme.colorScheme;
    final logoUrl = NetworkConfig.resolveMediaUrl(trip.carrierLogoUrl);
    final galleryUrls = trip.galleryImages
        .map((e) => NetworkConfig.resolveMediaUrl(e))
        .whereType<String>()
        .take(3)
        .toList();

    final configuredTotal = trip.totalSeats > 0 ? trip.totalSeats : 0;
    final available = configuredTotal > 0
        ? trip.availableSeats.clamp(0, configuredTotal)
        : trip.availableSeats.clamp(0, 999);
    final seatRatio = configuredTotal > 0
        ? (available / configuredTotal).clamp(0.0, 1.0)
        : (available > 0 ? 0.65 : 0.0);
    final seatColor = available == 0
        ? AppColors.error
        : seatRatio <= 0.1
        ? AppColors.error
        : seatRatio <= 0.3
        ? AppColors.warning
        : AppColors.success;
    final seatText = available == 0
        ? (isAr ? 'مكتملة' : 'Full')
        : (isAr ? '$available مقعد متاح' : '$available seats left');
    final seatTotalSuffix = (available > 0 && configuredTotal > 0)
        ? (isAr ? ' / $configuredTotal' : ' / $configuredTotal')
        : '';

    final isIndirect = trip.journeyType.toLowerCase() == 'indirect';
    final journeyLabel = isIndirect
        ? (isAr ? 'غير مباشر' : 'Indirect')
        : (isAr ? 'مباشر' : 'Direct');
    final routeTypeLabel = trip.routeType.toLowerCase() == 'tourist'
        ? (isAr ? 'سياحي' : 'Tourist')
        : (isAr ? 'اقتصادي' : 'Economy');
    final tripTypeLabel = trip.tripType.toLowerCase() == 'international'
        ? (isAr ? 'دولي' : 'International')
        : (isAr ? 'محلي' : 'Domestic');
    final busTypeLabel = _formatBusTypeLabel(trip.busClassLabel, isAr);
    final hasRating = trip.ratingCount > 0 && (trip.rating ?? 0) > 0;
    final ratingText = hasRating
        ? '${trip.rating!.toStringAsFixed(1)} / 5 (${trip.ratingCount})'
        : (isAr ? 'لا توجد تقييمات بعد' : 'No ratings yet');
    final recLabel = (trip.ratingCount > 0 && trip.recommendationPercent >= 70)
        ? (isAr ? 'موصى به من العملاء' : 'Recommended')
        : (isAr ? 'متاحة للحجز' : 'Available');
    final hasBookableSeats = available > 0;
    final surfaceAlt = isDark
        ? AppColors.darkSurfaceAlt
        : AppColors.lightSurfaceAlt;
    final borderColor = isDark
        ? AppColors.darkOutline
        : AppColors.lightSurfaceBorder;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderColor),
        boxShadow: AppColors.softCardShadow(isDark),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Header Strip: Journey + Rating badges
          Container(
            color: surfaceAlt,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _PillBadge(
                  icon: Icons.alt_route_rounded,
                  label: journeyLabel,
                  backgroundColor: isIndirect
                      ? AppColors.warningSoft
                      : (isDark
                            ? AppColors.darkSurface
                            : AppColors.brandSkyTint),
                  foregroundColor: isIndirect
                      ? AppColors.warning
                      : scheme.onSurface,
                  iconColor: isIndirect
                      ? AppColors.warning
                      : AppColors.brandBlue,
                ),
                _PillBadge(
                  icon: Icons.star_rounded,
                  label: ratingText,
                  backgroundColor: isDark
                      ? AppColors.darkSurface
                      : Colors.white,
                  foregroundColor: scheme.onSurface,
                  iconColor: AppColors.brandGold,
                  borderColor: borderColor,
                ),
              ],
            ),
          ),

          // 2. Bus Image Carousel
          SizedBox(
            height: 132,
            child: Stack(
              fit: StackFit.expand,
              children: [
                DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: AppColors.heroGradient,
                  ),
                  child: galleryUrls.isNotEmpty
                      ? PageView.builder(
                          controller: _galleryController,
                          itemCount: galleryUrls.length,
                          onPageChanged: (i) =>
                              setState(() => _galleryIndex = i),
                          itemBuilder: (_, idx) => Image.network(
                            galleryUrls[idx],
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                _BusPlaceholder(tripNumber: trip.tripNumber),
                          ),
                        )
                      : _BusPlaceholder(tripNumber: trip.tripNumber),
                ),
                if (galleryUrls.length > 1)
                  Positioned(
                    bottom: 10,
                    left: 0,
                    right: 0,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(galleryUrls.length, (i) {
                        final active = i == _galleryIndex;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: active ? 20 : 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: active
                                ? Colors.white
                                : Colors.white.withOpacity(0.55),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        );
                      }),
                    ),
                  ),
                if (!hasBookableSeats)
                  PositionedDirectional(
                    top: 10,
                    end: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.error,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        seatText,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // 3. Card Body
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _MiniMetaBadge(
                      icon: Icons.directions_bus_rounded,
                      label: routeTypeLabel,
                    ),
                    _MiniMetaBadge(
                      icon: Icons.alt_route_rounded,
                      label: journeyLabel,
                    ),
                    _MiniMetaBadge(
                      icon: Icons.public_rounded,
                      label: tripTypeLabel,
                    ),
                    _PillBadge(
                      icon: Icons.check_circle_rounded,
                      label: recLabel,
                      backgroundColor: isDark
                          ? AppColors.success.withOpacity(0.22)
                          : AppColors.successSoft,
                      foregroundColor: AppColors.success,
                      iconColor: AppColors.success,
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Carrier Row
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkSurfaceAlt
                            : AppColors.brandSkyTint,
                        shape: BoxShape.circle,
                      ),
                      clipBehavior: Clip.antiAlias,
                      alignment: Alignment.center,
                      child: logoUrl != null
                          ? Padding(
                              padding: const EdgeInsets.all(4),
                              child: Image.network(
                                logoUrl,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => Text(
                                  _companyInitials(trip.carrierName),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.brandNavy,
                                  ),
                                ),
                              ),
                            )
                          : Text(
                              _companyInitials(trip.carrierName),
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                color: isDark
                                    ? scheme.onSurface
                                    : AppColors.brandNavy,
                              ),
                            ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            trip.carrierName.isNotEmpty
                                ? trip.carrierName
                                : (isAr ? 'شركة نقل' : 'Carrier'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 15.5,
                              color: scheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              if (busTypeLabel.isNotEmpty) ...[
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? AppColors.darkSurfaceAlt
                                        : AppColors.brandSkyTint,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    busTypeLabel,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: isDark
                                          ? scheme.secondary
                                          : AppColors.brandBlue,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                              ],
                              if (trip.tripNumber != null &&
                                  trip.tripNumber!.isNotEmpty)
                                Text(
                                  trip.tripNumber!,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                if (trip.departureTime.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(
                        Icons.calendar_month_rounded,
                        size: 16,
                        color: AppColors.brandBlue,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          BookingFormatters.formatTripDate(
                            trip.departureTime,
                            isAr,
                          ),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),

                // Route Timeline (12-hour format)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: surfaceAlt,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: borderColor),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              trip.originCityName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: scheme.onSurface,
                              ),
                            ),
                            Text(
                              isAr ? 'وقت المغادرة' : 'Departure',
                              style: TextStyle(
                                fontSize: 10.5,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            Text(
                              BookingFormatters.formatTime12Hour(
                                trip.departureTime,
                                isAr,
                              ),
                              maxLines: 1,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w900,
                                color: AppColors.brandBlue,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 18,
                                  height: 2,
                                  color: AppColors.brandBlue.withOpacity(0.4),
                                ),
                                Container(
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? AppColors.darkSurface
                                        : AppColors.brandSkyTint,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.directions_bus_rounded,
                                    size: 16,
                                    color: scheme.onSurface,
                                  ),
                                ),
                                Container(
                                  width: 18,
                                  height: 2,
                                  color: AppColors.brandBlue.withOpacity(0.4),
                                ),
                              ],
                            ),
                            if (trip.durationText.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(
                                trip.durationText,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              trip.destinationCityName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: scheme.onSurface,
                              ),
                            ),
                            Text(
                              trip.attendanceTime.isNotEmpty
                                  ? (isAr ? 'وقت الحضور' : 'Check-in')
                                  : (isAr ? 'وقت الوصول' : 'Arrival'),
                              style: TextStyle(
                                fontSize: 10.5,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            Text(
                              BookingFormatters.formatTime12Hour(
                                trip.attendanceTime.isNotEmpty
                                    ? trip.attendanceTime
                                    : trip.arrivalTime,
                                isAr,
                              ),
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w900,
                                color: scheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Seat progress
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.grid_view_rounded,
                          size: 15,
                          color: scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          isAr ? 'المقاعد المتاحة' : 'Available seats',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          seatText,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: seatColor,
                          ),
                        ),
                        if (seatTotalSuffix.isNotEmpty)
                          Text(
                            seatTotalSuffix,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: seatRatio,
                    minHeight: 6,
                    backgroundColor: scheme.outline.withOpacity(0.25),
                    color: seatColor,
                  ),
                ),
                const Divider(height: 16),

                // Price + CTA
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isAr ? 'السعر للفرد' : 'Per passenger',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          BookingFormatters.formatPrice(
                            trip.priceAmount,
                            trip.currencyCode,
                            isAr,
                          ),
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 19,
                            color: isDark
                                ? scheme.secondary
                                : AppColors.brandNavy,
                          ),
                        ),
                        if (trip.pricePreviousAmount != null &&
                            (trip.priceChangeType == 'increase' ||
                                trip.priceChangeType == 'decrease')) ...[
                          const SizedBox(height: 3),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: trip.priceChangeType == 'increase'
                                  ? AppColors.errorSoft
                                  : AppColors.successSoft,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              trip.priceChangeType == 'increase'
                                  ? (isAr
                                        ? '↑ زيادة في السعر'
                                        : '↑ Price increased')
                                  : (isAr
                                        ? '↓ تخفيض في السعر'
                                        : '↓ Price dropped'),
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: trip.priceChangeType == 'increase'
                                    ? AppColors.error
                                    : AppColors.success,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    SizedBox(
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: hasBookableSeats ? widget.onTap : null,
                        icon: hasBookableSeats
                            ? const Icon(Icons.arrow_forward_rounded, size: 18)
                            : const SizedBox.shrink(),
                        label: Text(
                          hasBookableSeats
                              ? (isAr ? 'احجز الآن' : 'Book Now')
                              : (isAr ? 'مكتملة' : 'Full'),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.brandNavy,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                        ),
                      ),
                    ),
                  ],
                ),

                // Footer Details button (intentionally WITHOUT bus name)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    onPressed: widget.onDetailsTap ?? widget.onTap,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      foregroundColor: AppColors.brandBlue,
                    ),
                    child: Text(
                      isAr ? 'تفاصيل الرحلة' : 'Trip details',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BusPlaceholder extends StatelessWidget {
  const _BusPlaceholder({this.tripNumber});
  final String? tripNumber;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.directions_bus_rounded,
            size: 46,
            color: Colors.white.withOpacity(0.92),
          ),
          if (tripNumber != null && tripNumber!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              tripNumber!,
              style: TextStyle(
                color: Colors.white.withOpacity(0.9),
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PillBadge extends StatelessWidget {
  const _PillBadge({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.iconColor,
    this.borderColor,
  });

  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color iconColor;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
        border: borderColor != null ? Border.all(color: borderColor!) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: iconColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: foregroundColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniMetaBadge extends StatelessWidget {
  const _MiniMetaBadge({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurfaceAlt : AppColors.lightSurfaceAlt,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: isDark ? AppColors.darkOutline : AppColors.lightSurfaceBorder,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.brandBlue),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
