package dev.kutluhangil.kirakanit.ui

import android.graphics.BitmapFactory
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Button
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.unit.dp
import dev.kutluhangil.kirakanit.core.designsystem.KiraKanitSpacing
import dev.kutluhangil.kirakanit.core.designsystem.LocalKiraKanitColors
import dev.kutluhangil.kirakanit.core.integrity.CaptureStep
import dev.kutluhangil.kirakanit.data.MediaRecord
import dev.kutluhangil.kirakanit.data.RoomRecord
import java.io.File

@Composable
fun RoomDetailScreen(
    room: RoomRecord,
    isLocked: Boolean,
    mediaDir: File,
    onClose: () -> Unit,
    onStartCapture: () -> Unit,
    onAnnotateMedia: (MediaRecord) -> Unit,
    onDeleteMedia: (String) -> Unit,
    onDeleteDamage: (String) -> Unit
) {
    val ext = LocalKiraKanitColors.current

    Surface(color = MaterialTheme.colorScheme.background, modifier = Modifier.fillMaxSize()) {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .verticalScroll(rememberScrollState())
                .padding(KiraKanitSpacing.xl),
            verticalArrangement = Arrangement.spacedBy(KiraKanitSpacing.md)
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Column {
                    Text(room.name, style = MaterialTheme.typography.headlineSmall)
                    Text("${room.photoCount} medya · ${room.noteCount} hasar notu", style = MaterialTheme.typography.bodySmall, color = ext.muted)
                }
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    if (!isLocked) {
                        Button(onClick = onStartCapture) { Text("Çek") }
                    }
                    OutlinedButton(onClick = onClose) { Text("Kapat") }
                }
            }

            if (room.media.isEmpty()) {
                Surface(color = MaterialTheme.colorScheme.surface, shape = RoundedCornerShape(18.dp)) {
                    Column(
                        modifier = Modifier.fillMaxWidth().padding(20.dp),
                        horizontalAlignment = Alignment.CenterHorizontally,
                        verticalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        Text("Bu odada henüz çekim yapılmadı.", color = ext.muted)
                        if (!isLocked) {
                            Button(onClick = onStartCapture) { Text("Rehberli Çekimi Başlat") }
                        }
                    }
                }
            } else {
                Text("Fotoğraf ve Videolar (hasar için dokunun)", style = MaterialTheme.typography.titleMedium)
                room.media.chunked(2).forEach { pair ->
                    Row(horizontalArrangement = Arrangement.spacedBy(10.dp), modifier = Modifier.fillMaxWidth()) {
                        pair.forEach { media ->
                            val circles = room.damages.filter { it.mediaId == media.id }.map { it.circle }
                            val bmp = remember(media.id) {
                                File(mediaDir, "${media.id}.jpg").takeIf { it.exists() }
                                    ?.let { runCatching { BitmapFactory.decodeFile(it.absolutePath) }.getOrNull() }
                            }
                            Surface(
                                color = MaterialTheme.colorScheme.surface,
                                shape = RoundedCornerShape(16.dp),
                                modifier = Modifier.weight(1f)
                            ) {
                                Column(modifier = Modifier.padding(8.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                                    Box(
                                        modifier = Modifier
                                            .fillMaxWidth()
                                            .aspectRatio(4f / 3f)
                                            .clip(RoundedCornerShape(12.dp))
                                            .background(ext.surfaceSubtle)
                                            .clickable(enabled = !isLocked) { onAnnotateMedia(media) },
                                        contentAlignment = Alignment.Center
                                    ) {
                                        if (bmp != null) {
                                            Image(
                                                bitmap = bmp.asImageBitmap(),
                                                contentDescription = media.stepKey,
                                                contentScale = ContentScale.Crop,
                                                modifier = Modifier.fillMaxSize()
                                            )
                                        } else {
                                            Text(
                                                CaptureStep.standardSteps.firstOrNull { it.key == media.stepKey }?.titleTr ?: media.stepKey,
                                                style = MaterialTheme.typography.bodySmall,
                                                color = ext.muted
                                            )
                                        }
                                        if (circles.isNotEmpty()) {
                                            Canvas(modifier = Modifier.fillMaxSize()) {
                                                circles.forEach { c ->
                                                    val (cx, cy, r) = c.project(size.width.toDouble(), size.height.toDouble())
                                                    drawCircle(
                                                        color = ext.pendingDot.copy(alpha = 0.20f),
                                                        radius = r.toFloat(),
                                                        center = Offset(cx.toFloat(), cy.toFloat())
                                                    )
                                                    drawCircle(
                                                        color = ext.pendingDot,
                                                        radius = r.toFloat(),
                                                        center = Offset(cx.toFloat(), cy.toFloat()),
                                                        style = Stroke(width = 4f)
                                                    )
                                                }
                                            }
                                        }
                                    }
                                    Row(
                                        modifier = Modifier.fillMaxWidth(),
                                        horizontalArrangement = Arrangement.SpaceBetween,
                                        verticalAlignment = Alignment.CenterVertically
                                    ) {
                                        Column {
                                            Text(
                                                CaptureStep.standardSteps.firstOrNull { it.key == media.stepKey }?.titleTr ?: media.stepKey,
                                                style = MaterialTheme.typography.labelMedium
                                            )
                                            Text("#${media.sha256.take(8)}", style = MaterialTheme.typography.bodySmall, color = ext.muted)
                                        }
                                        if (!isLocked) {
                                            TextButton(onClick = { onDeleteMedia(media.id) }) { Text("Sil") }
                                        }
                                    }
                                }
                            }
                        }
                        if (pair.size == 1) Box(modifier = Modifier.weight(1f))
                    }
                }
            }

            Text("Oda Hasar Notları", style = MaterialTheme.typography.titleMedium)
            if (room.damages.isEmpty()) {
                Text("Bu odada kayıtlı hasar notu yok.", style = MaterialTheme.typography.bodySmall, color = ext.muted)
            } else {
                room.damages.forEach { dmg ->
                    Surface(color = MaterialTheme.colorScheme.surface, shape = RoundedCornerShape(16.dp)) {
                        Row(
                            modifier = Modifier.fillMaxWidth().padding(12.dp),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Column(modifier = Modifier.weight(1f)) {
                                Text(dmg.note, style = MaterialTheme.typography.bodyMedium)
                                Text(
                                    "${dmg.severity.labelTr}${if (dmg.existedAtMoveIn) " · Girişte vardı" else ""}",
                                    style = MaterialTheme.typography.bodySmall,
                                    color = ext.pendingText
                                )
                            }
                            if (!isLocked) {
                                TextButton(onClick = { onDeleteDamage(dmg.id) }) { Text("Sil") }
                            }
                        }
                    }
                }
            }
        }
    }
}
