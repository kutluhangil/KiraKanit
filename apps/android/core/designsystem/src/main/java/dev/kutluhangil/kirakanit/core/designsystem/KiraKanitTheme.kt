package dev.kutluhangil.kirakanit.core.designsystem

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Typography
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight

@Immutable
data class KiraKanitExtendedColors(
    val pendingText: Color,
    val pendingDot: Color,
    val divider: Color,
    val surfaceSubtle: Color,
    val muted: Color
)

val LocalKiraKanitColors = staticCompositionLocalOf {
    KiraKanitExtendedColors(
        pendingText = KiraKanitLightColors.pendingText,
        pendingDot = KiraKanitLightColors.pendingDot,
        divider = KiraKanitLightColors.divider,
        surfaceSubtle = KiraKanitLightColors.surfaceSubtle,
        muted = KiraKanitLightColors.muted
    )
}

private val LightColorScheme = lightColorScheme(
    primary = KiraKanitLightColors.primary,
    onPrimary = Color.White,
    primaryContainer = KiraKanitLightColors.primaryContainer,
    onPrimaryContainer = KiraKanitLightColors.onPrimaryContainer,
    background = KiraKanitLightColors.bgAndroid,
    onBackground = KiraKanitLightColors.ink,
    surface = KiraKanitLightColors.surface,
    onSurface = KiraKanitLightColors.ink,
    surfaceVariant = KiraKanitLightColors.surfaceSubtle,
    onSurfaceVariant = KiraKanitLightColors.muted,
    outline = KiraKanitLightColors.outline
)

private val DarkColorScheme = darkColorScheme(
    primary = KiraKanitDarkColors.primary,
    onPrimary = KiraKanitDarkColors.bg,
    primaryContainer = KiraKanitDarkColors.primaryContainer,
    onPrimaryContainer = KiraKanitDarkColors.onPrimaryContainer,
    background = KiraKanitDarkColors.bgAndroid,
    onBackground = KiraKanitDarkColors.ink,
    surface = KiraKanitDarkColors.surface,
    onSurface = KiraKanitDarkColors.ink,
    surfaceVariant = KiraKanitDarkColors.surfaceSubtle,
    onSurfaceVariant = KiraKanitDarkColors.muted,
    outline = KiraKanitDarkColors.outline
)

@Composable
fun KiraKanitTheme(
    darkTheme: Boolean = isSystemInDarkTheme(),
    displayFontFamily: FontFamily = FontFamily.Serif,
    bodyFontFamily: FontFamily = FontFamily.SansSerif,
    content: @Composable () -> Unit
) {
    val colorScheme = if (darkTheme) DarkColorScheme else LightColorScheme
    val extended = if (darkTheme) {
        KiraKanitExtendedColors(
            pendingText = KiraKanitDarkColors.pendingText,
            pendingDot = KiraKanitDarkColors.pendingDot,
            divider = KiraKanitDarkColors.divider,
            surfaceSubtle = KiraKanitDarkColors.surfaceSubtle,
            muted = KiraKanitDarkColors.muted
        )
    } else {
        KiraKanitExtendedColors(
            pendingText = KiraKanitLightColors.pendingText,
            pendingDot = KiraKanitLightColors.pendingDot,
            divider = KiraKanitLightColors.divider,
            surfaceSubtle = KiraKanitLightColors.surfaceSubtle,
            muted = KiraKanitLightColors.muted
        )
    }

    val typography = Typography(
        displayLarge = TextStyle(
            fontFamily = displayFontFamily,
            fontWeight = FontWeight.Bold,
            fontSize = KiraKanitTypeSizes.pageTitle
        ),
        headlineLarge = TextStyle(
            fontFamily = displayFontFamily,
            fontWeight = FontWeight.SemiBold,
            fontSize = KiraKanitTypeSizes.heroMetric
        ),
        headlineSmall = TextStyle(
            fontFamily = displayFontFamily,
            fontWeight = FontWeight.SemiBold,
            fontSize = KiraKanitTypeSizes.heroTitle
        ),
        titleLarge = TextStyle(
            fontFamily = bodyFontFamily,
            fontWeight = FontWeight.Bold,
            fontSize = KiraKanitTypeSizes.sectionTitle
        ),
        titleMedium = TextStyle(
            fontFamily = bodyFontFamily,
            fontWeight = FontWeight.SemiBold,
            fontSize = KiraKanitTypeSizes.cardTitle
        ),
        bodyMedium = TextStyle(
            fontFamily = bodyFontFamily,
            fontWeight = FontWeight.Normal,
            fontSize = KiraKanitTypeSizes.body
        ),
        bodySmall = TextStyle(
            fontFamily = bodyFontFamily,
            fontWeight = FontWeight.Normal,
            fontSize = KiraKanitTypeSizes.caption
        ),
        labelLarge = TextStyle(
            fontFamily = bodyFontFamily,
            fontWeight = FontWeight.SemiBold,
            fontSize = KiraKanitTypeSizes.chip
        )
    )

    CompositionLocalProvider(LocalKiraKanitColors provides extended) {
        MaterialTheme(
            colorScheme = colorScheme,
            typography = typography,
            content = content
        )
    }
}
