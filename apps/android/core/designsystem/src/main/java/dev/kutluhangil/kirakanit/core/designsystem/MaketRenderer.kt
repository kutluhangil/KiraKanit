package dev.kutluhangil.kirakanit.core.designsystem

import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.clipPath
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.text.drawText
import kotlin.math.PI
import kotlin.math.tan

private typealias M = KiraKanitModelColors

val ModelMaterial.color: Color
    get() = when (this) {
        ModelMaterial.BLUE -> M.blue
        ModelMaterial.CREAM -> M.cream
        ModelMaterial.WOOD -> M.wood
        ModelMaterial.WHITE -> M.white
        ModelMaterial.TERRACOTTA -> M.terracotta
        ModelMaterial.PURPLE -> M.purple
        ModelMaterial.PURPLE_DARK -> M.purpleDark
        ModelMaterial.CORAL -> M.coral
        ModelMaterial.CORAL_DARK -> M.coralDark
        ModelMaterial.INK -> M.ink
    }

val RoomKind.floorColor: Color
    get() = when (this) {
        RoomKind.SALON -> M.salon
        RoomKind.MUTFAK -> M.mutfak
        RoomKind.BANYO -> M.banyo
        RoomKind.YATAK -> M.yatak
        RoomKind.YATAK2 -> M.yatak2
        RoomKind.BALKON -> M.balkon
        RoomKind.ANTRE -> M.antre
        RoomKind.WC -> M.wc
        RoomKind.SAYAC -> M.sayac
        RoomKind.DIGER -> M.diger
    }

internal class P3(val x: Double, val y: Double, val z: Double)

/** Draws the paper model with the painter's algorithm: every face is a filled quad, far to near. */
internal class MaketRenderer(
    private val scope: DrawScope,
    private val camera: MaketGeometry.Camera,
    private val colors: KiraKanitColors
) {
    private val dp = scope.density
    private val isNearXMax = camera.nearX > 0
    private val isNearYMax = camera.nearY > 0

    fun at(x: Double, y: Double, z: Double): Offset = camera.project(x, y, z).let { Offset(it.x.toFloat(), it.y.toFloat()) }

    fun path(points: List<P3>) = Path().apply {
        points.forEachIndexed { i, p ->
            val o = at(p.x, p.y, p.z)
            if (i == 0) moveTo(o.x, o.y) else lineTo(o.x, o.y)
        }
        close()
    }

    fun face(points: List<P3>, color: Color, shade: Double = 0.0, opacity: Double = 1.0) {
        val shape = path(points)
        scope.drawPath(shape, color, alpha = opacity.toFloat())
        if (shade > 0) scope.drawPath(shape, M.ink, alpha = (shade * opacity).toFloat())
    }

    fun floor(r: PlanRect, z: Double) = listOf(P3(r.x, r.y, z), P3(r.maxX, r.y, z), P3(r.maxX, r.maxY, z), P3(r.x, r.maxY, z))

    private fun wallX(x: Double, r: PlanRect, z0: Double, z1: Double) =
        listOf(P3(x, r.y, z0), P3(x, r.maxY, z0), P3(x, r.maxY, z1), P3(x, r.y, z1))

    private fun wallY(y: Double, r: PlanRect, z0: Double, z1: Double) =
        listOf(P3(r.x, y, z0), P3(r.maxX, y, z0), P3(r.maxX, y, z1), P3(r.x, y, z1))

    fun block(r: PlanRect, z0: Double, z1: Double, color: Color) {
        face(wallX(if (isNearXMax) r.maxX else r.x, r, z0, z1), color, DEEP_SHADE)
        face(wallY(if (isNearYMax) r.maxY else r.y, r, z0, z1), color, SIDE_SHADE)
        face(floor(r, z1), color)
    }

    fun base(plan: PlanRect, margin: Double = 14.0) {
        block(plan.grow(margin), -16.0, -10.0, colors.modelBase)
        block(plan.grow(margin - 4), -9.0, -1.0, colors.modelSlab)
    }

    /** [rise] is 0 for an outline on the floor and 1 for a fully built room. */
    fun room(room: PlanRoom, rise: Double, lift: Double) {
        val r = room.rect
        if (lift > 0.5) {
            face(floor(r, 0.0), M.ink, opacity = 0.22)
            block(r, lift - 4, lift, if (rise > OUTLINE) room.kind.floorColor else colors.modelEmpty)
        }
        if (rise <= OUTLINE) {
            emptyRoom(r, lift)
            return
        }
        val top = lift + MaketGeometry.WALL_HEIGHT * rise
        face(floor(r, lift), room.kind.floorColor)
        face(wallY(if (isNearYMax) r.y else r.maxY, r, lift, top), colors.modelWall)
        face(wallX(if (isNearXMax) r.x else r.maxX, r, lift, top), colors.modelWallSide)
        furniture(room.boxes, lift, rise)
        face(wallX(if (isNearXMax) r.maxX else r.x, r, lift, top), colors.modelWallSide, opacity = 0.66)
        face(wallY(if (isNearYMax) r.maxY else r.y, r, lift, top), colors.modelWall, opacity = 0.66)
    }

    fun furniture(boxes: List<ModelBox>, z: Double, rise: Double) {
        for (index in MaketGeometry.paintOrder(boxes.map { it.rect }, camera)) {
            block(boxes[index].rect, z, z + boxes[index].height * rise, boxes[index].material.color)
        }
    }

    private fun emptyRoom(r: PlanRect, z: Double) {
        val outline = path(floor(r.grow(-1.0), z))
        scope.drawPath(outline, colors.modelEmpty)
        scope.clipPath(outline) {
            var offset = -r.height
            while (offset <= r.width) {
                drawLine(
                    colors.modelEmptyStripe,
                    at(r.x + offset, r.maxY, z),
                    at(r.x + offset + r.height, r.y, z),
                    strokeWidth = (4 * camera.scale).toFloat()
                )
                offset += 12
            }
        }
        val dash = PathEffect.dashPathEffect(floatArrayOf(6 * dp, 4 * dp))
        scope.drawPath(outline, colors.action, style = Stroke(2 * dp, join = StrokeJoin.Round, pathEffect = dash))
    }

    /** Names a missing room. Drawn after every room, so no wall can cover it. */
    fun label(text: TextLayoutResult, room: PlanRoom, lift: Double) {
        val center = at(room.rect.midX, room.rect.midY, lift)
        val size = Size(text.size.width + 16 * dp, text.size.height + 8 * dp)
        scope.drawRoundRect(
            colors.surface,
            Offset(center.x - size.width / 2, center.y - size.height / 2),
            size,
            CornerRadius(size.height / 2)
        )
        scope.drawText(text, colors.pendingText, Offset(center.x - text.size.width / 2f, center.y - text.size.height / 2f))
    }

    fun roof(closed: Double, width: Double = MaketGeometry.PLAN_WIDTH, depth: Double = MaketGeometry.PLAN_HEIGHT) {
        if (closed <= 0.01) return
        val z = 128 - 103 * closed
        val eave = 8.0
        val ridgeY = depth / 2
        val slope = tan(27.8 * PI / 180)
        val ridgeZ = z + (ridgeY + eave) * slope
        val x0 = -eave
        val x1 = width + eave
        val opacity = (closed * 1.8).coerceIn(0.0, 1.0)

        val gableX = if (isNearXMax) width else 0.0
        face(listOf(P3(gableX, 0.0, z), P3(gableX, depth, z), P3(gableX, ridgeY, z + ridgeY * slope)), colors.modelWallSide, opacity = opacity)

        fun side(edgeY: Double, shade: Double) {
            face(
                listOf(P3(x0, edgeY, z), P3(x1, edgeY, z), P3(x1, ridgeY, ridgeZ), P3(x0, ridgeY, ridgeZ)),
                colors.roof, shade, opacity
            )
            for (row in 1 until ROOF_ROWS) {
                val t = row.toDouble() / ROOF_ROWS
                val y = edgeY + (ridgeY - edgeY) * t
                val height = z + (ridgeZ - z) * t
                scope.drawLine(colors.roofShade, at(x0, y, height), at(x1, y, height), 1.6f * dp, alpha = opacity.toFloat())
            }
        }
        side(if (isNearYMax) -eave else depth + eave, 0.12)
        side(if (isNearYMax) depth + eave else -eave, 0.0)
        scope.drawLine(colors.roofShade, at(x0, ridgeY, ridgeZ), at(x1, ridgeY, ridgeZ), 4 * dp, StrokeCap.Round, alpha = opacity.toFloat())
    }

    companion object {
        const val OUTLINE = 0.02
        private const val SIDE_SHADE = 0.16
        private const val DEEP_SHADE = 0.30
        private const val ROOF_ROWS = 10
    }
}
