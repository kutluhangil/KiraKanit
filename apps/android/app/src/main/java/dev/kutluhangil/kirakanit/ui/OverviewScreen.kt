package dev.kutluhangil.kirakanit.ui

import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.core.snap
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Add
import androidx.compose.material.icons.rounded.Check
import androidx.compose.material.icons.rounded.Delete
import androidx.compose.material.icons.rounded.Description
import androidx.compose.material.icons.rounded.KeyboardArrowDown
import androidx.compose.material.icons.rounded.PhotoCamera
import androidx.compose.material.icons.rounded.Settings
import androidx.compose.material.icons.rounded.Speed
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.Slider
import androidx.compose.material3.SliderDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import dev.kutluhangil.kirakanit.R
import dev.kutluhangil.kirakanit.core.designsystem.DEFAULT_MODEL_TURN
import dev.kutluhangil.kirakanit.core.designsystem.HomeModel
import dev.kutluhangil.kirakanit.core.designsystem.KK
import dev.kutluhangil.kirakanit.core.designsystem.KiraKanitSpacing
import dev.kutluhangil.kirakanit.core.designsystem.ModelTurnRange
import dev.kutluhangil.kirakanit.data.InspectionReport
import dev.kutluhangil.kirakanit.data.RoomRecord

@Composable
fun maketSliderColors() = SliderDefaults.colors(
    thumbColor = KK.colors.action,
    activeTrackColor = KK.colors.action,
    inactiveTrackColor = KK.colors.surface
)

@Composable
fun OverviewScreen(state: AppState, isWide: Boolean) {
    var turn by rememberSaveable { mutableFloatStateOf(DEFAULT_MODEL_TURN) }
    var shown by remember { mutableStateOf(state.report) }
    // While a page covers this screen the model waits, so a new room rises in front of the person.
    if (state.stack.isEmpty()) shown = state.report
    val report = shown
    Box(Modifier.fillMaxSize().verticalScroll(rememberScrollState())) {
        if (report == null) {
            EmptyHome(R.string.empty_report_title, R.string.empty_report_message) { state.open(Screen.NewReport) }
            return@Box
        }
        val selected = report.rooms.firstOrNull { it.id == state.roomId }
            ?: report.rooms.firstOrNull { !it.isCompleted }
            ?: report.rooms.firstOrNull()
        Column(Modifier.padding(ScreenPadding), verticalArrangement = Arrangement.spacedBy(KiraKanitSpacing.md)) {
            Header(state, report, showsSettings = !isWide)
            if (isWide) {
                Row(horizontalArrangement = Arrangement.spacedBy(KiraKanitSpacing.xl), verticalAlignment = Alignment.CenterVertically) {
                    Model(state, report, selected?.id, turn, { turn = it }, 480.dp, Modifier.weight(1f))
                    Box(Modifier.widthIn(max = 360.dp)) { RoomCard(state, report, selected) }
                }
            } else {
                Model(state, report, selected?.id, turn, { turn = it }, 296.dp)
                RoomCard(state, report, selected)
            }
        }
    }
}

@Composable
private fun Header(state: AppState, report: InspectionReport, showsSettings: Boolean) {
    var isOpen by remember { mutableStateOf(false) }
    var asksDelete by remember { mutableStateOf(false) }
    val menuLabel = stringResource(R.string.report_menu_label, report.propertyLabel)
    Row(horizontalArrangement = Arrangement.spacedBy(KiraKanitSpacing.xs), verticalAlignment = Alignment.Top) {
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(4.dp)) {
            Box {
                Row(
                    Modifier
                        .pressable(ControlShape) { isOpen = true }
                        .heightIn(min = 48.dp)
                        .semantics(mergeDescendants = true) { contentDescription = menuLabel },
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        report.propertyLabel,
                        Modifier.weight(1f, fill = false),
                        style = KK.type.display,
                        maxLines = 2,
                        overflow = TextOverflow.Ellipsis
                    )
                    Icon(Icons.Rounded.KeyboardArrowDown, null, Modifier.size(28.dp))
                }
                DropdownMenu(isOpen, { isOpen = false }, shape = ControlShape, containerColor = KK.colors.surface) {
                    state.reports.forEach { item ->
                        DropdownMenuItem(
                            text = {
                                Text(
                                    stringResource(R.string.report_menu_item, item.propertyLabel, stringResource(item.kind.label), item.version),
                                    style = KK.type.callout
                                )
                            },
                            leadingIcon = { Icon(if (item.id == report.id) Icons.Rounded.Check else Icons.Rounded.Description, null) },
                            onClick = {
                                isOpen = false
                                state.select(item)
                            }
                        )
                    }
                    HorizontalDivider(color = KK.colors.divider)
                    DropdownMenuItem(
                        text = { Text(stringResource(R.string.action_delete_report), color = KK.colors.pendingText, style = KK.type.callout) },
                        leadingIcon = { Icon(Icons.Rounded.Delete, null, tint = KK.colors.pendingText) },
                        onClick = {
                            isOpen = false
                            asksDelete = true
                        }
                    )
                }
            }
            Muted(
                stringResource(R.string.report_progress, stringResource(report.kind.label), report.completedRoomCount, report.totalRoomCount),
                style = KK.type.body, onGround = true
            )
        }
        RoundIconButton(Icons.Rounded.Add, stringResource(R.string.action_new_report), { state.open(Screen.NewReport) })
        if (showsSettings) RoundIconButton(Icons.Rounded.Settings, stringResource(R.string.tab_settings), { state.open(Screen.Settings) })
    }
    if (asksDelete) {
        DeleteDialog(R.string.delete_report_title, R.string.delete_report_message, onDismiss = { asksDelete = false }) {
            state.container.uploads.removeJobsForReport(report.id)
            state.container.repository.deleteReport(report.id)
        }
    }
}

@Composable
private fun Model(
    state: AppState,
    report: InspectionReport,
    selectedId: String?,
    turn: Float,
    onTurn: (Float) -> Unit,
    height: Dp,
    modifier: Modifier = Modifier
) {
    val haptics = LocalHapticFeedback.current
    val turnLabel = stringResource(R.string.model_turn)
    Column(modifier) {
        key(report.id) {
            LimitedFontScale {
                HomeModel(
                    modelRooms(report.rooms), turn, onTurn, stringResource(R.string.model_label),
                    Modifier.fillMaxWidth().height(height),
                    selectedId = selectedId,
                    onSelect = {
                        haptics.performHapticFeedback(HapticFeedbackType.ContextClick)
                        state.roomId = it
                    }
                )
            }
        }
        Row(horizontalArrangement = Arrangement.spacedBy(14.dp), verticalAlignment = Alignment.CenterVertically) {
            Muted(turnLabel, onGround = true)
            Slider(
                turn, onTurn,
                Modifier.weight(1f).semantics { contentDescription = turnLabel },
                valueRange = ModelTurnRange,
                colors = SliderDefaults.colors(
                    thumbColor = KK.colors.primary,
                    activeTrackColor = KK.colors.primary,
                    inactiveTrackColor = KK.colors.surface
                )
            )
        }
    }
}

@Composable
private fun RoomCard(state: AppState, report: InspectionReport, selected: RoomRecord?) {
    val isStill = KK.reducedMotion
    if (selected == null) return
    AnimatedContent(
        selected,
        transitionSpec = {
            if (isStill) fadeIn(snap()) togetherWith fadeOut(snap())
            else (fadeIn() + slideInVertically { it / 4 }) togetherWith fadeOut()
        },
        contentKey = { it.id },
        label = "room"
    ) { room ->
        MaketCard(spacing = KiraKanitSpacing.md) {
            Row(horizontalArrangement = Arrangement.spacedBy(KiraKanitSpacing.sm), verticalAlignment = Alignment.CenterVertically) {
                Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                    Text(roomLabel(room.name), style = KK.type.title)
                    Muted(roomSummary(room), style = KK.type.callout)
                }
                StatusBadge(room)
            }
            when {
                report.isLocked -> MaketButton(stringResource(R.string.action_open_room), { state.openRoom(room) }, tone = ButtonTone.INK)
                room.isCompleted -> {
                    MaketButton(stringResource(R.string.action_add_photo), { state.capture(room) }, icon = Icons.Rounded.PhotoCamera)
                    MaketButton(stringResource(R.string.action_open_room), { state.openRoom(room) }, tone = ButtonTone.QUIET)
                }
                room.isMetersArea ->
                    MaketButton(stringResource(R.string.action_enter_meters), { state.openRoom(room) }, icon = Icons.Rounded.Speed)
                else ->
                    MaketButton(stringResource(R.string.action_capture_room), { state.openRoom(room) }, icon = Icons.Rounded.PhotoCamera)
            }
        }
    }
}

@Composable
fun StatusBadge(room: RoomRecord) =
    Badge(stringResource(if (room.isCompleted) R.string.badge_done else R.string.badge_missing), room.isCompleted)
