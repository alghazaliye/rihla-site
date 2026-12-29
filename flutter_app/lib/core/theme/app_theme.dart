import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  static Color? _parseHex(String? raw) {
    final text = (raw ?? '').trim().replaceFirst('#', '');
    if (text.length == 6) {
      final v = int.tryParse('FF$text', radix: 16);
      if (v != null) return Color(v);
    } else if (text.length == 8) {
      final v = int.tryParse(text, radix: 16);
      if (v != null) return Color(v);
    }
    return null;
  }

  static ThemeData light({
    String? primaryHex,
    String? secondaryHex,
    String? backgroundHex,
  }) {
    final primary = _parseHex(primaryHex) ?? AppColors.brandNavy;
    final secondary = _parseHex(secondaryHex) ?? AppColors.brandBlue;
    final bg = _parseHex(backgroundHex) ?? AppColors.lightBg;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: primary,
          brightness: Brightness.light,
        ).copyWith(
          primary: primary,
          onPrimary: Colors.white,
          primaryContainer: AppColors.brandSkyTint,
          onPrimaryContainer: primary,
          secondary: secondary,
          onSecondary: Colors.white,
          secondaryContainer: AppColors.brandSkyTint,
          onSecondaryContainer: primary,
          tertiary: AppColors.brandTurquoise,
          onTertiary: Colors.white,
          surface: AppColors.lightSurface,
          onSurface: AppColors.lightText,
          surfaceContainerHighest: AppColors.lightSurfaceAlt,
          onSurfaceVariant: AppColors.lightTextMuted,
          outline: AppColors.lightOutline,
          outlineVariant: AppColors.lightSurfaceBorder,
          error: AppColors.error,
        );

    return _buildTheme(scheme, bg, AppColors.lightSurface);
  }

  static ThemeData dark({String? primaryHex, String? secondaryHex}) {
    final secondary = _parseHex(secondaryHex) ?? const Color(0xFF5CADFF);
    final scheme =
        ColorScheme.fromSeed(
          seedColor: _parseHex(primaryHex) ?? AppColors.brandBlue,
          brightness: Brightness.dark,
        ).copyWith(
          primary: const Color(0xFF3399FF),
          onPrimary: Colors.white,
          primaryContainer: const Color(0xFF1A355B),
          onPrimaryContainer: const Color(0xFFD6EAFF),
          secondary: secondary,
          onSecondary: const Color(0xFF042238),
          tertiary: const Color(0xFF2DD4BF),
          onTertiary: const Color(0xFF04302B),
          surface: AppColors.darkSurface,
          onSurface: AppColors.darkText,
          surfaceContainerHighest: AppColors.darkSurfaceAlt,
          onSurfaceVariant: AppColors.darkTextMuted,
          outline: AppColors.darkOutline,
          outlineVariant: AppColors.darkOutline,
          error: const Color(0xFFEF4444),
        );

    return _buildTheme(scheme, AppColors.darkBg, AppColors.darkNavDock);
  }

  static ThemeData _buildTheme(
    ColorScheme scheme,
    Color scaffoldBg,
    Color navBarBg,
  ) {
    final isDark = scheme.brightness == Brightness.dark;
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffoldBg,
      visualDensity: VisualDensity.adaptivePlatformDensity,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: isDark ? scaffoldBg : Colors.transparent,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: scheme.onSurface,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: isDark ? 0 : 0.8,
        shadowColor: AppColors.brandNavy.withOpacity(0.1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(
            color: isDark
                ? AppColors.darkOutline
                : AppColors.lightSurfaceBorder,
            width: 1,
          ),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? const Color(0xFF101829) : AppColors.lightSurfaceAlt,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: isDark
                ? scheme.outline.withOpacity(0.55)
                : AppColors.lightSurfaceBorder,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: isDark
                ? scheme.outline.withOpacity(0.45)
                : AppColors.lightSurfaceBorder,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.secondary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.error),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          backgroundColor: isDark ? scheme.primary : AppColors.brandNavy,
          foregroundColor: Colors.white,
          disabledBackgroundColor:
              (isDark ? scheme.primary : AppColors.brandNavy).withOpacity(0.48),
          disabledForegroundColor: Colors.white70,
          elevation: 0,
          shadowColor: AppColors.brandNavy.withOpacity(0.24),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.1,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(50),
          foregroundColor: isDark ? scheme.onSurface : AppColors.brandNavy,
          side: BorderSide(
            color: isDark ? scheme.outline : AppColors.lightOutline,
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: navBarBg,
        indicatorColor: scheme.primaryContainer,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        height: 70,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? scheme.secondary : scheme.onSurfaceVariant,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dividerTheme: DividerThemeData(
        color: isDark
            ? scheme.outline.withOpacity(0.35)
            : AppColors.lightSurfaceBorder,
        space: 1,
      ),
    );
  }
}
