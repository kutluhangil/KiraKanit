package dev.kutluhangil.kirakanit.ui

import android.graphics.Bitmap
import android.graphics.ImageDecoder
import android.util.LruCache
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Videocam
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.produceState
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import dev.kutluhangil.kirakanit.R
import dev.kutluhangil.kirakanit.core.designsystem.KK
import dev.kutluhangil.kirakanit.core.designsystem.KiraKanitColors
import dev.kutluhangil.kirakanit.core.designsystem.RoomCornerState
import dev.kutluhangil.kirakanit.core.designsystem.drawRoomCorner
import dev.kutluhangil.kirakanit.core.integrity.NormalizedCircle
import dev.kutluhangil.kirakanit.data.MediaRecord
import dev.kutluhangil.kirakanit.data.ReportRepository
import dev.kutluhangil.kirakanit.data.RoomRecord
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.io.File

/** Small decoded photos, so grids scroll without reading full camera files again. */
object Photos {
    private val cache = object : LruCache<String, Bitmap>(48 * 1024 * 1024) {
        override fun sizeOf(key: String, value: Bitmap) = value.byteCount
    }

    fun cached(file: File, maxPixels: Int): Bitmap? = cache["${file.name}-$maxPixels"]

    /** Upright (EXIF applied) and never larger than about twice [maxPixels]. */
    fun decode(file: File, maxPixels: Int): Bitmap? = runCatching {
        ImageDecoder.decodeBitmap(ImageDecoder.createSource(file)) { decoder, info, _ ->
            decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
            decoder.setTargetSampleSize((maxOf(info.size.width, info.size.height) / maxPixels).coerceAtLeast(1))
        }
    }.getOrNull()

    suspend fun load(file: File, maxPixels: Int): Bitmap? = cached(file, maxPixels) ?: withContext(Dispatchers.IO) {
        decode(file, maxPixels)?.also { cache.put("${file.name}-$maxPixels", it) }
    }
}

@Composable
fun rememberPhoto(file: File?, maxPixels: Int): Bitmap? {
    val photo by produceState(file?.let { Photos.cached(it, maxPixels) }, file, maxPixels) {
        value = file?.let { Photos.load(it, maxPixels) }
    }
    return photo
}

/** The viewing angle of a sample photo follows the capture step. */
fun sampleCorner(room: RoomRecord, media: MediaRecord): RoomCornerState {
    val isMoveOut = media.id.startsWith(ReportRepository.DEMO_MOVE_OUT_MEDIA)
    return RoomCornerState(
        roomName = room.name,
        time = if (isMoveOut) 1f else 0f,
        newDamageCount = if (isMoveOut) room.damages.count { !it.existedAtMoveIn } else 0,
        knownDamageCount = room.damages.count { it.existedAtMoveIn },
        keepsFurniture = false,
        turn = when (media.stepKey) {
            "walls" -> 24.0
            "floor" -> 52.0
            "ceiling" -> 34.0
            "doors_windows" -> 66.0
            "appliances" -> 16.0
            else -> 42.0
        }
    )
}

/** Stands in for a photograph in the sample report. */
fun DrawScope.drawSamplePhoto(room: RoomRecord, media: MediaRecord, colors: KiraKanitColors) {
    drawRect(colors.primaryContainer)
    drawRoomCorner(sampleCorner(room, media), colors, zoom = 1.25)
}

@Composable
fun SamplePhoto(room: RoomRecord, media: MediaRecord, modifier: Modifier = Modifier) {
    val colors = KK.colors
    Canvas(modifier.clipToBounds()) { drawSamplePhoto(room, media, colors) }
}

fun DrawScope.drawDamageCircle(circle: NormalizedCircle, color: Color, strokeWidth: Float) {
    val (x, y, radius) = circle.project(size.width.toDouble(), size.height.toDouble())
    val center = Offset(x.toFloat(), y.toFloat())
    drawCircle(color, radius.toFloat(), center, alpha = 0.18f)
    drawCircle(color, radius.toFloat(), center, style = Stroke(strokeWidth))
}

/** A stored photo with its damage circles. Sample reports have no files, so they show the model room instead. */
@Composable
fun MediaPicture(
    repository: ReportRepository,
    media: MediaRecord?,
    room: RoomRecord?,
    modifier: Modifier = Modifier,
    emptyText: String = "",
    maxPixels: Int = 600,
    extraCircle: NormalizedCircle? = null
) {
    Box(modifier.background(KK.colors.surfaceSubtle).clipToBounds(), contentAlignment = Alignment.Center) {
        val file = media?.let(repository::mediaFileFor)
        when {
            media == null -> Text(emptyText, Modifier.padding(16.dp), color = KK.colors.muted, style = KK.type.caption, textAlign = TextAlign.Center)
            media.kind == "video" -> Icon(Icons.Rounded.Videocam, null, Modifier.size(40.dp), tint = KK.colors.muted)
            file != null -> rememberPhoto(file, maxPixels)?.let {
                Image(it.asImageBitmap(), null, Modifier.fillMaxSize(), contentScale = ContentScale.Crop)
            }
            media.id.startsWith("demo-") && room != null -> SamplePhoto(room, media, Modifier.fillMaxSize())
            else -> Text(
                stringResource(R.string.photo_missing), Modifier.padding(16.dp),
                color = KK.colors.pendingText, style = KK.type.caption, textAlign = TextAlign.Center
            )
        }
        val circles = if (media == null) emptyList() else room?.damages.orEmpty().filter { it.mediaId == media.id }.map { it.circle }
        val color = KK.colors.action
        Canvas(Modifier.fillMaxSize()) {
            circles.forEach { drawDamageCircle(it, color, 3.dp.toPx()) }
            extraCircle?.let { drawDamageCircle(it, color, 4.dp.toPx()) }
        }
    }
}
