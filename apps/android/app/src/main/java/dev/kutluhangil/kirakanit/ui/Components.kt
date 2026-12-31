package dev.kutluhangil.kirakanit.ui

import androidx.annotation.StringRes
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Add
import androidx.compose.material.icons.rounded.Close
import androidx.compose.material.icons.rounded.KeyboardArrowDown
import androidx.compose.material.icons.rounded.Remove
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.Icon
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TextField
import androidx.compose.material3.TextFieldDefaults
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.Density
import androidx.compose.runtime.compositionLocalOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.composed
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.layout.onPlaced
import androidx.compose.ui.layout.positionInParent
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.toggleableState
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import dev.kutluhangil.kirakanit.R
import dev.kutluhangil.kirakanit.core.designsystem.DEFAULT_MODEL_TURN
import dev.kutluhangil.kirakanit.core.designsystem.HomeModel
import dev.kutluhangil.kirakanit.core.designsystem.KK
import dev.kutluhangil.kirakanit.core.designsystem.KiraKanitMotion
import dev.kutluhangil.kirakanit.core.designsystem.KiraKanitRadius
import dev.kutluhangil.kirakanit.core.designsystem.KiraKanitSpacing
import dev.kutluhangil.kirakanit.data.InspectionReport

val CardShape = RoundedCornerShape(KiraKanitRadius.card)
val ControlShape = RoundedCornerShape(KiraKanitRadius.control)
val ChipShape = RoundedCornerShape(KiraKanitRadius.chip)

// Touch

/** Presses in like a loose model part. */
fun Modifier.pressable(
    shape: Shape,
    enabled: Boolean = true,
    role: Role = Role.Button,
    label: String? = null,
    onClick: () -> Unit
): Modifier = composed {
    val interaction = remember { MutableInteractionSource() }
    val isPressed by interaction.collectIsPressedAsState()
    val scale by animateFloatAsState(
        if (isPressed && !KK.reducedMotion) KiraKanitMotion.PRESS_SCALE else 1f,
        KK.spring(),
        label = "press"
    )
    graphicsLayer {
        scaleX = scale
        scaleY = scale
    }
        .clip(shape)
        .clickable(interaction, androidx.compose.foundation.LocalIndication.current, enabled, label, role, onClick)
}

enum class ButtonTone { ACTION, INK, QUIET, DANGER }

@Composable
fun MaketButton(
    text: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    tone: ButtonTone = ButtonTone.ACTION,
    icon: ImageVector? = null,
    enabled: Boolean = true,
    isWorking: Boolean = false
) {
    val c = KK.colors
    val (background, content) = when (tone) {
        ButtonTone.ACTION -> c.action to c.onAction
        ButtonTone.INK -> c.primary to c.onPrimary
        ButtonTone.QUIET -> c.surfaceSubtle to c.ink
        ButtonTone.DANGER -> c.pendingContainer to c.pendingText
    }
    Row(
        modifier
            .fillMaxWidth()
            .alpha(if (enabled) 1f else 0.45f)
            .pressable(ControlShape, enabled, onClick = onClick)
            .background(background)
            .heightIn(min = 54.dp)
            .padding(horizontal = KiraKanitSpacing.md, vertical = KiraKanitSpacing.sm),
        horizontalArrangement = Arrangement.spacedBy(10.dp, Alignment.CenterHorizontally),
        verticalAlignment = Alignment.CenterVertically
    ) {
        if (isWorking) {
            CircularProgressIndicator(Modifier.size(20.dp), color = content, strokeWidth = 2.5.dp)
        } else if (icon != null) {
            Icon(icon, null, Modifier.size(22.dp), tint = content)
        }
        Text(text, Modifier.weight(1f, fill = false), color = content, style = KK.type.headline, textAlign = TextAlign.Center)
    }
}

@Composable
fun RoundIconButton(icon: ImageVector, label: String, onClick: () -> Unit, modifier: Modifier = Modifier) {
    Box(
        modifier
            .size(48.dp)
            .pressable(CircleShape, onClick = onClick)
            .background(KK.colors.surface),
        contentAlignment = Alignment.Center
    ) { Icon(icon, label, Modifier.size(23.dp), tint = KK.colors.ink) }
}

// Surfaces

@Composable
fun MaketCard(modifier: Modifier = Modifier, padding: Dp = 20.dp, spacing: Dp = KiraKanitSpacing.sm, content: @Composable ColumnScope.() -> Unit) {
    Column(
        modifier.fillMaxWidth().clip(CardShape).background(KK.colors.surface).padding(padding),
        verticalArrangement = Arrangement.spacedBy(spacing),
        content = content
    )
}

@Composable
fun Badge(text: String, isDone: Boolean, modifier: Modifier = Modifier) {
    Text(
        text,
        modifier
            .clip(ChipShape)
            .background(if (isDone) KK.colors.primaryContainer else KK.colors.pendingContainer)
            .padding(horizontal = 13.dp, vertical = 7.dp),
        color = if (isDone) KK.colors.onPrimaryContainer else KK.colors.pendingText,
        style = KK.type.caption,
        maxLines = 1
    )
}

@Composable
fun ChoiceChip(title: String, isSelected: Boolean, onClick: () -> Unit) {
    Box(
        Modifier
            .pressable(ChipShape, role = Role.RadioButton, onClick = onClick)
            .semantics { selected = isSelected }
            .background(if (isSelected) KK.colors.primary else KK.colors.surface)
            .heightIn(min = 48.dp)
            .padding(horizontal = 14.dp),
        contentAlignment = Alignment.Center
    ) { Text(title, color = if (isSelected) KK.colors.onPrimary else KK.colors.ink, style = KK.type.caption) }
}

@Composable
fun ScreenHeading(title: String, modifier: Modifier = Modifier, subtitle: String? = null) {
    Column(modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(4.dp)) {
        Text(title, Modifier.semantics { heading() }, style = KK.type.display)
        if (subtitle != null) Text(subtitle, color = KK.colors.onBgMuted, style = KK.type.body)
    }
}

@Composable
fun Muted(text: String, modifier: Modifier = Modifier, style: TextStyle = KK.type.caption, onGround: Boolean = false) {
    Text(text, modifier, color = if (onGround) KK.colors.onBgMuted else KK.colors.muted, style = style)
}

@Composable
fun EmptyHome(@StringRes title: Int, @StringRes message: Int, onNewReport: () -> Unit) {
    var turn by remember { mutableFloatStateOf(DEFAULT_MODEL_TURN) }
    val rooms = modelRooms(remember { InspectionReport.demoReport().rooms.map { it.copy(media = emptyList()) } })
    Box(Modifier.fillMaxWidth(), contentAlignment = Alignment.TopCenter) {
        Column(
            Modifier.widthIn(max = 520.dp).padding(KiraKanitSpacing.lg),
            verticalArrangement = Arrangement.spacedBy(KiraKanitSpacing.md),
            horizontalAlignment = Alignment.CenterHorizontally
        ) {
            HomeModel(rooms, turn, { turn = it }, stringResource(R.string.model_label), Modifier.fillMaxWidth().height(280.dp))
            Text(stringResource(title), style = KK.type.title)
            Text(stringResource(message), color = KK.colors.onBgMuted, style = KK.type.body, textAlign = TextAlign.Center)
            MaketButton(stringResource(R.string.action_new_report), onNewReport)
        }
    }
}

// Pages

/** A full page above the tabs: title, close button, one optional action, scrolling content. */
@Composable
fun Page(
    title: String,
    onClose: () -> Unit,
    @StringRes closeLabel: Int = R.string.action_close,
    actionLabel: String? = null,
    actionEnabled: Boolean = true,
    onAction: () -> Unit = {},
    maxWidth: Dp = 640.dp,
    content: @Composable ColumnScope.() -> Unit
) {
    PageFrame(title, onClose, closeLabel, actionLabel, actionEnabled, onAction) {
        Box(Modifier.fillMaxSize().imePadding().verticalScroll(rememberScrollState()), contentAlignment = Alignment.TopCenter) {
            Column(
                Modifier
                    .widthIn(max = maxWidth)
                    .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Bottom + WindowInsetsSides.Horizontal))
                    .padding(horizontal = KiraKanitSpacing.md)
                    .padding(top = KiraKanitSpacing.xs, bottom = KiraKanitSpacing.xl),
                verticalArrangement = Arrangement.spacedBy(KiraKanitSpacing.lg),
                content = content
            )
        }
    }
}

@Composable
fun PageFrame(
    title: String,
    onClose: () -> Unit,
    @StringRes closeLabel: Int = R.string.action_close,
    actionLabel: String? = null,
    actionEnabled: Boolean = true,
    onAction: () -> Unit = {},
    content: @Composable () -> Unit
) {
    Column(Modifier.fillMaxSize().background(KK.colors.bg)) {
        Row(
            Modifier
                .fillMaxWidth()
                .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Top + WindowInsetsSides.Horizontal))
                .padding(horizontal = KiraKanitSpacing.sm, vertical = KiraKanitSpacing.xs),
            horizontalArrangement = Arrangement.spacedBy(KiraKanitSpacing.sm),
            verticalAlignment = Alignment.CenterVertically
        ) {
            RoundIconButton(Icons.Rounded.Close, stringResource(closeLabel), onClose)
            Text(
                title,
                Modifier.weight(1f).semantics { heading() },
                style = KK.type.section,
                maxLines = 2,
                overflow = TextOverflow.Ellipsis
            )
            if (actionLabel != null) {
                Box(
                    Modifier
                        .alpha(if (actionEnabled) 1f else 0.45f)
                        .pressable(ControlShape, actionEnabled, onClick = onAction)
                        .background(KK.colors.action)
                        .heightIn(min = 48.dp)
                        .padding(horizontal = 18.dp),
                    contentAlignment = Alignment.Center
                ) { Text(actionLabel, color = KK.colors.onAction, style = KK.type.headline) }
            }
        }
        content()
    }
}

// Forms

@Composable
fun FormSection(title: String, footer: String? = null, content: @Composable ColumnScope.() -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(KiraKanitSpacing.xs)) {
        Text(title, Modifier.padding(horizontal = 4.dp).semantics { heading() }, style = KK.type.headline)
        Column(Modifier.fillMaxWidth().clip(CardShape).background(KK.colors.surface), content = content)
        if (footer != null) Muted(footer, Modifier.padding(horizontal = 4.dp), onGround = true)
    }
}

/** A hairline above every row but the first one of its section. */
private fun Modifier.formRow(): Modifier = composed {
    var isFirst by remember { mutableStateOf(true) }
    val line = KK.colors.divider
    onPlaced { isFirst = it.positionInParent().y < 1f }
        .drawBehind {
            if (!isFirst) drawLine(line, Offset(16.dp.toPx(), 0f), Offset(size.width - 16.dp.toPx(), 0f), 1.dp.toPx())
        }
        .fillMaxWidth()
}

@Composable
fun FormRow(onClick: (() -> Unit)? = null, enabled: Boolean = true, content: @Composable RowScope.() -> Unit) {
    Row(
        Modifier
            .formRow()
            .then(if (onClick != null) Modifier.clickable(enabled = enabled, role = Role.Button, onClick = onClick) else Modifier)
            .alpha(if (enabled) 1f else 0.5f)
            .heightIn(min = 56.dp)
            .padding(horizontal = 16.dp, vertical = KiraKanitSpacing.xs),
        horizontalArrangement = Arrangement.spacedBy(KiraKanitSpacing.sm),
        verticalAlignment = Alignment.CenterVertically,
        content = content
    )
}

/** A section that holds buttons or notes instead of rows. */
@Composable
fun FormBlock(content: @Composable ColumnScope.() -> Unit) {
    Column(Modifier.formRow().padding(16.dp), verticalArrangement = Arrangement.spacedBy(KiraKanitSpacing.sm), content = content)
}

@Composable
fun FormLink(text: String, icon: ImageVector? = null, isDanger: Boolean = false, enabled: Boolean = true, onClick: () -> Unit) {
    val color = if (isDanger) KK.colors.pendingText else KK.colors.ink
    FormRow(onClick, enabled) {
        if (icon != null) Icon(icon, null, Modifier.size(22.dp), tint = if (isDanger) color else KK.colors.action)
        Text(text, Modifier.weight(1f), color = color, style = KK.type.body)
    }
}

@Composable
fun FormValue(title: String, value: String) = FormRow {
    Text(title, Modifier.weight(1f), style = KK.type.body)
    Text(value, Modifier.widthIn(max = 200.dp), color = KK.colors.muted, style = KK.type.body, textAlign = TextAlign.End)
}

@Composable
fun FormField(
    label: String,
    value: String,
    onValue: (String) -> Unit,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    minLines: Int = 1,
    keyboard: KeyboardOptions = KeyboardOptions.Default,
    onDone: (() -> Unit)? = null
) {
    TextField(
        value = value,
        onValueChange = onValue,
        modifier = modifier.formRow(),
        enabled = enabled,
        label = { Text(label) },
        textStyle = KK.type.body,
        singleLine = minLines == 1,
        minLines = minLines,
        maxLines = if (minLines == 1) 1 else 8,
        keyboardOptions = keyboard,
        keyboardActions = if (onDone != null) KeyboardActions(onAny = { onDone() }) else KeyboardActions.Default,
        colors = TextFieldDefaults.colors(
            focusedContainerColor = Color.Transparent,
            unfocusedContainerColor = Color.Transparent,
            disabledContainerColor = Color.Transparent,
            focusedIndicatorColor = KK.colors.action,
            unfocusedIndicatorColor = Color.Transparent,
            disabledIndicatorColor = Color.Transparent,
            cursorColor = KK.colors.action,
            focusedLabelColor = KK.colors.muted,
            unfocusedLabelColor = KK.colors.muted,
            disabledTextColor = KK.colors.muted
        )
    )
}

@Composable
fun FormToggle(title: String, checked: Boolean, enabled: Boolean = true, onChange: (Boolean) -> Unit) {
    Row(
        Modifier
            .formRow()
            .clickable(enabled = enabled, role = Role.Switch) { onChange(!checked) }
            .semantics(mergeDescendants = true) {
                toggleableState = if (checked) androidx.compose.ui.state.ToggleableState.On else androidx.compose.ui.state.ToggleableState.Off
            }
            .alpha(if (enabled) 1f else 0.5f)
            .heightIn(min = 56.dp)
            .padding(horizontal = 16.dp, vertical = 4.dp),
        horizontalArrangement = Arrangement.spacedBy(KiraKanitSpacing.sm),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Text(title, Modifier.weight(1f), style = KK.type.body)
        MaketSwitch(checked, enabled)
    }
}

@Composable
private fun MaketSwitch(checked: Boolean, enabled: Boolean) = Switch(
    checked,
    onCheckedChange = null,
    enabled = enabled,
    colors = SwitchDefaults.colors(
        checkedTrackColor = KK.colors.action,
        checkedThumbColor = KK.colors.onAction,
        uncheckedTrackColor = KK.colors.surfaceSubtle,
        uncheckedThumbColor = KK.colors.outline,
        uncheckedBorderColor = KK.colors.outline
    )
)

@Composable
fun <T> FormPicker(title: String, selected: T, options: List<T>, label: @Composable (T) -> String, enabled: Boolean = true, onSelect: (T) -> Unit) {
    var isOpen by remember { mutableStateOf(false) }
    Box(Modifier.formRow()) {
        Row(
            Modifier
                .fillMaxWidth()
                .clickable(enabled = enabled, role = Role.DropdownList) { isOpen = true }
                .alpha(if (enabled) 1f else 0.5f)
                .heightIn(min = 56.dp)
                .padding(horizontal = 16.dp, vertical = KiraKanitSpacing.xs),
            horizontalArrangement = Arrangement.spacedBy(KiraKanitSpacing.xs),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Text(title, Modifier.weight(1f), style = KK.type.body)
            Text(label(selected), Modifier.widthIn(max = 200.dp), color = KK.colors.muted, style = KK.type.body, textAlign = TextAlign.End)
            Icon(Icons.Rounded.KeyboardArrowDown, null, tint = KK.colors.muted)
        }
        Box(Modifier.align(Alignment.BottomEnd)) {
            DropdownMenu(isOpen, { isOpen = false }, shape = ControlShape, containerColor = KK.colors.surface) {
                options.forEach { option ->
                    DropdownMenuItem(
                        text = { Text(label(option), color = if (option == selected) KK.colors.action else KK.colors.ink, style = KK.type.body) },
                        onClick = {
                            isOpen = false
                            onSelect(option)
                        }
                    )
                }
            }
        }
    }
}

@Composable
fun FormStepper(@StringRes title: Int, value: Int, max: Int, enabled: Boolean = true, onChange: (Int) -> Unit) = FormRow(enabled = enabled) {
    val text = stringResource(title, value)
    Text(text, Modifier.weight(1f), style = KK.type.body)
    StepButton(Icons.Rounded.Remove, "$text −1", enabled && value > 0) { onChange(value - 1) }
    StepButton(Icons.Rounded.Add, "$text +1", enabled && value < max) { onChange(value + 1) }
}

@Composable
private fun StepButton(icon: ImageVector, label: String, enabled: Boolean, onClick: () -> Unit) = Box(
    Modifier
        .size(48.dp)
        .alpha(if (enabled) 1f else 0.4f)
        .pressable(ControlShape, enabled, onClick = onClick)
        .background(KK.colors.surfaceSubtle),
    contentAlignment = Alignment.Center
) { Icon(icon, label, tint = KK.colors.ink) }

// Dialogs

@Composable
fun MaketDialog(
    title: String,
    message: String?,
    confirmLabel: String,
    onConfirm: () -> Unit,
    onDismiss: () -> Unit,
    dismissLabel: String? = null,
    isDanger: Boolean = false,
    content: (@Composable () -> Unit)? = null
) = AlertDialog(
    onDismissRequest = onDismiss,
    shape = CardShape,
    containerColor = KK.colors.surface,
    title = { Text(title, style = KK.type.section) },
    text = {
        Column(verticalArrangement = Arrangement.spacedBy(KiraKanitSpacing.sm)) {
            if (message != null) Text(message, color = KK.colors.ink, style = KK.type.callout)
            content?.invoke()
        }
    },
    confirmButton = {
        TextButton(onConfirm) { Text(confirmLabel, color = if (isDanger) KK.colors.pendingText else KK.colors.action, style = KK.type.headline) }
    },
    dismissButton = dismissLabel?.let { label ->
        { TextButton(onDismiss) { Text(label, color = KK.colors.ink, style = KK.type.headline) } }
    }
)

@Composable
fun DeleteDialog(@StringRes title: Int, @StringRes message: Int, @StringRes confirm: Int = R.string.action_delete, onDismiss: () -> Unit, onConfirm: () -> Unit) =
    MaketDialog(
        stringResource(title), stringResource(message), stringResource(confirm),
        onConfirm = {
            onDismiss()
            onConfirm()
        },
        onDismiss = onDismiss, dismissLabel = stringResource(R.string.action_cancel), isDanger = true
    )

/** Tab names and labels on the model have a fixed place, so their text grows only up to a quarter. */
@Composable
fun LimitedFontScale(content: @Composable () -> Unit) {
    val density = LocalDensity.current
    CompositionLocalProvider(LocalDensity provides Density(density.density, density.fontScale.coerceAtMost(1.25f)), content)
}

/** Height of the floating tab bar, so screens can scroll under it and still show their last line. */
val LocalBarHeight = compositionLocalOf { 0.dp }

val ScreenPadding: PaddingValues
    @Composable get() = PaddingValues(
        KiraKanitSpacing.lg, KiraKanitSpacing.lg, KiraKanitSpacing.lg, KiraKanitSpacing.lg + LocalBarHeight.current
    )

@Composable
fun RowScope.Fill() = Spacer(Modifier.weight(1f))
