package com.example.ui.theme

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.unit.LayoutDirection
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

fun rihlaSemanticColorsForTheme(darkTheme: Boolean): RihlaSemanticColors {
    return if (darkTheme) {
        RihlaSemanticColors(
            success = Color(0xFF22C55E),
            successContainer = Color(0xFF0E3823),
            warning = Color(0xFFF3C649),
            warningContainer = Color(0xFF2B2412),
            error = Color(0xFFEF4444),
            errorContainer = Color(0xFF3E1818),
            seatLadies = Color(0xFFEC4899),
            seatLadiesContainer = Color(0xFF4F183B),
            seatAccessible = Color(0xFF1D8CF8),
            seatAccessibleContainer = Color(0xFF15326E),
            seatVip = Color(0xFFDBA026),
            seatVipContainer = Color(0xFF42310F),
            heroScrimTop = Color(0x28081422),
            heroScrimBottom = Color(0xE60B1221),
            brandTeal = RihlaDarkSecondary,
            brandBlue = RihlaDarkPrimary,
            glassSurface = Color(0xE6141D30),
            glassSurfaceElevated = Color(0xF0182238),
            glassFieldBg = Color(0xFF101829),
            glassBorder = Color(0xFF263450),
            glassStrokeSubtle = Color(0x4D1CB4F2),
            ambientGlowTeal = Color(0x2E1CB4F2),
            ambientGlowBlue = Color(0x330E84F5),
            navDockSurface = Color(0xFF0E1526),
            navDockBorder = Color(0xFF22304A),
        )
    } else {
        RihlaSemanticColors(
            navDockSurface = Color(0xFFF8FBFE),
            navDockBorder = Color(0xFFD9E5EC),
        )
    }
}

@Composable
fun RihlaTheme(
    language: AppLanguage = AppLanguage.ARABIC,
    themeMode: ThemeMode = ThemeMode.DARK,
    content: @Composable () -> Unit,
) {
    val darkTheme = when (themeMode) {
        ThemeMode.LIGHT -> false
        ThemeMode.DARK -> true
        ThemeMode.SYSTEM -> isSystemInDarkTheme()
    }
    val colorScheme = if (darkTheme) RihlaDarkColorScheme else RihlaLightColorScheme
    val layoutDirection = if (language == AppLanguage.ARABIC) {
        LayoutDirection.Rtl
    } else {
        LayoutDirection.Ltr
    }

    val semanticColors = rihlaSemanticColorsForTheme(darkTheme)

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
