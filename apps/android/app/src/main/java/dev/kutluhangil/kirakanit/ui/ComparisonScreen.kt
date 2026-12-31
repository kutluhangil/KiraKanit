package dev.kutluhangil.kirakanit.ui

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.gestures.detectHorizontalDragGestures
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Slider
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.clipRect
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.unit.dp
import dev.kutluhangil.kirakanit.R
import dev.kutluhangil.kirakanit.core.designsystem.KK
import dev.kutluhangil.kirakanit.core.designsystem.KiraKanitSpacing
import dev.kutluhangil.kirakanit.core.designsystem.RoomCorner
import dev.kutluhangil.kirakanit.core.designsystem.RoomCornerState
import dev.kutluhangil.kirakanit.core.integrity.CaptureStep
import dev.kutluhangil.kirakanit.data.InspectionReport
import dev.kutluhangil.kirakanit.data.RoomRecord
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

/** Everything the comparison shows for one room name in both reports. */
private class RoomPair(val name: String, val moveIn: InspectionReport?, val moveOut: InspectionReport?) {
    val before: RoomRecord? = moveIn?.rooms?.firstOrNull { it.name == name }
    val after: RoomRecord? = moveOut?.rooms?.firstOrNull { it.name == name }
}

@Composable
fun ComparisonScreen(state: AppState, isWide: Boolean) {
    val report = state.report
    val room = report?.rooms?.firstOrNull { it.id == state.roomId && !it.isMetersArea } ?: report?.rooms?.firstOrNull { !it.isMetersArea }
    Box(Modifier.fillMaxSize().verticalScroll(rememberScrollState())) {
        if (report == null || room == null) {
            EmptyHome(R.string.empty_report_title, R.string.empty_compare_message) { state.open(Screen.NewReport) }
            return@Box
        }
        val repository = state.container.repository
        val pair = remember(room.name, state.reports, report.id) {
            RoomPair(room.name, repository.pairedMoveIn(report), repository.pairedMoveOut(report))
        }
        val time = remember(room.name, pair.moveOut?.id) { Animatable(0f) }
        val isStill = KK.reducedMotion
        val scope = rememberCoroutineScope()
        val haptics = LocalHapticFeedback.current
        val setTime: (Float) -> Unit = { value ->
            if ((value * 4).toInt() != (time.value * 4).toInt()) haptics.performHapticFeedback(HapticFeedbackType.SegmentTick)
            scope.launch { time.snapTo(value) }
        }
        LaunchedEffect(time) {
            if (pair.moveOut == null) return@LaunchedEffect
            if (isStill) {
                time.snapTo(1f)
            } else {
                delay(500)
                time.animateTo(1f, tween(1600, easing = FastOutSlowInEasing))
            }
        }
        Column(Modifier.padding(ScreenPadding), verticalArrangement = Arrangement.spacedBy(KiraKanitSpacing.md)) {
            ScreenHeading(stringResource(R.string.compare_title, roomLabel(room.name)))
            Chips {
                report.rooms.filter { !it.isMetersArea }.forEach { item ->
                    ChoiceChip(roomLabel(item.name), item.id == room.id) { state.roomId = item.id }
                }
            }
            if (isWide) {
                Row(horizontalArrangement = Arrangement.spacedBy(28.dp)) {
                    Column(Modifier.weight(1f)) { TimeMachine(state, pair, time.value, setTime, isWide = true) }
                    Column(Modifier.widthIn(max = 420.dp), verticalArrangement = Arrangement.spacedBy(KiraKanitSpacing.md)) {
                        Damages(pair)
                        ComparePhotos(state, pair, time.value, setTime)
                    }
                }
            } else {
                TimeMachine(state, pair, time.value, setTime, isWide = false)
                Damages(pair)
                ComparePhotos(state, pair, time.value, setTime)
            }
        }
    }
}

@Composable
private fun Chips(content: @Composable RowScope.() -> Unit) =
    Row(Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(8.dp), content = content)

@Composable
private fun TimeMachine(state: AppState, pair: RoomPair, time: Float, onTime: (Float) -> Unit, isWide: Boolean) {
    val moment = stringResource(if (time < 0.5f) R.string.chip_move_in else R.string.chip_move_out)
    Column(verticalArrangement = Arrangement.spacedBy(KiraKanitSpacing.xs)) {
        RoomCorner(
            RoomCornerState(
                roomName = pair.name,
                time = time,
                newDamageCount = pair.after?.damages.orEmpty().count { !it.existedAtMoveIn },
                knownDamageCount = pair.before?.damages?.size ?: pair.after?.damages.orEmpty().count { it.existedAtMoveIn },
                keepsFurniture = pair.moveIn?.turkeyDetails?.furnished ?: false
            ),
            Modifier.fillMaxWidth().height(if (isWide) 440.dp else 330.dp)
        )
        if (pair.moveOut != null) {
            val date = (if (time < 0.5f) pair.moveIn else pair.moveOut)?.dateText ?: stringResource(R.string.compare_no_date)
            val label = stringResource(R.string.compare_slider)
            Text(stringResource(R.string.compare_moment, moment, date), style = KK.type.headline)
            Slider(
                time, onTime,
                Modifier.semantics {
                    contentDescription = label
                    stateDescription = moment
                },
                colors = maketSliderColors()
            )
            Row {
                Muted(stringResource(R.string.chip_move_in), onGround = true)
                Fill()
                Muted(stringResource(R.string.chip_move_out), onGround = true)
            }
        } else if (pair.moveIn != null) {
            MaketCard {
                Text(stringResource(R.string.compare_no_move_out), style = KK.type.body)
                MaketButton(stringResource(R.string.action_start_move_out), {
                    if (state.canExport(pair.moveIn)) {
                        state.container.repository.createMoveOutReport(pair.moveIn.id)?.let { state.select(it, pair.name) }
                    } else {
                        state.open(Screen.Paywall)
                    }
                })
            }
        }
    }
}

@Composable
private fun Damages(pair: RoomPair) {
    val items = pair.after?.damages ?: pair.before?.damages.orEmpty()
    Column(Modifier.fillMaxWidth().clip(CardShape).background(KK.colors.surface)) {
        if (items.isEmpty()) FormRow { Muted(stringResource(R.string.compare_no_damage), style = KK.type.body) }
        items.forEach { item ->
            val isKnown = item.existedAtMoveIn || pair.after == null
            FormRow {
                Text(item.note, Modifier.weight(1f), style = KK.type.headline)
                Badge(stringResource(if (isKnown) R.string.compare_known else R.string.compare_new), isKnown)
            }
        }
    }
}

@Composable
private fun ComparePhotos(state: AppState, pair: RoomPair, time: Float, onTime: (Float) -> Unit) {
    var stepKey by rememberSaveable { mutableStateOf("wide") }
    val repository = state.container.repository
    val old = pair.before?.media?.firstOrNull { it.stepKey == stepKey }
    val new = pair.after?.media?.firstOrNull { it.stepKey == stepKey }
    val title = stringResource(R.string.compare_photos)
    val moment = stringResource(if (time < 0.5f) R.string.chip_move_in else R.string.chip_move_out)
    Column(verticalArrangement = Arrangement.spacedBy(KiraKanitSpacing.sm)) {
        Text(title, style = KK.type.section)
        Chips {
            CaptureStep.standardSteps.forEach { step ->
                ChoiceChip(stringResource(stepText(step.key).title), step.key == stepKey) { stepKey = step.key }
            }
        }
        Box(
            Modifier
                .fillMaxWidth()
                .aspectRatio(4f / 3f)
                .clip(CardShape)
                .semantics(mergeDescendants = true) {
                    contentDescription = title
                    stateDescription = moment
                }
                .pointerInput(pair) {
                    if (pair.after == null) return@pointerInput
                    detectHorizontalDragGestures { change, _ ->
                        change.consume()
                        onTime((1 - change.position.x / size.width).coerceIn(0f, 1f))
                    }
                }
        ) {
            MediaPicture(repository, old, pair.before, Modifier.fillMaxSize(), stringResource(R.string.compare_no_move_in_photo), 1100)
            MediaPicture(
                repository, new, pair.after,
                Modifier.fillMaxSize().drawWithContent {
                    val edge = size.width * (1 - time)
                    clipRect(left = edge) { this@drawWithContent.drawContent() }
                    if (time in 0.01f..0.99f) drawRect(Color.White, Offset(edge - 2.dp.toPx(), 0f), Size(4.dp.toPx(), size.height))
                },
                stringResource(R.string.compare_no_move_out_photo), 1100
            )
        }
        (if (time < 0.5f) old else new)?.takeIf { it.sha256.isNotEmpty() }?.let {
            Muted(stringResource(R.string.photo_fingerprint, it.sha256.take(16)), style = KK.type.hash, onGround = true)
        }
    }
}
