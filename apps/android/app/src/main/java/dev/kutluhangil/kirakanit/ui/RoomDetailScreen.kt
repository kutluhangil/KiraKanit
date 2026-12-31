package dev.kutluhangil.kirakanit.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.gestures.drag
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Delete
import androidx.compose.material.icons.rounded.PhotoCamera
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.Slider
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.CustomAccessibilityAction
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.customActions
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.unit.dp
import dev.kutluhangil.kirakanit.R
import dev.kutluhangil.kirakanit.core.designsystem.KK
import dev.kutluhangil.kirakanit.core.designsystem.KiraKanitRadius
import dev.kutluhangil.kirakanit.core.designsystem.KiraKanitSpacing
import dev.kutluhangil.kirakanit.core.designsystem.RoomModel
import dev.kutluhangil.kirakanit.core.integrity.DamageSeverity
import dev.kutluhangil.kirakanit.core.integrity.NormalizedCircle
import dev.kutluhangil.kirakanit.data.DamageRecord
import dev.kutluhangil.kirakanit.data.InspectionReport
import dev.kutluhangil.kirakanit.data.MediaRecord
import dev.kutluhangil.kirakanit.data.RoomRecord

@Composable
fun RoomDetailScreen(state: AppState, report: InspectionReport, room: RoomRecord) {
    var edited by rememberSaved(kotlinx.serialization.serializer<DamageRecord?>()) { null }
    var toDelete by remember { mutableStateOf<MediaRecord?>(null) }
    val repository = state.container.repository

    Page(roomLabel(room.name), state::back, maxWidth = 960.dp) {
        MaketCard(padding = 16.dp) {
            Row(horizontalArrangement = Arrangement.spacedBy(KiraKanitSpacing.md), verticalAlignment = Alignment.CenterVertically) {
                RoomModel(room.name, room.isCompleted, Modifier.size(128.dp, 100.dp))
                Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
                    Text(roomSummary(room), style = KK.type.headline)
                    Muted(if (report.isLocked) stringResource(R.string.locked_notice, report.version + 1) else stringResource(R.string.room_detail_hint))
                }
            }
        }
        if (!report.isLocked) {
            MaketButton(
                stringResource(if (room.isCompleted) R.string.action_add_photo else R.string.action_capture_room),
                { state.capture(room) }, icon = Icons.Rounded.PhotoCamera
            )
        }
        PhotoGrid(state, report, room) { toDelete = it }
        Column(verticalArrangement = Arrangement.spacedBy(KiraKanitSpacing.sm)) {
            Text(stringResource(R.string.damages_title), style = KK.type.section)
            if (room.damages.isEmpty()) Muted(stringResource(R.string.damages_empty), style = KK.type.callout, onGround = true)
            room.damages.forEach { damage ->
                MaketCard(Modifier.pressable(CardShape, !report.isLocked) { edited = damage }, padding = 16.dp) {
                    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(KiraKanitSpacing.sm)) {
                        Column(Modifier.weight(1f)) {
                            Text(damage.note, style = KK.type.headline)
                            Muted(stringResource(damage.severity.label))
                        }
                        if (damage.existedAtMoveIn) Badge(stringResource(R.string.compare_known), true)
                    }
                }
            }
        }
    }

    edited?.let { damage -> DamageEditor(state, report.id, room.id, damage) { edited = null } }
    toDelete?.let { media ->
        DeleteDialog(R.string.delete_photo_title, R.string.delete_photo_message, onDismiss = { toDelete = null }) {
            state.container.uploads.removeJobForMedia(media.id)
            repository.deleteMedia(report.id, room.id, media.id)
        }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun PhotoGrid(state: AppState, report: InspectionReport, room: RoomRecord, onDelete: (MediaRecord) -> Unit) {
    androidx.compose.foundation.layout.BoxWithConstraints(Modifier.fillMaxWidth()) {
        val columns = (maxWidth / 172.dp).toInt().coerceIn(1, 5)
        Column(verticalArrangement = Arrangement.spacedBy(14.dp)) {
            room.media.chunked(columns).forEach { line ->
                Row(horizontalArrangement = Arrangement.spacedBy(14.dp)) {
                    line.forEach { media -> Box(Modifier.weight(1f)) { PhotoTile(state, report, room, media, onDelete) } }
                    repeat(columns - line.size) { Box(Modifier.weight(1f)) }
                }
            }
        }
    }
}

@Composable
private fun PhotoTile(state: AppState, report: InspectionReport, room: RoomRecord, media: MediaRecord, onDelete: (MediaRecord) -> Unit) {
    val title = stringResource(stepText(media.stepKey).title)
    val label = stringResource(R.string.photo_of, title)
    val canMark = !report.isLocked && media.kind != "video"
    Column(
        Modifier.clip(RoundedCornerShape(KiraKanitRadius.bar)).background(KK.colors.surface).padding(8.dp),
        verticalArrangement = Arrangement.spacedBy(4.dp)
    ) {
        MediaPicture(
            state.container.repository, media, room,
            Modifier
                .fillMaxWidth()
                .aspectRatio(4f / 3f)
                .pressable(ControlShape, canMark, label = stringResource(R.string.photo_mark_hint)) {
                    state.open(Screen.Annotate(room.id, media.id))
                }
                .semantics { contentDescription = label }
        )
        Row(verticalAlignment = Alignment.CenterVertically) {
            Column(Modifier.weight(1f).padding(start = 4.dp)) {
                Text(title, style = KK.type.caption)
                Text(media.sha256.take(10), color = KK.colors.muted, style = KK.type.hash)
            }
            if (!report.isLocked) {
                IconButton({ onDelete(media) }) {
                    Icon(Icons.Rounded.Delete, stringResource(R.string.photo_delete, title), tint = KK.colors.pendingText)
                }
            }
        }
    }
}

@Composable
private fun DamageEditor(state: AppState, reportId: String, roomId: String, damage: DamageRecord, onClose: () -> Unit) {
    var note by rememberSaveable { mutableStateOf(damage.note) }
    var severity by rememberSaveable { mutableStateOf(damage.severity) }
    var isKnown by rememberSaveable { mutableStateOf(damage.existedAtMoveIn) }
    val repository = state.container.repository
    androidx.compose.ui.window.Dialog(onClose, androidx.compose.ui.window.DialogProperties(usePlatformDefaultWidth = false, decorFitsSystemWindows = false)) {
        Page(
            stringResource(R.string.damage_edit_title), onClose, R.string.action_cancel,
            actionLabel = stringResource(R.string.action_save), actionEnabled = note.isNotBlank(),
            onAction = {
                repository.updateDamage(reportId, roomId, damage.id, note, severity, isKnown)
                onClose()
            }
        ) {
            FormSection(stringResource(R.string.damage_note_title)) {
                FormField(stringResource(R.string.damage_note_placeholder), note, { note = it }, minLines = 2)
                FormPicker(stringResource(R.string.damage_kind), severity, DamageSeverity.entries, { stringResource(it.label) }) { severity = it }
                FormToggle(stringResource(R.string.damage_known), isKnown) { isKnown = it }
            }
            MaketButton(stringResource(R.string.action_delete_damage), {
                repository.deleteDamage(reportId, roomId, damage.id)
                onClose()
            }, tone = ButtonTone.DANGER)
        }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun DamageAnnotationScreen(state: AppState, report: InspectionReport, room: RoomRecord, media: MediaRecord) {
    var circle by rememberSaved(NormalizedCircle.serializer()) { NormalizedCircle(0.5, 0.5, 0.14) }
    var severity by rememberSaveable { mutableStateOf(DamageSeverity.SCRATCH) }
    var note by rememberSaveable { mutableStateOf("") }
    var isKnown by rememberSaveable { mutableStateOf(false) }
    val haptics = LocalHapticFeedback.current

    fun move(x: Double = circle.centerX, y: Double = circle.centerY, radius: Double = circle.radius) {
        circle = NormalizedCircle(x.coerceIn(0.0, 1.0), y.coerceIn(0.0, 1.0), radius)
    }

    val area = stringResource(R.string.damage_area)
    val position = stringResource(R.string.damage_position, (circle.centerX * 100).toInt(), (circle.centerY * 100).toInt())
    val moves = listOf(
        stringResource(R.string.damage_move_left) to { move(x = circle.centerX - 0.08) },
        stringResource(R.string.damage_move_right) to { move(x = circle.centerX + 0.08) },
        stringResource(R.string.damage_move_up) to { move(y = circle.centerY - 0.08) },
        stringResource(R.string.damage_move_down) to { move(y = circle.centerY + 0.08) }
    )

    Page(stringResource(R.string.damage_title), state::back, R.string.action_cancel) {
        Text(stringResource(R.string.damage_hint), style = KK.type.body)
        MediaPicture(
            state.container.repository, media, room,
            Modifier
                .fillMaxWidth()
                .aspectRatio(4f / 3f)
                .clip(CardShape)
                .semantics {
                    contentDescription = area
                    stateDescription = position
                    customActions = moves.map { (name, action) -> CustomAccessibilityAction(name) { action(); true } }
                }
                .pointerInput(Unit) {
                    awaitEachGesture {
                        val down = awaitFirstDown()
                        down.consume()
                        move(x = (down.position.x / size.width).toDouble(), y = (down.position.y / size.height).toDouble())
                        drag(down.id) {
                            it.consume()
                            move(x = (it.position.x / size.width).toDouble(), y = (it.position.y / size.height).toDouble())
                        }
                    }
                },
            maxPixels = 1200,
            extraCircle = circle
        )
        Column {
            val sizeLabel = stringResource(R.string.damage_size)
            Text(sizeLabel, style = KK.type.headline)
            Slider(
                circle.radius.toFloat(), { move(radius = it.toDouble()) },
                Modifier.semantics { contentDescription = sizeLabel }, valueRange = 0.05f..0.35f, colors = maketSliderColors()
            )
        }
        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            DamageSeverity.entries.forEach { level -> ChoiceChip(stringResource(level.label), level == severity) { severity = level } }
        }
        FormSection(stringResource(R.string.damage_note_title)) {
            FormField(stringResource(R.string.damage_note_placeholder), note, { note = it }, minLines = 2)
            FormToggle(stringResource(R.string.damage_known), isKnown) { isKnown = it }
        }
        MaketButton(stringResource(R.string.action_save_damage), {
            state.container.repository.addDamage(report.id, room.id, media.id, circle, note.ifBlank { severity.labelTr }, severity, isKnown)
            haptics.performHapticFeedback(HapticFeedbackType.Confirm)
            state.back()
        })
    }
}
