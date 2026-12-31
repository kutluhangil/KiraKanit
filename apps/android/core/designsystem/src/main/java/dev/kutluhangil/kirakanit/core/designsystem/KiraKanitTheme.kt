package dev.kutluhangil.kirakanit.core.designsystem

import android.provider.Settings
import androidx.compose.animation.core.FiniteAnimationSpec
import androidx.compose.animation.core.snap
import androidx.compose.animation.core.spring
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.LocalContentColor
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Typography
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.ReadOnlyComposable
import androidx.compose.runtime.remember
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.sp

private val LocalColors = staticCompositionLocalOf { KiraKanitLightColors }
private val LocalType = staticCompositionLocalOf { KiraType(FontFamily.Default) }
private val LocalReducedMotion = staticCompositionLocalOf { false }

/** The text styles of the app. Everything is Red Hat Display except hashes. */
class KiraType(family: FontFamily) {
    private val base = TextStyle(fontFamily = family)
    private fun style(size: TextUnit, weight: FontWeight, line: Float, tracking: TextUnit = 0.sp) =
        base.copy(fontSize = size, fontWeight = weight, lineHeight = size * line, letterSpacing = tracking)

    val hero = style(34.sp, FontWeight.ExtraBold, 1.12f, (-1).sp)
    val display = style(KiraKanitTypeSizes.display, FontWeight.ExtraBold, 1.12f, (-0.8).sp)
    val title = style(KiraKanitTypeSizes.title, FontWeight.ExtraBold, 1.2f, (-0.4).sp)
    val section = style(KiraKanitTypeSizes.section, FontWeight.Bold, 1.25f)
    val headline = style(KiraKanitTypeSizes.headline, FontWeight.Bold, 1.3f)
    val body = style(KiraKanitTypeSizes.body, FontWeight.Medium, 1.4f)
    val callout = style(KiraKanitTypeSizes.callout, FontWeight.Medium, 1.4f)
    val caption = style(KiraKanitTypeSizes.caption, FontWeight.SemiBold, 1.35f)
    val micro = style(KiraKanitTypeSizes.micro, FontWeight.Bold, 1.3f)
    val hash = TextStyle(fontFamily = FontFamily.Monospace, fontSize = KiraKanitTypeSizes.micro, lineHeight = KiraKanitTypeSizes.micro * 1.4f)
}

/** Colors, type and motion of the current theme. */
object KK {
    val colors: KiraKanitColors @Composable @ReadOnlyComposable get() = LocalColors.current
    val type: KiraType @Composable @ReadOnlyComposable get() = LocalType.current
    val reducedMotion: Boolean @Composable @ReadOnlyComposable get() = LocalReducedMotion.current

    @Composable
    fun <T> spring(): FiniteAnimationSpec<T> = if (reducedMotion) snap() else spring(dampingRatio = 0.78f, stiffness = 380f)
}

@Composable
fun KiraKanitTheme(
    fontFamily: FontFamily = FontFamily.Default,
    darkTheme: Boolean = isSystemInDarkTheme(),
    content: @Composable () -> Unit
) {
    val c = if (darkTheme) KiraKanitDarkColors else KiraKanitLightColors
    val type = remember(fontFamily) { KiraType(fontFamily) }
    val resolver = LocalContext.current.contentResolver
    val reducedMotion = remember(resolver) {
        Settings.Global.getFloat(resolver, Settings.Global.ANIMATOR_DURATION_SCALE, 1f) == 0f
    }
    val base = if (darkTheme) darkColorScheme() else lightColorScheme()
    val scheme = base.copy(
        primary = c.action,
        onPrimary = c.onAction,
        primaryContainer = c.primaryContainer,
        onPrimaryContainer = c.onPrimaryContainer,
        secondary = c.primary,
        onSecondary = c.onPrimary,
        secondaryContainer = c.primaryContainer,
        onSecondaryContainer = c.onPrimaryContainer,
        background = c.bg,
        onBackground = c.ink,
        surface = c.surface,
        onSurface = c.ink,
        surfaceVariant = c.surfaceSubtle,
        onSurfaceVariant = c.muted,
        surfaceContainerLowest = c.surface,
        surfaceContainerLow = c.surface,
        surfaceContainer = c.surface,
        surfaceContainerHigh = c.surface,
        surfaceContainerHighest = c.surfaceSubtle,
        outline = c.outline,
        outlineVariant = c.divider,
        error = c.pendingText,
        errorContainer = c.pendingContainer,
        onErrorContainer = c.pendingText
    )
    val typography = Typography(
        displaySmall = type.display,
        headlineSmall = type.title,
        titleLarge = type.title,
        titleMedium = type.headline,
        titleSmall = type.caption,
        bodyLarge = type.body,
        bodyMedium = type.callout,
        bodySmall = type.caption,
        labelLarge = type.headline,
        labelMedium = type.caption,
        labelSmall = type.micro
    )
    CompositionLocalProvider(
        LocalColors provides c,
        LocalType provides type,
        LocalReducedMotion provides reducedMotion
    ) {
        MaterialTheme(colorScheme = scheme, typography = typography) {
            CompositionLocalProvider(LocalContentColor provides c.ink, content = content)
        }
    }
}
