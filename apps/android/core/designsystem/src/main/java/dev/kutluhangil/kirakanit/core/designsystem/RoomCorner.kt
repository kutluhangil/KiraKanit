package dev.kutluhangil.kirakanit.core.designsystem

import androidx.compose.foundation.Canvas
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathMeasure
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke

private const val WIDTH = 220.0
private const val DEPTH = 190.0
private const val WALL = 150.0

private fun line(vararg v: Double) = v.toList().chunked(2) { PlanPoint(it[0], it[1]) }

private val cracks = listOf(
    line(142.0, 0.0, 150.0, 20.0, 138.0, 36.0, 152.0, 56.0, 145.0, 74.0, 158.0, 92.0, 149.0, 108.0),
    line(196.0, 150.0, 188.0, 128.0, 199.0, 112.0, 190.0, 92.0, 201.0, 76.0),
    line(24.0, 0.0, 32.0, 16.0, 22.0, 30.0, 33.0, 44.0)
)
private val scratches = listOf(
    line(120.0, 150.0, 154.0, 160.0, 178.0, 154.0),
    line(170.0, 100.0, 190.0, 122.0, 196.0, 142.0),
    line(52.0, 160.0, 76.0, 172.0, 98.0, 168.0)
)

/** What one room corner shows between move-in (time 0) and move-out (time 1). */
data class RoomCornerState(
    val roomName: String,
    val time: Float,
    val newDamageCount: Int,
    val knownDamageCount: Int,
    val keepsFurniture: Boolean,
    val turn: Double = 42.0
)

@Composable
fun RoomCorner(state: RoomCornerState, modifier: Modifier = Modifier) {
    val colors = KK.colors
    Canvas(modifier) { drawRoomCorner(state, colors) }
}

/** Known damage is always visible; new damage draws itself on the wall near the end. */
fun DrawScope.drawRoomCorner(state: RoomCornerState, colors: KiraKanitColors, zoom: Double = 1.0) {
    val kind = MaketGeometry.kind(state.roomName)
    val time = state.time.toDouble()
    val camera = MaketGeometry.Camera(
        tilt = 58.0,
        turn = state.turn,
        scale = minOf(size.width / 380.0, size.height / 352.0) * zoom,
        pivot = PlanPoint(WIDTH / 2, DEPTH / 2),
        screen = PlanPoint(size.width / 2.0, size.height * (0.5 + 0.18 * zoom))
    )
    val r = MaketRenderer(this, camera, colors)
    val floor = PlanRect(0.0, 0.0, WIDTH, DEPTH)
    r.block(floor.grow(12.0), -18.0, -10.0, colors.modelBase)
    r.block(floor, -9.0, 0.0, kind.floorColor)
    var x = 22.0
    while (x < WIDTH) {
        drawLine(KiraKanitModelColors.ink, r.at(x, 0.0, 0.0), r.at(x, DEPTH, 0.0), 1 * density, alpha = 0.12f)
        x += 22
    }

    fun back(u: Double, v: Double, w: Double, h: Double) = listOf(
        P3(u, 0.0, WALL - v), P3(u + w, 0.0, WALL - v), P3(u + w, 0.0, WALL - v - h), P3(u, 0.0, WALL - v - h)
    )
    fun left(u: Double, v: Double, w: Double, h: Double): List<P3> {
        val y = DEPTH - u
        return listOf(P3(0.0, y, WALL - v), P3(0.0, y - w, WALL - v), P3(0.0, y - w, WALL - v - h), P3(0.0, y, WALL - v - h))
    }
    r.face(back(0.0, 0.0, WIDTH, WALL), colors.modelWall)
    r.face(back(0.0, 143.0, WIDTH, 7.0), colors.modelWallSide)
    r.face(left(0.0, 0.0, DEPTH, WALL), colors.modelWallSide)
    r.face(left(0.0, 143.0, DEPTH, 7.0), colors.modelWallSide, shade = 0.16)
    r.face(left(52.0, 24.0, 88.0, 74.0), KiraKanitModelColors.white)
    r.face(left(58.0, 30.0, 35.0, 62.0), KiraKanitModelColors.banyo)
    r.face(left(99.0, 30.0, 35.0, 62.0), KiraKanitModelColors.banyo)
    val picture = if (state.keepsFurniture) 1.0 else (1 - time / 0.45).coerceAtLeast(0.0)
    if (picture > 0) {
        r.face(back(40.0, 34.0, 62.0, 46.0), KiraKanitModelColors.wood, opacity = picture)
        r.face(back(46.0, 40.0, 50.0, 34.0), KiraKanitModelColors.mutfak, opacity = picture)
    }

    scratches.take(state.knownDamageCount).forEach { mark ->
        stroke(mark.map { r.at(it.x, it.y, 0.2) }, KiraKanitModelColors.scratch, 4f, 1f)
    }
    val drawn = ((time - 0.35) / 0.65).coerceIn(0.0, 1.0).toFloat()
    if (drawn > 0) {
        cracks.take(state.newDamageCount).forEach { mark ->
            stroke(mark.map { r.at(it.x, 0.0, WALL - it.y) }, KiraKanitModelColors.crack, 5f, drawn)
        }
    }

    val presence = if (state.keepsFurniture) 1.0 else (1 - time / 0.6).coerceAtLeast(0.0)
    if (presence > 0.02) {
        val room = PlanRoom(state.roomName, state.roomName, kind, floor)
        r.furniture(room.boxes.map { it.copy(height = it.height * 1.9) }, 0.0, presence)
    }
}

private fun DrawScope.stroke(points: List<Offset>, color: Color, width: Float, amount: Float) {
    val whole = Path().apply {
        points.forEachIndexed { i, p -> if (i == 0) moveTo(p.x, p.y) else lineTo(p.x, p.y) }
    }
    val part = if (amount >= 1f) whole else Path().also { target ->
        val measure = PathMeasure().apply { setPath(whole, false) }
        measure.getSegment(0f, measure.length * amount, target)
    }
    drawPath(part, color, style = Stroke(width * density, cap = StrokeCap.Round, join = StrokeJoin.Round))
}
