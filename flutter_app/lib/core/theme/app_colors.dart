import 'package:flutter/material.dart';

/// HAYYA NSAFFER Apple-inspired brand palette aligned with the reference design.
class AppColors {
  AppColors._();

  // Brand Core
  static const Color brandNavy = Color(0xFF0A2E5C);
  static const Color brandNavyDeep = Color(0xFF082246);
  static const Color brandBlue = Color(0xFF157DFB);
  static const Color brandBlueSoft = Color(0xFF2B88FA);
  static const Color brandSkyTint = Color(0xFFE5F1FE);
  static const Color brandGold = Color(0xFFF4B400);
  static const Color brandTurquoise = Color(0xFF16B8A6);
  static const Color brandWhite = Color(0xFFFFFFFF);

  // Light Airy Apple-Style Surfaces
  static const Color lightBg = Color(0xFFF3F8FF);
  static const Color lightBgBottom = Color(0xFFEBF3FC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceAlt = Color(0xFFF2F6FC);
  static const Color lightSurfaceBorder = Color(0xFFE2ECF7);
  static const Color lightText = Color(0xFF0A2E5C);
  static const Color lightTextBody = Color(0xFF263B59);
  static const Color lightTextMuted = Color(0xFF6B7F99);
  static const Color lightOutline = Color(0xFFCFE0F2);

  // Dark Midnight-Navy Surfaces
  static const Color darkBg = Color(0xFF0B1221);
  static const Color darkSurface = Color(0xFF141D30);
  static const Color darkSurfaceAlt = Color(0xFF1A253B);
  static const Color darkText = Color(0xFFF8FAFC);
  static const Color darkTextMuted = Color(0xFF94A3B8);
  static const Color darkOutline = Color(0xFF28354E);
  static const Color darkNavDock = Color(0xFF121B2E);

  // Semantic Status
  static const Color success = Color(0xFF1E8E5A);
  static const Color successSoft = Color(0xFFDDF5E8);
  static const Color warning = Color(0xFFC87A19);
  static const Color warningSoft = Color(0xFFFDF0DC);
  static const Color error = Color(0xFFE53935);
  static const Color errorSoft = Color(0xFFFDEAEA);

  // Seat Map Semantic Colors
  static const Color seatAvailable = Color(0xFFE3EFFD);
  static const Color seatSelected = Color(0xFF22C55E);
  static const Color seatBooked = Color(0xFF94A3B8);
  static const Color seatUnavailable = Color(0xFF334155);
  static const Color seatVip = Color(0xFF0F9E8E);
  static const Color seatLadies = Color(0xFFEC4899);
  static const Color seatMale = Color(0xFF157DFB);
  static const Color seatAccessible = Color(0xFF157DFB);

  // Soft Ambient Shadows
  static List<BoxShadow> softCardShadow(bool isDark) => isDark
      ? const []
      : [
          BoxShadow(
            color: brandNavy.withOpacity(0.06),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: brandNavy.withOpacity(0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ];

  static List<BoxShadow> floatingPillShadow(bool isDark) => isDark
      ? [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ]
      : [
          BoxShadow(
            color: brandNavy.withOpacity(0.11),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
          BoxShadow(
            color: brandNavy.withOpacity(0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ];

  static const LinearGradient lightScaffoldGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFFF7FAFF),
      Color(0xFFF1F7FF),
      Color(0xFFEAF3FD),
    ],
  );

  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0A2E5C), Color(0xFF0E4785), Color(0xFF1477B5)],
  );

  static const LinearGradient heroSkyFallbackGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF7BC0F8), Color(0xFFAED8FB), Color(0xFF0A2E5C)],
  );

  static const LinearGradient primaryButtonGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFF0A2E5C), Color(0xFF103F7A)],
  );
}
