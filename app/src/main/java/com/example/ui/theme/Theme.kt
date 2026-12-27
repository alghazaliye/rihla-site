package com.example.ui.theme

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.ColorScheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.unit.LayoutDirection
import androidx.core.graphics.ColorUtils
import com.example.domain.model.AndroidAppSettings
import com.example.domain.model.AppLanguage
import com.example.domain.model.ThemeMode

private val RihlaLightColorScheme = lightColorScheme(
    primary = RihlaPrimary,
    onPrimary = RihlaOnPrimary,
    primaryContainer = RihlaPrimaryContainer,
    onPrimaryContainer = RihlaOnPrimaryContainer,
    secondary = RihlaSecondary,
    onSecondary = RihlaOnSecondary,
    secondaryContainer = RihlaSecondaryContainer,
    onSecondaryContainer = RihlaOnSecondaryContainer,
    tertiary = RihlaTertiary,
    onTertiary = RihlaOnTertiary,
    tertiaryContainer = RihlaTertiaryContainer,
    onTertiaryContainer = RihlaOnTertiaryContainer,
    background = RihlaBackground,
    onBackground = RihlaOnBackground,
    surface = RihlaSurface,
    onSurface = RihlaOnSurface,
    surfaceVariant = RihlaSurfaceVariant,
    onSurfaceVariant = RihlaOnSurfaceVariant,
    outline = RihlaOutline,
    outlineVariant = RihlaOutlineVariant,
    error = RihlaError,
    onError = Color.White,
    errorContainer = RihlaErrorContainer,
    onErrorContainer = Color(0xFF4A0E0E),
)

private val RihlaDarkColorScheme = darkColorScheme(
    primary = RihlaDarkPrimary,
    onPrimary = RihlaDarkOnPrimary,
    primaryContainer = RihlaDarkPrimaryContainer,
    onPrimaryContainer = RihlaDarkOnPrimaryContainer,
    secondary = RihlaDarkSecondary,
    onSecondary = RihlaDarkOnSecondary,
    secondaryContainer = RihlaDarkSecondaryContainer,
    onSecondaryContainer = RihlaDarkOnSecondaryContainer,
    tertiary = RihlaDarkTertiary,
    onTertiary = RihlaDarkOnTertiary,
    tertiaryContainer = RihlaDarkTertiaryContainer,
    onTertiaryContainer = RihlaDarkOnTertiaryContainer,
    background = RihlaDarkBackground,
    onBackground = RihlaDarkOnBackground,
    surface = RihlaDarkSurface,
    onSurface = RihlaDarkOnSurface,
    surfaceVariant = RihlaDarkSurfaceVariant,
    onSurfaceVariant = RihlaDarkOnSurfaceVariant,
    outline = RihlaDarkOutline,
    outlineVariant = RihlaDarkOutlineVariant,
    error = Color(0xFFEF4444),
    onError = Color.White,
    errorContainer = Color(0xFF3E1818),
    onErrorContainer = Color(0xFFFCA5A5),
)

private fun parseServerColor(hex: String?): Color? {
    val cleaned = hex?.trim()?.removePrefix("#")?.takeIf { it.isNotEmpty() } ?: return null
    val argbHex = when (cleaned.length) {
        3 -> "FF${cleaned[0]}${cleaned[0]}${cleaned[1]}${cleaned[1]}${cleaned[2]}${cleaned[2]}"
        6 -> "FF$cleaned"
        8 -> cleaned
        else -> return null
    }
    val argbLong = argbHex.toLongOrNull(16) ?: return null
    return Color(argbLong)
}

private fun contrastingOnColor(bg: Color): Color {
    val luminance = ColorUtils.calculateLuminance(bg.toArgb())
    return if (luminance > 0.45) Color(0xFF0E1526) else Color.White
}

private fun applyServerBranding(
    base: ColorScheme,
    darkTheme: Boolean,
    settings: AndroidAppSettings?,
): ColorScheme {
    if (settings == null) return base
    val primary = parseServerColor(settings.primaryColorHex)
    val secondary = parseServerColor(settings.secondaryColorHex)
    val background = if (!darkTheme) parseServerColor(settings.backgroundColorHex) else null

    val primaryContainer = primary?.let {
        Color(
            ColorUtils.blendARGB(
                it.toArgb(),
                if (darkTheme) Color(0xFF0E1526).toArgb() else Color.White.toArgb(),
                if (darkTheme) 0.65f else 0.84f,
            ),
        )
    }
    val secondaryContainer = secondary?.let {
        Color(
            ColorUtils.blendARGB(
                it.toArgb(),
                if (darkTheme) Color(0xFF0E1526).toArgb() else Color.White.toArgb(),
                if (darkTheme) 0.65f else 0.84f,
            ),
        )
    }

    return base.copy(
        primary = primary ?: base.primary,
        onPrimary = primary?.let(::contrastingOnColor) ?: base.onPrimary,
        primaryContainer = primaryContainer ?: base.primaryContainer,
        onPrimaryContainer = primaryContainer?.let(::contrastingOnColor) ?: base.onPrimaryContainer,
        secondary = secondary ?: base.secondary,
        onSecondary = secondary?.let(::contrastingOnColor) ?: base.onSecondary,
        secondaryContainer = secondaryContainer ?: base.secondaryContainer,
        onSecondaryContainer = secondaryContainer?.let(::contrastingOnColor) ?: base.onSecondaryContainer,
        background = background ?: base.background,
        onBackground = background?.let(::contrastingOnColor) ?: base.onBackground,
    )
}

fun rihlaSemanticColorsForTheme(
    darkTheme: Boolean,
    serverSettings: AndroidAppSettings? = null,
): RihlaSemanticColors {
    val serverPrimary = parseServerColor(serverSettings?.primaryColorHex)
    val serverSecondary = parseServerColor(serverSettings?.secondaryColorHex)
    return if (darkTheme) {
        val base = RihlaSemanticColors(
            success = Color(0xFF22C55E),
            successContainer = Color(0xFF0E3823),
            warning = Color(0xFFF3C649),
            warningContainer = Color(0xFF2B2412),
            error = Color(0xFFEF4444),
            errorContainer = Color(0xFF3E1818),
            seatLadies = Color(0xFFEC4899),
            seatLadiesContainer = Color(0xFF4F183B),
            seatAccessible = Color(0xFF007BFF),
            seatAccessibleContainer = Color(0xFF15326E),
            seatVip = Color(0xFF16B8A6),
            seatVipContainer = Color(0xFF0B3B37),
            heroScrimTop = Color(0x28081422),
            heroScrimBottom = Color(0xE60B1221),
            brandTeal = RihlaDarkSecondary,
            brandBlue = RihlaDarkPrimary,
            glassSurface = Color(0xE6141D30),
            glassSurfaceElevated = Color(0xF0182238),
            glassFieldBg = Color(0xFF101829),
            glassBorder = Color(0xFF263450),
            glassStrokeSubtle = Color(0x4D16B8A6),
            ambientGlowTeal = Color(0x2E16B8A6),
            ambientGlowBlue = Color(0x33007BFF),
            navDockSurface = Color(0xFF0E1526),
            navDockBorder = Color(0xFF22304A),
            isDarkPalette = true,
        )
        base.copy(
            brandBlue = serverPrimary ?: base.brandBlue,
            brandTeal = serverSecondary ?: base.brandTeal,
            tripCardElectricBlue = serverPrimary ?: base.tripCardElectricBlue,
            tripCardCyanAccent = serverSecondary ?: base.tripCardCyanAccent,
        )
    } else {
        val base = RihlaSemanticColors(
            navDockSurface = Color(0xFFF8FBFE),
            navDockBorder = Color(0xFFD9E5EC),
            tripCardSurface = Color(0xFFFFFFFF),
            tripCardInnerSurface = Color(0xFFF3F7FA),
            tripCardBorder = Color(0xFFD9E5EC),
            tripCardTextPrimary = Color(0xFF0B2239),
            tripCardTextMuted = Color(0xFF475B66),
            tripCardAmberBadgeBg = Color(0xFFD6E9FF),
            tripCardAmberBadgeBorder = Color(0xFF007BFF),
            tripCardAmberBadgeText = Color(0xFF0B2D5D),
            tripCardGoldStart = Color(0xFF007BFF),
            tripCardGoldEnd = Color(0xFF0B2D5D),
            tripCardElectricBlue = Color(0xFF007BFF),
            tripCardElectricBlueEnd = Color(0xFF0063CC),
            tripCardCyanAccent = Color(0xFF16B8A6),
            tripCardSeatsGreen = Color(0xFF16A34A),
            tripCardSeatsTrack = Color(0xFFE2E8F0),
            tripCardHeaderPillBg = Color(0xFFEAF2F8),
            seatCanvasBg = Color(0xFFF3F7FA),
            seatBusChassis = Color(0xFFFFFFFF),
            seatBusBorder = Color(0xFFBFD0D9),
            seatUnavailableFill = Color(0xFFE2E8F0),
            seatUnavailableBorder = Color(0xFFCBD5E1),
            formFieldBg = Color(0xFFF8FBFE),
            formFieldBorder = Color(0xFFBFD0D9),
            isDarkPalette = false,
        )
        base.copy(
            brandBlue = serverPrimary ?: base.brandBlue,
            brandTeal = serverSecondary ?: base.brandTeal,
            tripCardElectricBlue = serverPrimary ?: base.tripCardElectricBlue,
            tripCardCyanAccent = serverSecondary ?: base.tripCardCyanAccent,
        )
    }
}

fun resolveEffectiveDarkTheme(
    themeMode: ThemeMode,
    systemIsDark: Boolean,
    serverSettings: AndroidAppSettings? = null,
): Boolean {
    return when (serverSettings?.darkModePolicy?.trim()?.lowercase()) {
        "force_dark" -> true
        "force_light" -> false
        "system" -> systemIsDark
        else -> when (themeMode) {
            ThemeMode.LIGHT -> false
            ThemeMode.DARK -> true
            ThemeMode.SYSTEM -> systemIsDark
        }
    }
}

fun resolveEffectiveLayoutDirection(
    language: AppLanguage,
    serverSettings: AndroidAppSettings? = null,
): LayoutDirection {
    return when (serverSettings?.forceDirection?.trim()?.lowercase()) {
        "rtl" -> LayoutDirection.Rtl
        "ltr" -> LayoutDirection.Ltr
        else -> if (language == AppLanguage.ARABIC) LayoutDirection.Rtl else LayoutDirection.Ltr
    }
}

@Composable
fun RihlaTheme(
    language: AppLanguage = AppLanguage.ARABIC,
    themeMode: ThemeMode = ThemeMode.DARK,
    serverSettings: AndroidAppSettings? = null,
    content: @Composable () -> Unit,
) {
    val darkTheme = resolveEffectiveDarkTheme(themeMode, isSystemInDarkTheme(), serverSettings)
    val baseScheme = if (darkTheme) RihlaDarkColorScheme else RihlaLightColorScheme
    val colorScheme = applyServerBranding(baseScheme, darkTheme, serverSettings)
    val layoutDirection = resolveEffectiveLayoutDirection(language, serverSettings)

    val semanticColors = rihlaSemanticColorsForTheme(darkTheme, serverSettings)

    CompositionLocalProvider(
        LocalLayoutDirection provides layoutDirection,
        LocalRihlaSemanticColors provides semanticColors,
    ) {
        MaterialTheme(
            colorScheme = colorScheme,
            typography = RihlaTypography,
            shapes = RihlaShapes,
            content = content,
        )
    }
}
