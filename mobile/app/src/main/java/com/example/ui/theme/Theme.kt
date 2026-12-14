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
    background = RihlaDarkBackground,
    onBackground = RihlaDarkOnBackground,
    surface = RihlaDarkSurface,
    onSurface = RihlaDarkOnSurface,
    surfaceVariant = RihlaDarkSurfaceVariant,
    onSurfaceVariant = RihlaDarkOnSurfaceVariant,
    outline = RihlaDarkOutline,
    error = Color(0xFFF28B82),
    onError = Color(0xFF601410),
    errorContainer = Color(0xFF8C1D18),
    onErrorContainer = Color(0xFFF9DEDC),
)

fun rihlaSemanticColorsForTheme(darkTheme: Boolean): RihlaSemanticColors {
    return if (darkTheme) {
        RihlaSemanticColors(
            success = Color(0xFF6DD59E),
            successContainer = Color(0xFF0E472A),
            warning = Color(0xFFF5B759),
            warningContainer = Color(0xFF533304),
            error = Color(0xFFF28B82),
            errorContainer = Color(0xFF631919),
            seatLadies = Color(0xFFE98EC8),
            seatLadiesContainer = Color(0xFF4F183B),
            seatAccessible = Color(0xFF7CA7FF),
            seatAccessibleContainer = Color(0xFF15326E),
            seatVip = Color(0xFFF3BA60),
            seatVipContainer = Color(0xFF4E3104),
            heroScrimTop = Color(0x28081422),
            heroScrimBottom = Color(0xDB0D1524),
            glassSurface = Color(0xCC1D273D),
            glassSurfaceElevated = Color(0xE0232F49),
            glassFieldBg = Color(0xB8182236),
            glassBorder = Color(0x36FFFFFF),
            glassStrokeSubtle = Color(0x3D4DAEEB),
            ambientGlowTeal = Color(0x33075D66),
            ambientGlowBlue = Color(0x2E0875B9),
            navDockSurface = Color(0xE61B2438),
            navDockBorder = Color(0x38FFFFFF),
        )
    } else {
        RihlaSemanticColors()
    }
}

@Composable
fun RihlaTheme(
    language: AppLanguage = AppLanguage.ARABIC,
    themeMode: ThemeMode = ThemeMode.SYSTEM,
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
