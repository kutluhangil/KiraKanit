package dev.kutluhangil.kirakanit.ui

import android.graphics.BitmapFactory
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.DocumentScanner
import androidx.compose.material.icons.rounded.PhotoCamera
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import dev.kutluhangil.kirakanit.R
import dev.kutluhangil.kirakanit.core.designsystem.KK
import dev.kutluhangil.kirakanit.core.integrity.MeterOcrParser
import dev.kutluhangil.kirakanit.data.DamageRecord
import dev.kutluhangil.kirakanit.data.InspectionReport
import dev.kutluhangil.kirakanit.data.MeterReading
import dev.kutluhangil.kirakanit.data.RoomRecord
import kotlinx.coroutines.launch
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlin.coroutines.resume

@Composable
fun DamagesAndMetersScreen(state: AppState, report: InspectionReport) {
    Page(stringResource(R.string.damages_and_meters_title), state::back) {
        FormSection(stringResource(R.string.meters_title), stringResource(R.string.meters_footer)) {
            report.meters.forEach { MeterRow(state, report, it) }
        }
        report.rooms.firstOrNull { it.isMetersArea }?.takeIf { !report.isLocked }?.let { room ->
            MaketButton(stringResource(R.string.action_capture_meters), { state.capture(room) }, icon = Icons.Rounded.PhotoCamera)
        }
        FormSection(
            stringResource(R.string.damages_title),
            if (report.allDamages.isEmpty()) stringResource(R.string.damages_empty) else null
        ) {
            report.rooms.forEach { room -> room.damages.forEach { DamageRow(state, report, room, it) } }
        }
    }
}

/** Damage carried over from move-in points at a photo of the move-in report. */
@Composable
private fun DamageRow(state: AppState, report: InspectionReport, room: RoomRecord, damage: DamageRecord) {
    val repository = state.container.repository
    val owner = if (room.media.any { it.id == damage.mediaId }) room
    else repository.pairedMoveIn(report)?.rooms?.firstOrNull { it.name == room.name }
    FormRow {
        MediaPicture(
            repository, owner?.media?.firstOrNull { it.id == damage.mediaId }, owner,
            Modifier.size(76.dp, 57.dp).clip(ChipShape), maxPixels = 260
        )
        Column(Modifier.weight(1f)) {
            Text(damage.note, style = KK.type.headline)
            Muted(stringResource(R.string.damage_row, roomLabel(room.name), stringResource(damage.severity.label)))
        }
        if (damage.existedAtMoveIn) Badge(stringResource(R.string.compare_known), true)
    }
}

@Composable
private fun MeterRow(state: AppState, report: InspectionReport, meter: MeterReading) {
    val context = androidx.compose.ui.platform.LocalContext.current
    val scope = rememberCoroutineScope()
    val repository = state.container.repository
    var isReading by remember { mutableStateOf(false) }
    var message by remember { mutableStateOf<Int?>(null) }
    // The fields keep what is typed; the report stores a trimmed copy on every change.
    var value by remember(report.id) { mutableStateOf(meter.value) }
    var subscriber by remember(report.id) { mutableStateOf(meter.subscriberNo) }

    fun save(isConfirmed: Boolean, mediaId: String? = null) {
        repository.updateMeter(report.id, meter.kind, value, isConfirmed, subscriber, mediaId)
    }

    /** Keeps the photo in the meters area as evidence, then suggests the number it shows. Returns what to tell the person. */
    suspend fun readMeter(bytes: ByteArray?): Int {
        if (bytes == null) return R.string.error_photo_load
        val room = report.rooms.firstOrNull { it.isMetersArea }
        if (room != null) {
            val (updated, media) = repository.addCapturedMedia(report.id, room.id, "wide", bytes) ?: return R.string.error_photo_save
            state.enqueueUpload(updated, media)
            save(meter.ocrConfirmed, media.id)
        }
        value = recognizeMeter(bytes) ?: return R.string.meter_not_read
        save(isConfirmed = false)
        return R.string.meter_check
    }

    val pick = rememberLauncherForActivityResult(ActivityResultContracts.PickVisualMedia()) { uri ->
        if (uri == null) return@rememberLauncherForActivityResult
        isReading = true
        message = null
        scope.launch {
            message = readMeter(context.readJpeg(uri))
            isReading = false
        }
    }

    FormRow {
        Icon(meter.kind.icon, null, tint = KK.colors.action)
        Text(stringResource(meter.kind.label), style = KK.type.headline)
    }
    FormField(
        stringResource(R.string.meter_value, stringResource(meter.kind.label), meter.kind.unit), value,
        {
            value = it
            save(isConfirmed = true)
        },
        enabled = !report.isLocked, keyboard = KeyboardOptions(keyboardType = KeyboardType.Decimal)
    )
    FormField(
        stringResource(R.string.field_subscriber), subscriber,
        {
            subscriber = it
            save(meter.ocrConfirmed)
        },
        enabled = !report.isLocked,
        keyboard = KeyboardOptions(capitalization = KeyboardCapitalization.Characters, autoCorrectEnabled = false)
    )
    if (report.isLocked) return
    FormBlock {
        MaketButton(
            stringResource(if (isReading) R.string.meter_reading else R.string.action_read_meter),
            { pick.launch(PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly)) },
            tone = ButtonTone.QUIET, icon = Icons.Rounded.DocumentScanner, enabled = !isReading, isWorking = isReading
        )
        message?.let { Text(stringResource(it), color = KK.colors.pendingText, style = KK.type.caption) }
    }
}

private suspend fun recognizeMeter(jpeg: ByteArray): String? {
    val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
    BitmapFactory.decodeByteArray(jpeg, 0, jpeg.size, bounds)
    val options = BitmapFactory.Options().apply { inSampleSize = (maxOf(bounds.outWidth, bounds.outHeight) / 2000).coerceAtLeast(1) }
    val bitmap = BitmapFactory.decodeByteArray(jpeg, 0, jpeg.size, options) ?: return null
    val rotation = runCatching { android.media.ExifInterface(jpeg.inputStream()) }.getOrNull()
        ?.getAttributeInt(android.media.ExifInterface.TAG_ORIENTATION, 1)
    val degrees = when (rotation) {
        android.media.ExifInterface.ORIENTATION_ROTATE_90 -> 90
        android.media.ExifInterface.ORIENTATION_ROTATE_180 -> 180
        android.media.ExifInterface.ORIENTATION_ROTATE_270 -> 270
        else -> 0
    }
    val recognizer = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
    return suspendCancellableCoroutine { next ->
        recognizer.process(InputImage.fromBitmap(bitmap, degrees))
            .addOnSuccessListener { text -> next.resume(MeterOcrParser.extractReading(text.textBlocks.flatMap { it.lines }.map { it.text })) }
            .addOnFailureListener { next.resume(null) }
            .addOnCompleteListener { recognizer.close() }
    }
}
