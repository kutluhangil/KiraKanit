package dev.kutluhangil.kirakanit.ui

import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.MutableState
import androidx.compose.runtime.Stable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.Saver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import dev.kutluhangil.kirakanit.data.AppContainer
import dev.kutluhangil.kirakanit.data.InspectionReport
import dev.kutluhangil.kirakanit.data.MediaRecord
import dev.kutluhangil.kirakanit.data.RoomRecord
import kotlinx.serialization.KSerializer
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json

@Serializable
enum class AppTab { REPORT, ROOMS, COMPARE, APPROVAL, SETTINGS }

/** Pages that open above the tabs. The system back gesture closes them one by one. */
@Serializable
sealed interface Screen {
    @Serializable data object NewReport : Screen
    @Serializable data object Settings : Screen
    @Serializable data object Handover : Screen
    @Serializable data object Meters : Screen
    @Serializable data object FaceToFace : Screen
    @Serializable data object Share : Screen
    @Serializable data object Pdf : Screen
    @Serializable data object Paywall : Screen
    @Serializable data class Detail(val roomId: String) : Screen
    @Serializable data class Annotate(val roomId: String, val mediaId: String) : Screen
    @Serializable data class Capture(val roomId: String) : Screen
}

@Serializable
private data class SavedState(val tab: AppTab, val stack: List<Screen>, val reportId: String?, val roomId: String?)

@Stable
class AppState private constructor(val container: AppContainer, saved: SavedState) {
    var tab by mutableStateOf(saved.tab)
    val stack = mutableStateListOf<Screen>().apply { addAll(saved.stack) }
    var reports by mutableStateOf(container.repository.reports)
        internal set
    private var reportId by mutableStateOf(saved.reportId)
    var roomId by mutableStateOf(saved.roomId)

    val report: InspectionReport? get() = reports.firstOrNull { it.id == reportId } ?: reports.firstOrNull()

    fun room(id: String): RoomRecord? = report?.rooms?.firstOrNull { it.id == id }

    fun select(report: InspectionReport, roomName: String? = null) {
        reportId = report.id
        roomId = report.rooms.firstOrNull { it.name == roomName }?.id
    }

    fun open(screen: Screen) {
        if (stack.lastOrNull() != screen) stack.add(screen)
    }

    fun back() {
        stack.removeLastOrNull()
    }

    fun openRoom(room: RoomRecord) {
        roomId = room.id
        when {
            room.isCompleted -> open(Screen.Detail(room.id))
            room.isMetersArea -> open(Screen.Meters)
            else -> capture(room)
        }
    }

    fun capture(room: RoomRecord) {
        val report = report ?: return
        if (report.isLocked) return
        roomId = room.id
        val isFree = container.billing.entitlement.value.isFreeRoomCaptureAllowed(report.completedRoomCount)
        open(if (report.isDemo || room.isCompleted || isFree) Screen.Capture(room.id) else Screen.Paywall)
    }

    fun canExport(report: InspectionReport): Boolean = container.billing.entitlement.value.canExportOrShare(report.isDemo)

    fun enqueueUpload(report: InspectionReport, media: MediaRecord) {
        if (report.isDemo) return
        container.uploads.enqueue(report.id, media)
        container.scheduleUploads()
    }

    companion object {
        private val json = Json { ignoreUnknownKeys = true }

        fun saver(container: AppContainer) = Saver<AppState, String>(
            save = { json.encodeToString(SavedState(it.tab, it.stack.toList(), it.reportId, it.roomId)) },
            restore = { text -> runCatching { AppState(container, json.decodeFromString(text)) }.getOrNull() }
        )

        fun create(container: AppContainer) = AppState(container, SavedState(AppTab.REPORT, emptyList(), null, null))
    }
}

@Composable
fun rememberAppState(container: AppContainer): AppState {
    val state = rememberSaveable(saver = AppState.saver(container)) { AppState.create(container) }
    LaunchedEffect(state) { container.repository.state.collect { state.reports = it } }
    return state
}

/** Form values that survive rotation and a killed process. */
@Composable
fun <T> rememberSaved(serializer: KSerializer<T>, vararg keys: Any?, initial: () -> T): MutableState<T> = rememberSaveable(
    inputs = keys,
    saver = Saver(
        save = { Json.encodeToString(serializer, it.value) },
        restore = { mutableStateOf(Json.decodeFromString(serializer, it)) }
    )
) { mutableStateOf(initial()) }
