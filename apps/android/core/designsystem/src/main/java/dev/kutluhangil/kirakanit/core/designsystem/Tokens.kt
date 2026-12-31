// GENERATED FILE — DO NOT EDIT.
// Source: shared/tokens/tokens.json
// Regenerate: node tools/gen-tokens.mjs

package dev.kutluhangil.kirakanit.core.designsystem

import androidx.compose.runtime.Immutable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

@Immutable
class KiraKanitColors(
    val bg: Color,
    val surface: Color,
    val surfaceSubtle: Color,
    val ink: Color,
    val muted: Color,
    val onBgMuted: Color,
    val primary: Color,
    val onPrimary: Color,
    val primaryContainer: Color,
    val onPrimaryContainer: Color,
    val action: Color,
    val onAction: Color,
    val pendingText: Color,
    val pendingContainer: Color,
    val pendingDot: Color,
    val divider: Color,
    val outline: Color,
    val modelBase: Color,
    val modelSlab: Color,
    val modelWall: Color,
    val modelWallSide: Color,
    val modelEmpty: Color,
    val modelEmptyStripe: Color,
    val roof: Color,
    val roofShade: Color,
)

val KiraKanitLightColors = KiraKanitColors(
    bg = Color(0xFFBFD9D3),
    surface = Color(0xFFFFFFFF),
    surfaceSubtle = Color(0xFFEDF4F2),
    ink = Color(0xFF12312B),
    muted = Color(0xFF3B5A53),
    onBgMuted = Color(0xFF2C5149),
    primary = Color(0xFF12312B),
    onPrimary = Color(0xFFFFFFFF),
    primaryContainer = Color(0xFFD5EBE4),
    onPrimaryContainer = Color(0xFF12312B),
    action = Color(0xFFCF3D19),
    onAction = Color(0xFFFFFFFF),
    pendingText = Color(0xFF9E2C0F),
    pendingContainer = Color(0xFFFBE0D8),
    pendingDot = Color(0xFFCF3D19),
    divider = Color(0xFFDDE8E5),
    outline = Color(0xFFA5C6BF),
    modelBase = Color(0xFFA5C6BF),
    modelSlab = Color(0xFFF4F8F6),
    modelWall = Color(0xFFFFFFFF),
    modelWallSide = Color(0xFFDDE8E5),
    modelEmpty = Color(0xFFFFFFFF),
    modelEmptyStripe = Color(0xFFF7D9CF),
    roof = Color(0xFFE4572E),
    roofShade = Color(0xFFB93E1B),
)

val KiraKanitDarkColors = KiraKanitColors(
    bg = Color(0xFF0F2420),
    surface = Color(0xFF1A3831),
    surfaceSubtle = Color(0xFF24483F),
    ink = Color(0xFFEAF4F0),
    muted = Color(0xFFA9C6BE),
    onBgMuted = Color(0xFFA9C6BE),
    primary = Color(0xFFEAF4F0),
    onPrimary = Color(0xFF0F2420),
    primaryContainer = Color(0xFF2C5A4F),
    onPrimaryContainer = Color(0xFFEAF4F0),
    action = Color(0xFFFF8460),
    onAction = Color(0xFF2A0E05),
    pendingText = Color(0xFFFFB39C),
    pendingContainer = Color(0xFF4A2318),
    pendingDot = Color(0xFFFF8460),
    divider = Color(0xFF2C5148),
    outline = Color(0xFF41685E),
    modelBase = Color(0xFF0A1A17),
    modelSlab = Color(0xFF294A42),
    modelWall = Color(0xFFF1F7F5),
    modelWallSide = Color(0xFFC3D6D0),
    modelEmpty = Color(0xFF2F5148),
    modelEmptyStripe = Color(0xFF5B3428),
    roof = Color(0xFFE4572E),
    roofShade = Color(0xFFB93E1B),
)

object KiraKanitModelColors {
    val salon = Color(0xFFE9A45B)
    val mutfak = Color(0xFFF6DC8C)
    val banyo = Color(0xFF8CC7E3)
    val yatak = Color(0xFFB9A4E0)
    val yatak2 = Color(0xFFF2A3A0)
    val balkon = Color(0xFF7DBB84)
    val antre = Color(0xFFE8E2D2)
    val wc = Color(0xFFA7D5E8)
    val sayac = Color(0xFFD5D2C8)
    val diger = Color(0xFFD9C3A5)
    val blue = Color(0xFF2F6F8F)
    val cream = Color(0xFFFBF3E2)
    val wood = Color(0xFF8C5A36)
    val white = Color(0xFFFFFFFF)
    val terracotta = Color(0xFFC9713D)
    val purple = Color(0xFF7E61B8)
    val purpleDark = Color(0xFF6B4FA8)
    val coral = Color(0xFFC95E58)
    val coralDark = Color(0xFFB8453F)
    val ink = Color(0xFF12312B)
    val crack = Color(0xFFD9431E)
    val scratch = Color(0xFF5B3414)
}

object KiraKanitSpacing {
    val xxs = 4.dp
    val xs = 8.dp
    val sm = 12.dp
    val md = 16.dp
    val lg = 20.dp
    val xl = 24.dp
    val xxl = 32.dp
}

object KiraKanitRadius {
    val chip = 12.dp
    val control = 17.dp
    val bar = 22.dp
    val card = 26.dp
    val full = 999.dp
}

object KiraKanitTypeSizes {
    val display = 32.sp
    val title = 24.sp
    val section = 20.sp
    val headline = 17.sp
    val body = 16.sp
    val callout = 15.sp
    val caption = 14.sp
    val micro = 12.5.sp
}

object KiraKanitMotion {
    const val LIST_STAGGER_MS = 30
    const val REDUCED_MOTION_FADE_MS = 150
    const val MAX_TRANSITION_MS = 450
    const val MODEL_RISE_MS = 850
    const val MODEL_STAGGER_MS = 90
    const val MODEL_LIFT_MS = 450
    const val ROOF_MS = 1100
    const val PRESS_SCALE = 0.97f
}
