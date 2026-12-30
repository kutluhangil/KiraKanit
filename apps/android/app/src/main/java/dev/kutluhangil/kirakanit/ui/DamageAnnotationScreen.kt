package dev.kutluhangil.kirakanit.ui

import android.graphics.BitmapFactory
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectDragGestures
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
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Slider
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.unit.dp
import dev.kutluhangil.kirakanit.core.designsystem.KiraKanitSpacing
import dev.kutluhangil.kirakanit.core.designsystem.LocalKiraKanitColors
import dev.kutluhangil.kirakanit.core.integrity.DamageSeverity
import dev.kutluhangil.kirakanit.core.integrity.NormalizedCircle
import java.io.File

@Composable
fun DamageAnnotationScreen(
    mediaFile: File? = null,
    onCancel: () -> Unit,
    onSave: (NormalizedCircle, DamageSeverity, String) -> Unit
) {
    var circle by remember { mutableStateOf(NormalizedCircle(0.5, 0.5, 0.14)) }
    var severity by remember { mutableStateOf(DamageSeverity.SCRATCH) }
    var note by remember { mutableStateOf("") }
    val ext = LocalKiraKanitColors.current
    val bitmap = remember(mediaFile?.absolutePath) {
        mediaFile?.takeIf { it.exists() }?.let { runCatching { BitmapFactory.decodeFile(it.absolutePath) }.getOrNull() }
    }

    Surface(color = MaterialTheme.colorScheme.background, modifier = Modifier.fillMaxSize()) {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .verticalScroll(rememberScrollState())
                .padding(KiraKanitSpacing.xl),
            verticalArrangement = Arrangement.spacedBy(KiraKanitSpacing.md)
        ) {
            Text("Hasar İşaretle", style = MaterialTheme.typography.headlineSmall)
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .aspectRatio(4f / 3f)
                    .clip(RoundedCornerShape(20.dp))
                    .background(ext.surfaceSubtle)
                    .pointerInput(Unit) {
                        detectDragGestures { change, _ ->
                            val nx = (change.position.x / size.width.coerceAtLeast(1)).toDouble()
                            val ny = (change.position.y / size.height.coerceAtLeast(1)).toDouble()
                            circle = NormalizedCircle(nx, ny, circle.clampedRadius)
                        }
                    }
            ) {
                if (bitmap != null) {
                    Image(
                        bitmap = bitmap.asImageBitmap(),
                        contentDescription = "Hasar işaretlenecek oda fotoğrafı",
                        contentScale = ContentScale.Crop,
                        modifier = Modifier.fillMaxSize()
                    )
                }
                Canvas(modifier = Modifier.fillMaxSize()) {
                    val (cx, cy, r) = circle.project(size.width.toDouble(), size.height.toDouble())
                    drawCircle(
                        color = ext.pendingDot.copy(alpha = 0.18f),
                        radius = r.toFloat(),
                        center = Offset(cx.toFloat(), cy.toFloat())
                    )
                    drawCircle(
                        color = ext.pendingDot,
                        radius = r.toFloat(),
                        center = Offset(cx.toFloat(), cy.toFloat()),
                        style = Stroke(width = 6f)
                    )
                }
            }

            Slider(
                value = circle.clampedRadius.toFloat(),
                onValueChange = { circle = NormalizedCircle(circle.clampedCenterX, circle.clampedCenterY, it.toDouble()) },
                valueRange = 0.05f..0.35f
            )

            Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                DamageSeverity.entries.forEach { level ->
                    val selected = severity == level
                    Box(
                        modifier = Modifier
                            .clip(RoundedCornerShape(999.dp))
                            .background(if (selected) ext.pendingDot else ext.surfaceSubtle)
                            .clickable { severity = level }
                            .padding(horizontal = 10.dp, vertical = 8.dp)
                    ) {
                        Text(
                            text = level.labelTr,
                            color = if (selected) Color.White else MaterialTheme.colorScheme.onSurface,
                            style = MaterialTheme.typography.bodySmall
                        )
                    }
                }
            }

            OutlinedTextField(
                value = note,
                onValueChange = { note = it },
                label = { Text("Hasar açıklaması") },
                modifier = Modifier.fillMaxWidth()
            )

            Row(horizontalArrangement = Arrangement.spacedBy(12.dp), modifier = Modifier.fillMaxWidth()) {
                OutlinedButton(onClick = onCancel, modifier = Modifier.weight(1f)) { Text("Vazgeç") }
                Button(
                    onClick = { onSave(circle, severity, note.ifBlank { severity.labelTr }) },
                    modifier = Modifier.weight(1f)
                ) { Text("Kaydet") }
            }
        }
    }
}
