package dev.kutluhangil.kirakanit.core.designsystem

import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.snap
import androidx.compose.animation.core.spring
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.gestures.detectHorizontalDragGestures
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.CustomAccessibilityAction
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.customActions
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.unit.sp

/** One room as the model needs it: [name] picks the shape, [label] is what the person reads. */
data class ModelRoom(val id: String, val name: String, val label: String, val isCompleted: Boolean)

val ModelTurnRange = -80f..10f
const val DEFAULT_MODEL_TURN = -34f
private const val LIFT = 20.0

/** Time-based values for the model. The canvas only redraws while something is moving. */
private class ModelMotion {
    private class Track(val from: Double, val to: Double, val start: Long, val duration: Long, val overshoot: Double)

    private val tracks = HashMap<String, Track>()
    var endsAt = 0L
        private set

    fun value(key: String, now: Long): Double {
        val track = tracks[key] ?: return 0.0
        if (now >= track.start + track.duration) return track.to
        if (now <= track.start) return track.from
        val t = (now - track.start).toDouble() / track.duration
        return track.from + (track.to - track.from) * MaketGeometry.settle(t, track.overshoot)
    }

    fun target(key: String) = tracks[key]?.to ?: 0.0

    fun set(key: String, target: Double, now: Long, ms: Int, delayMs: Int = 0, overshoot: Double = 1.1, animated: Boolean, from: Double? = null) {
        val start = now + delayMs * NANOS
        val duration = if (animated) ms * NANOS else 0
        tracks[key] = Track(if (animated) from ?: value(key, now) else target, target, if (animated) start else now, duration, overshoot)
        endsAt = maxOf(endsAt, if (animated) start + duration else now)
    }

    private companion object {
        const val NANOS = 1_000_000L
    }
}

/** The interactive 3D model of the home. Captured rooms stand up; missing rooms stay a dashed outline. */
@Composable
fun HomeModel(
    rooms: List<ModelRoom>,
    turn: Float,
    onTurn: (Float) -> Unit,
    description: String,
    modifier: Modifier = Modifier,
    selectedId: String? = null,
    showsRoof: Boolean = false,
    roofClosed: Boolean = false,
    onSelect: ((String) -> Unit)? = null
) {
    val colors = KK.colors
    val reducedMotion = KK.reducedMotion
    val density = LocalDensity.current.density
    val motion = remember { ModelMotion() }
    var now by remember { mutableLongStateOf(0L) }
    var pass by remember { mutableIntStateOf(0) }
    val plan = remember(rooms.map { it.id to it.name }) { MaketGeometry.layout(rooms.map { it.id to it.name }) }
    val measurer = rememberTextMeasurer()
    val labelStyle = KK.type.micro.copy(fontWeight = FontWeight.ExtraBold, fontSize = 12.sp)
    val labels = remember(rooms.map { it.label }, labelStyle, density) { rooms.map { measurer.measure(it.label, labelStyle, maxLines = 1) } }
    val currentTurn by rememberUpdatedState(turn)
    val currentOnTurn by rememberUpdatedState(onTurn)
    val currentOnSelect by rememberUpdatedState(onSelect)

    // First appearance and a changed plan: the rooms grow one after the other.
    remember(plan) {
        val start = System.nanoTime()
        rooms.forEachIndexed { index, room ->
            motion.set(
                "rise-${room.id}", if (room.isCompleted) 1.0 else 0.0, start,
                KiraKanitMotion.MODEL_RISE_MS, 150 + index * KiraKanitMotion.MODEL_STAGGER_MS,
                animated = !reducedMotion, from = 0.0
            )
        }
        now = start
        pass++
    }
    LaunchedEffect(rooms, selectedId, roofClosed) {
        val start = System.nanoTime()
        val animated = !reducedMotion
        rooms.forEach { room ->
            val rise = if (room.isCompleted) 1.0 else 0.0
            if (motion.target("rise-${room.id}") != rise) motion.set("rise-${room.id}", rise, start, KiraKanitMotion.MODEL_RISE_MS, animated = animated)
            val lift = if (room.id == selectedId) LIFT else 0.0
            if (motion.target("lift-${room.id}") != lift) motion.set("lift-${room.id}", lift, start, KiraKanitMotion.MODEL_LIFT_MS, animated = animated)
        }
        val roof = if (roofClosed) 1.0 else 0.0
        if (motion.target("roof") != roof) motion.set("roof", roof, start, KiraKanitMotion.ROOF_MS, overshoot = 0.7, animated = animated)
        now = start
        pass++
    }
    LaunchedEffect(pass) {
        while (now < motion.endsAt) withFrameNanos { now = it }
        now = maxOf(now, motion.endsAt)
    }

    fun camera(size: Size, roof: Double) = MaketGeometry.Camera(
        tilt = 54 + 8 * roof,
        turn = currentTurn + (if (showsRoof) 6 * roof else 0.0),
        scale = minOf(size.width / 372.0, size.height / (if (showsRoof) 350.0 else 318.0)),
        pivot = PlanPoint(MaketGeometry.PLAN_WIDTH / 2, MaketGeometry.PLAN_HEIGHT / 2),
        screen = PlanPoint(size.width / 2.0, size.height * (if (showsRoof) 0.58 else 0.5))
    )

    fun roomAt(point: Offset, size: Size): String? {
        val camera = camera(size, 0.0)
        return MaketGeometry.paintOrder(plan.map { it.rect }, camera).asReversed().map { plan[it] }.firstOrNull { room ->
            val r = room.rect
            val z = if (room.id == selectedId) LIFT else 0.0
            contains(
                listOf(camera.project(r.x, r.y, z), camera.project(r.maxX, r.y, z), camera.project(r.maxX, r.maxY, z), camera.project(r.x, r.maxY, z)),
                point
            )
        }?.id
    }

    val selectedLabel = rooms.firstOrNull { it.id == selectedId }?.label
    Canvas(
        modifier
            .semantics {
                contentDescription = description
                selectedLabel?.let { stateDescription = it }
                onSelect?.let { select ->
                    customActions = rooms.map { room -> CustomAccessibilityAction(room.label) { select(room.id); true } }
                }
            }
            .pointerInput(Unit) {
                detectHorizontalDragGestures { change, amount ->
                    change.consume()
                    currentOnTurn((currentTurn - amount / density * 0.4f).coerceIn(ModelTurnRange))
                }
            }
            .pointerInput(plan, selectedId) {
                detectTapGestures { point ->
                    val select = currentOnSelect ?: return@detectTapGestures
                    roomAt(point, Size(size.width.toFloat(), size.height.toFloat()))?.let(select)
                }
            }
    ) {
        val roof = if (showsRoof) motion.value("roof", now) else 0.0
        val camera = camera(size, roof)
        val renderer = MaketRenderer(this, camera, colors)
        renderer.base(PlanRect(0.0, 0.0, MaketGeometry.PLAN_WIDTH, MaketGeometry.PLAN_HEIGHT))
        fun rise(room: PlanRoom) = motion.value("rise-${room.id}", now).coerceAtLeast(0.0)
        fun lift(room: PlanRoom) = motion.value("lift-${room.id}", now).coerceAtLeast(0.0)
        for (index in MaketGeometry.paintOrder(plan.map { it.rect }, camera)) {
            renderer.room(plan[index], rise(plan[index]), lift(plan[index]))
        }
        plan.forEachIndexed { index, room ->
            if (rise(room) <= MaketRenderer.OUTLINE && index < labels.size) renderer.label(labels[index], room, lift(room))
        }
        renderer.roof(roof)
    }
}

private fun contains(polygon: List<PlanPoint>, point: Offset): Boolean {
    var inside = false
    var j = polygon.lastIndex
    for (i in polygon.indices) {
        val a = polygon[i]
        val b = polygon[j]
        if ((a.y > point.y) != (b.y > point.y) && point.x < (b.x - a.x) * (point.y - a.y) / (b.y - a.y) + a.x) inside = !inside
        j = i
    }
    return inside
}

/** One room of the model, used on room cards and headers. */
@Composable
fun RoomModel(name: String, isCompleted: Boolean, modifier: Modifier = Modifier, bedroomIndex: Int = 0) {
    val colors = KK.colors
    val rise by animateFloatAsState(
        if (isCompleted) 1f else 0f,
        if (KK.reducedMotion) snap() else spring(dampingRatio = 0.62f, stiffness = 110f),
        label = "rise"
    )
    val room = remember(name, bedroomIndex) {
        PlanRoom(name, name, MaketGeometry.kind(name, bedroomIndex), PlanRect(0.0, 0.0, 104.0, 84.0))
    }
    Canvas(modifier) {
        val camera = MaketGeometry.Camera(
            tilt = 54.0,
            turn = DEFAULT_MODEL_TURN.toDouble(),
            scale = minOf(size.width / 158.0, size.height / 128.0),
            pivot = PlanPoint(52.0, 42.0),
            screen = PlanPoint(size.width / 2.0, size.height * 0.55)
        )
        val renderer = MaketRenderer(this, camera, colors)
        renderer.base(room.rect, margin = 8.0)
        renderer.room(room, rise.toDouble().coerceAtLeast(0.0), 0.0)
    }
}
