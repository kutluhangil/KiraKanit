package dev.kutluhangil.kirakanit.core.designsystem

import java.util.Locale
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

data class PlanPoint(val x: Double, val y: Double)

data class PlanRect(val x: Double, val y: Double, val width: Double, val height: Double) {
    val maxX get() = x + width
    val maxY get() = y + height
    val midX get() = x + width / 2
    val midY get() = y + height / 2
    fun grow(by: Double) = PlanRect(x - by, y - by, width + 2 * by, height + 2 * by)
}

enum class ModelMaterial { BLUE, CREAM, WOOD, WHITE, TERRACOTTA, PURPLE, PURPLE_DARK, CORAL, CORAL_DARK, INK }

/** Furniture as fractions of the room (x, y, width, depth), then height in plan units. */
class Furniture(val x: Double, val y: Double, val w: Double, val d: Double, val h: Double, val material: ModelMaterial)

enum class RoomKind(
    /** Share of the floor plan the room takes when no hand-drawn plan matches. */
    val weight: Double,
    val furniture: List<Furniture>
) {
    SALON(5.0, listOf(
        Furniture(0.083, 0.164, 0.217, 0.636, 16.0, ModelMaterial.BLUE),
        Furniture(0.5, 0.327, 0.283, 0.309, 9.0, ModelMaterial.CREAM),
        Furniture(0.83, 0.109, 0.117, 0.545, 20.0, ModelMaterial.WOOD)
    )),
    MUTFAK(3.0, listOf(
        Furniture(0.071, 0.079, 0.857, 0.237, 18.0, ModelMaterial.WHITE),
        Furniture(0.357, 0.526, 0.357, 0.316, 13.0, ModelMaterial.TERRACOTTA)
    )),
    BANYO(2.2, listOf(
        Furniture(0.1, 0.079, 0.4, 0.763, 12.0, ModelMaterial.WHITE),
        Furniture(0.633, 0.605, 0.267, 0.263, 14.0, ModelMaterial.WHITE)
    )),
    YATAK(4.0, listOf(
        Furniture(0.106, 0.095, 0.424, 0.155, 18.0, ModelMaterial.PURPLE_DARK),
        Furniture(0.106, 0.262, 0.424, 0.619, 12.0, ModelMaterial.WHITE),
        Furniture(0.788, 0.119, 0.152, 0.738, 28.0, ModelMaterial.PURPLE)
    )),
    YATAK2(4.0, listOf(
        Furniture(0.077, 0.066, 0.558, 0.131, 28.0, ModelMaterial.CORAL),
        Furniture(0.385, 0.361, 0.519, 0.42, 12.0, ModelMaterial.WHITE),
        Furniture(0.385, 0.795, 0.519, 0.115, 18.0, ModelMaterial.CORAL_DARK)
    )),
    BALKON(1.8, listOf(
        Furniture(0.067, 0.235, 0.133, 0.47, 16.0, ModelMaterial.TERRACOTTA),
        Furniture(0.767, 0.235, 0.15, 0.47, 12.0, ModelMaterial.TERRACOTTA)
    )),
    ANTRE(1.8, listOf(Furniture(0.75, 0.2, 0.208, 0.4, 20.0, ModelMaterial.WOOD))),
    WC(1.2, listOf(Furniture(0.25, 0.158, 0.45, 0.474, 12.0, ModelMaterial.WHITE))),
    SAYAC(1.0, listOf(
        Furniture(0.214, 0.095, 0.5, 0.238, 24.0, ModelMaterial.INK),
        Furniture(0.214, 0.405, 0.5, 0.238, 24.0, ModelMaterial.BLUE),
        Furniture(0.214, 0.714, 0.5, 0.19, 24.0, ModelMaterial.TERRACOTTA)
    )),
    DIGER(1.8, listOf(Furniture(0.3, 0.3, 0.4, 0.4, 12.0, ModelMaterial.WOOD)))
}

data class ModelBox(val rect: PlanRect, val height: Double, val material: ModelMaterial)

data class PlanRoom(val id: String, val name: String, val kind: RoomKind, val rect: PlanRect) {
    val boxes: List<ModelBox>
        get() = kind.furniture.map {
            ModelBox(
                PlanRect(rect.x + it.x * rect.width, rect.y + it.y * rect.height, it.w * rect.width, it.d * rect.height),
                it.h,
                it.material
            )
        }
}

/** Geometry of the 3D model home. Pure math; iOS (`MaketGeometry.swift`) and the web page use the same numbers. */
object MaketGeometry {
    const val PLAN_WIDTH = 264.0
    const val PLAN_HEIGHT = 228.0
    const val WALL_HEIGHT = 24.0
    private val turkish: Locale = Locale.forLanguageTag("tr-TR")

    fun kind(roomName: String, bedroomIndex: Int = 0): RoomKind {
        val n = roomName.lowercase(turkish)
        fun has(vararg words: String) = words.any { it in n }
        return when {
            has("wc", "tuvalet") -> RoomKind.WC
            has("banyo", "duş") -> RoomKind.BANYO
            has("mutfak") -> RoomKind.MUTFAK
            has("yatak", "çocuk", "misafir") -> if (bedroomIndex % 2 == 0) RoomKind.YATAK else RoomKind.YATAK2
            has("salon", "yaşam", "oturma") -> RoomKind.SALON
            has("balkon", "teras", "bahçe") -> RoomKind.BALKON
            has("antre", "hol", "koridor", "giriş") -> RoomKind.ANTRE
            has("sayaç") -> RoomKind.SAYAC
            else -> RoomKind.DIGER
        }
    }

    /** The 2+1 plan drawn by hand for the design; other homes are packed with [squarify]. */
    private val twoPlusOne = mapOf(
        "Salon" to PlanRect(0.0, 34.0, 120.0, 110.0),
        "Mutfak" to PlanRect(120.0, 0.0, 84.0, 76.0),
        "Banyo" to PlanRect(204.0, 0.0, 60.0, 76.0),
        "Yatak 1" to PlanRect(0.0, 144.0, 132.0, 84.0),
        "Yatak 2" to PlanRect(160.0, 106.0, 104.0, 122.0),
        "Balkon" to PlanRect(0.0, 0.0, 120.0, 34.0),
        "Antre" to PlanRect(120.0, 76.0, 144.0, 30.0),
        "WC" to PlanRect(120.0, 106.0, 40.0, 38.0),
        "Sayaçlar" to PlanRect(132.0, 144.0, 28.0, 84.0)
    )

    /** Places rooms, given as id and stored name, on the floor plan. */
    fun layout(rooms: List<Pair<String, String>>): List<PlanRoom> {
        var bedrooms = 0
        val kinds = rooms.map { (_, name) ->
            kind(name, bedrooms).also { if (it == RoomKind.YATAK || it == RoomKind.YATAK2) bedrooms++ }
        }
        val rects = if (rooms.size == twoPlusOne.size && rooms.map { it.second }.toSet() == twoPlusOne.keys) {
            rooms.map { twoPlusOne.getValue(it.second) }
        } else {
            squarify(kinds.map { it.weight }, PlanRect(0.0, 0.0, PLAN_WIDTH, PLAN_HEIGHT))
        }
        return rooms.indices.map { PlanRoom(rooms[it].first, rooms[it].second, kinds[it], rects[it]) }
    }

    /** Squarified treemap: fills [bounds] completely and keeps every room close to a square. */
    internal fun squarify(weights: List<Double>, bounds: PlanRect): List<PlanRect> {
        if (weights.isEmpty()) return emptyList()
        val unit = bounds.width * bounds.height / weights.sum()
        val queue = ArrayDeque(weights.indices.sortedByDescending { weights[it] })
        val result = Array(weights.size) { bounds }
        var free = bounds
        fun worst(row: List<Int>, side: Double): Double {
            val areas = row.map { weights[it] * unit }
            val sum = areas.sum()
            return max(side * side * areas.max() / (sum * sum), sum * sum / (side * side * areas.min()))
        }
        while (queue.isNotEmpty()) {
            val side = min(free.width, free.height)
            val row = mutableListOf(queue.removeFirst())
            while (queue.isNotEmpty() && worst(row + queue.first(), side) <= worst(row, side)) row += queue.removeFirst()
            val thickness = row.sumOf { weights[it] * unit } / side
            val isWide = free.width >= free.height
            var offset = 0.0
            for (index in row) {
                val length = weights[index] * unit / thickness
                result[index] = if (isWide) {
                    PlanRect(free.x, free.y + offset, thickness, length)
                } else {
                    PlanRect(free.x + offset, free.y, length, thickness)
                }
                offset += length
            }
            free = if (isWide) {
                PlanRect(free.x + thickness, free.y, free.width - thickness, free.height)
            } else {
                PlanRect(free.x, free.y + thickness, free.width, free.height - thickness)
            }
        }
        return result.toList()
    }

    class Camera(
        val tilt: Double,
        val turn: Double,
        val scale: Double,
        private val pivot: PlanPoint,
        private val screen: PlanPoint
    ) {
        private val a = turn * PI / 180
        private val t = tilt * PI / 180

        fun project(x: Double, y: Double, z: Double): PlanPoint {
            val px = (x - pivot.x) * scale
            val py = (y - pivot.y) * scale
            val pz = z * scale
            val rx = px * cos(a) - py * sin(a)
            val ry = px * sin(a) + py * cos(a)
            // The focal length grows with the scale so the picture is the same at every pixel density.
            val focal = FOCAL * scale
            val k = focal / (focal - (ry * sin(t) + pz * cos(t)))
            return PlanPoint(screen.x + rx * k, screen.y + (ry * cos(t) - pz * sin(t)) * k)
        }

        /** +1 when a larger x is closer to the viewer, otherwise -1. */
        val nearX get() = if (sin(a) >= 0) 1.0 else -1.0
        val nearY get() = if (cos(a) >= 0) 1.0 else -1.0

        private companion object {
            const val FOCAL = 1500.0
        }
    }

    /** Back-to-front order for rectangles that do not overlap on the plan. */
    fun paintOrder(rects: List<PlanRect>, camera: Camera): List<Int> {
        fun side(aMin: Double, aMax: Double, bMin: Double, bMax: Double, near: Double): Int = when {
            aMax <= bMin + 0.01 -> if (near > 0) -1 else 1
            aMin >= bMax - 0.01 -> if (near > 0) 1 else -1
            else -> 0
        }
        fun isBehind(a: PlanRect, b: PlanRect): Boolean {
            val x = side(a.x, a.maxX, b.x, b.maxX, camera.nearX)
            val y = side(a.y, a.maxY, b.y, b.maxY, camera.nearY)
            return (x < 0 && y <= 0) || (y < 0 && x <= 0)
        }
        fun depth(r: PlanRect) = r.midX * camera.nearX + r.midY * camera.nearY
        val rest = rects.indices.toMutableList()
        val order = mutableListOf<Int>()
        while (rest.isNotEmpty()) {
            val free = rest.filter { i -> rest.none { it != i && isBehind(rects[it], rects[i]) } }
            val next = free.ifEmpty { rest }.minBy { depth(rects[it]) }
            order += next
            rest.remove(next)
        }
        return order
    }

    /** Ease-out with a small overshoot, the "settling block" feel of the model. */
    fun settle(t: Double, overshoot: Double = 1.1): Double {
        val p = t.coerceIn(0.0, 1.0) - 1
        return 1 + (overshoot + 1) * p * p * p + overshoot * p * p
    }
}
