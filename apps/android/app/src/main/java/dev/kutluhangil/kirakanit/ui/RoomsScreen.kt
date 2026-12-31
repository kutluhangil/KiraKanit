package dev.kutluhangil.kirakanit.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.GridItemSpan
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.KeyboardArrowRight
import androidx.compose.material.icons.rounded.Add
import androidx.compose.material.icons.rounded.Key
import androidx.compose.material.icons.rounded.Speed
import androidx.compose.material3.Icon
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import dev.kutluhangil.kirakanit.R
import dev.kutluhangil.kirakanit.core.designsystem.KK
import dev.kutluhangil.kirakanit.core.designsystem.KiraKanitSpacing
import dev.kutluhangil.kirakanit.core.designsystem.RoomModel
import dev.kutluhangil.kirakanit.data.InspectionReport
import dev.kutluhangil.kirakanit.data.RoomRecord

@Composable
fun RoomsScreen(state: AppState) {
    val report = state.report
    if (report == null) {
        Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState())) {
            EmptyHome(R.string.empty_report_title, R.string.empty_rooms_message) { state.open(Screen.NewReport) }
        }
        return
    }
    var asksName by rememberSaveable { mutableStateOf(false) }
    val bedrooms = remember(report.rooms) { report.rooms.filter { it.name.startsWith("Yatak") }.map { it.id } }
    LazyVerticalGrid(
        GridCells.Adaptive(158.dp),
        Modifier.fillMaxSize(),
        contentPadding = ScreenPadding,
        horizontalArrangement = Arrangement.spacedBy(14.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        item(span = { GridItemSpan(maxLineSpan) }) {
            ScreenHeading(
                stringResource(R.string.tab_rooms),
                subtitle = stringResource(R.string.report_progress, stringResource(report.kind.label), report.completedRoomCount, report.totalRoomCount)
            )
        }
        item(span = { GridItemSpan(maxLineSpan) }) { Records(state, report) { asksName = true } }
        items(report.rooms, key = { it.id }) { room ->
            RoomTile(room, bedrooms.indexOf(room.id).coerceAtLeast(0)) { state.openRoom(room) }
        }
    }
    if (asksName) {
        AddRoomDialog(onDismiss = { asksName = false }) { state.container.repository.addCustomRoom(report.id, it) }
    }
}

@Composable
private fun Records(state: AppState, report: InspectionReport, onAddRoom: () -> Unit) {
    Column(Modifier.fillMaxWidth().clip(CardShape).background(KK.colors.surface)) {
        RecordRow(
            stringResource(R.string.details_title), stringResource(R.string.details_subtitle, report.keyCount), Icons.Rounded.Key
        ) { state.open(Screen.Handover) }
        RecordRow(
            stringResource(R.string.damages_and_meters_title),
            stringResource(R.string.damages_and_meters_subtitle, report.allDamages.size, report.meters.count { it.value.isNotEmpty() }),
            Icons.Rounded.Speed
        ) { state.open(Screen.Meters) }
        if (!report.isLocked) {
            RecordRow(stringResource(R.string.add_room_title), stringResource(R.string.add_room_subtitle), Icons.Rounded.Add, onAddRoom)
        }
    }
}

@Composable
private fun RecordRow(title: String, detail: String, icon: ImageVector, onClick: () -> Unit) = FormRow(onClick) {
    Icon(icon, null, Modifier.size(24.dp), tint = KK.colors.action)
    Column(Modifier.weight(1f)) {
        Text(title, style = KK.type.headline)
        Muted(detail)
    }
    Icon(Icons.AutoMirrored.Rounded.KeyboardArrowRight, null, tint = KK.colors.muted)
}

@Composable
private fun RoomTile(room: RoomRecord, bedroomIndex: Int, onClick: () -> Unit) {
    MaketCard(Modifier.pressable(CardShape, onClick = onClick).semantics(mergeDescendants = true) {}, padding = 16.dp, spacing = KiraKanitSpacing.xs) {
        RoomModel(room.name, room.isCompleted, Modifier.fillMaxWidth().height(112.dp), bedroomIndex)
        Text(roomLabel(room.name), style = KK.type.section, maxLines = 1)
        Text(roomSummary(room), color = KK.colors.muted, style = KK.type.caption, minLines = 2, maxLines = 2)
        StatusBadge(room)
    }
}

@Composable
private fun AddRoomDialog(onDismiss: () -> Unit, onAdd: (String) -> Unit) {
    var name by rememberSaveable { mutableStateOf("") }
    MaketDialog(
        title = stringResource(R.string.add_room_title),
        message = null,
        confirmLabel = stringResource(R.string.action_add),
        dismissLabel = stringResource(R.string.action_cancel),
        onConfirm = {
            onAdd(name)
            onDismiss()
        },
        onDismiss = onDismiss
    ) {
        OutlinedTextField(name, { name = it }, label = { Text(stringResource(R.string.add_room_placeholder)) }, singleLine = true, shape = ControlShape)
    }
}
