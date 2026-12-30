package dev.kutluhangil.kirakanit.ui

import android.content.Intent
import android.net.Uri
import android.provider.MediaStore
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Button
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import androidx.core.content.FileProvider
import dev.kutluhangil.kirakanit.core.designsystem.KiraKanitSpacing
import dev.kutluhangil.kirakanit.core.integrity.CaptureStep
import dev.kutluhangil.kirakanit.core.integrity.PartyRole
import dev.kutluhangil.kirakanit.data.MediaRecord
import dev.kutluhangil.kirakanit.data.PartyMember
import dev.kutluhangil.kirakanit.data.RoomRecord
import java.io.File
import java.util.UUID

@Composable
fun PropertyFormScreen(
    onCancel: () -> Unit,
    onCreate: (label: String, address: String, city: String, floorUnit: String, keyCount: Int, parties: List<PartyMember>) -> Unit
) {
    var label by remember { mutableStateOf("") }
    var city by remember { mutableStateOf("İstanbul") }
    var address by remember { mutableStateOf("") }
    var floorUnit by remember { mutableStateOf("") }
    var tenantName by remember { mutableStateOf("") }
    var landlordName by remember { mutableStateOf("") }

    Surface(color = MaterialTheme.colorScheme.background, modifier = Modifier.fillMaxSize()) {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .verticalScroll(rememberScrollState())
                .padding(KiraKanitSpacing.xl),
            verticalArrangement = Arrangement.spacedBy(KiraKanitSpacing.sm)
        ) {
            Text("Yeni Giriş Tutanağı", style = MaterialTheme.typography.headlineSmall)
            OutlinedTextField(value = label, onValueChange = { label = it }, label = { Text("Mülk adı") }, modifier = Modifier.fillMaxWidth())
            OutlinedTextField(value = city, onValueChange = { city = it }, label = { Text("İl") }, modifier = Modifier.fillMaxWidth())
            OutlinedTextField(value = address, onValueChange = { address = it }, label = { Text("Açık adres") }, modifier = Modifier.fillMaxWidth())
            OutlinedTextField(value = floorUnit, onValueChange = { floorUnit = it }, label = { Text("Kat / Daire") }, modifier = Modifier.fillMaxWidth())
            OutlinedTextField(value = tenantName, onValueChange = { tenantName = it }, label = { Text("Kiracı adı soyadı") }, modifier = Modifier.fillMaxWidth())
            OutlinedTextField(value = landlordName, onValueChange = { landlordName = it }, label = { Text("Ev sahibi adı soyadı") }, modifier = Modifier.fillMaxWidth())
            Spacer(Modifier.height(8.dp))
            Row(horizontalArrangement = Arrangement.spacedBy(12.dp), modifier = Modifier.fillMaxWidth()) {
                OutlinedButton(onClick = onCancel, modifier = Modifier.weight(1f)) { Text("Vazgeç") }
                Button(
                    enabled = label.isNotBlank(),
                    onClick = {
                        val parties = buildList {
                            if (tenantName.isNotBlank()) add(PartyMember(UUID.randomUUID().toString(), tenantName.trim(), PartyRole.TENANT))
                            if (landlordName.isNotBlank()) add(PartyMember(UUID.randomUUID().toString(), landlordName.trim(), PartyRole.LANDLORD))
                        }
                        onCreate(label, address, city, floorUnit, 2, parties)
                    },
                    modifier = Modifier.weight(1f)
                ) { Text("Oluştur") }
            }
        }
    }
}

@Composable
fun GuidedCaptureScreen(
    room: RoomRecord,
    tabletopMode: Boolean,
    onClose: () -> Unit,
    onCaptureStep: (stepKey: String, rawBytes: ByteArray, kind: String) -> Unit,
    onAnnotateLastPhoto: (MediaRecord) -> Unit = {}
) {
    val context = LocalContext.current
    val steps = CaptureStep.standardSteps
    var stepIndex by remember { mutableIntStateOf(0) }
    val step = steps[stepIndex.coerceIn(0, steps.lastIndex)]
    var pendingPhotoFile by remember { mutableStateOf<File?>(null) }
    var pendingVideoFile by remember { mutableStateOf<File?>(null) }

    val cameraLauncher = rememberLauncherForActivityResult(ActivityResultContracts.TakePicture()) { success ->
        val file = pendingPhotoFile
        if (success && file != null && file.exists()) {
            val bytes = file.readBytes()
            if (bytes.isNotEmpty()) {
                onCaptureStep(step.key, bytes, "photo")
                if (stepIndex < steps.lastIndex) stepIndex += 1
            }
            file.delete()
        }
    }

    val videoLauncher = rememberLauncherForActivityResult(ActivityResultContracts.StartActivityForResult()) { result ->
        val file = pendingVideoFile
        if (result.resultCode == android.app.Activity.RESULT_OK && file != null && file.exists()) {
            val bytes = file.readBytes()
            if (bytes.isNotEmpty()) {
                onCaptureStep(step.key, bytes, "video")
                if (stepIndex < steps.lastIndex) stepIndex += 1
            }
            file.delete()
        }
    }

    val galleryLauncher = rememberLauncherForActivityResult(ActivityResultContracts.PickVisualMedia()) { uri: Uri? ->
        if (uri != null) {
            context.contentResolver.openInputStream(uri)?.use { stream ->
                val bytes = stream.readBytes()
                if (bytes.isNotEmpty()) {
                    onCaptureStep(step.key, bytes, "photo")
                    if (stepIndex < steps.lastIndex) stepIndex += 1
                }
            }
        }
    }

    Column(
        modifier = Modifier
            .fillMaxSize()
            .background(Color(0xFF0B121D))
    ) {
        // Upper viewfinder pane (fits Fold tabletop top half)
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .weight(if (tabletopMode) 0.52f else 0.65f)
                .padding(KiraKanitSpacing.lg),
            contentAlignment = Alignment.Center
        ) {
            Row(
                modifier = Modifier
                    .align(Alignment.TopStart)
                    .fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                OutlinedButton(onClick = onClose) { Text("Kapat", color = Color.White) }
                Surface(
                    color = Color.White.copy(alpha = 0.16f),
                    shape = RoundedCornerShape(999.dp)
                ) {
                    Text(
                        text = "${room.name} · ${stepIndex + 1}/${steps.size} · ${step.titleTr}",
                        color = Color.White,
                        style = MaterialTheme.typography.labelLarge,
                        modifier = Modifier.padding(horizontal = 14.dp, vertical = 8.dp)
                    )
                }
            }

            Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text(step.titleTr, style = MaterialTheme.typography.headlineSmall, color = Color.White)
                Text(step.guidanceTr, style = MaterialTheme.typography.bodyMedium, color = Color.White.copy(alpha = 0.8f))
            }
        }

        // Lower controls & captured filmstrip pane (Fold tabletop bottom half)
        Surface(
            color = MaterialTheme.colorScheme.surface,
            shape = RoundedCornerShape(topStart = 28.dp, topEnd = 28.dp),
            modifier = Modifier
                .fillMaxWidth()
                .weight(if (tabletopMode) 0.48f else 0.35f)
        ) {
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(KiraKanitSpacing.lg),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                Row(
                    modifier = Modifier.horizontalScroll(rememberScrollState()),
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    steps.forEachIndexed { idx, s ->
                        val active = idx == stepIndex
                        Box(
                            modifier = Modifier
                                .clip(RoundedCornerShape(999.dp))
                                .background(
                                    if (active) MaterialTheme.colorScheme.primary
                                    else MaterialTheme.colorScheme.surfaceVariant
                                )
                                .clickable { stepIndex = idx }
                                .padding(horizontal = 12.dp, vertical = 8.dp)
                        ) {
                            Text(
                                text = s.titleTr,
                                color = if (active) Color.White else MaterialTheme.colorScheme.onSurface,
                                style = MaterialTheme.typography.labelLarge
                            )
                        }
                    }
                }

                Text(
                    text = "Çekilenler: ${room.media.size} medya (video en fazla 60 sn)",
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )

                Row(horizontalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.fillMaxWidth()) {
                    Button(
                        onClick = {
                            runCatching {
                                val tmp = File(context.cacheDir, "capture_${System.currentTimeMillis()}.jpg")
                                pendingPhotoFile = tmp
                                val uri = FileProvider.getUriForFile(context, "${context.packageName}.fileprovider", tmp)
                                cameraLauncher.launch(uri)
                            }.onFailure {
                                val fallback = "android-capture-${room.id}-${step.key}-${System.currentTimeMillis()}".toByteArray(Charsets.UTF_8)
                                onCaptureStep(step.key, fallback, "photo")
                                if (stepIndex < steps.lastIndex) stepIndex += 1
                            }
                        },
                        modifier = Modifier.weight(1f)
                    ) {
                        Text("Foto")
                    }
                    OutlinedButton(
                        onClick = {
                            runCatching {
                                val tmp = File(context.cacheDir, "video_${System.currentTimeMillis()}.mp4")
                                pendingVideoFile = tmp
                                val uri = FileProvider.getUriForFile(context, "${context.packageName}.fileprovider", tmp)
                                val intent = Intent(MediaStore.ACTION_VIDEO_CAPTURE).apply {
                                    putExtra(MediaStore.EXTRA_OUTPUT, uri)
                                    putExtra(MediaStore.EXTRA_DURATION_LIMIT, 60) // A4: video <= 60 sn
                                    putExtra(MediaStore.EXTRA_VIDEO_QUALITY, 0)
                                    addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
                                }
                                videoLauncher.launch(intent)
                            }
                        },
                        modifier = Modifier.weight(1f)
                    ) {
                        Text("Video")
                    }
                    OutlinedButton(
                        onClick = {
                            galleryLauncher.launch(PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly))
                        },
                        modifier = Modifier.weight(1f)
                    ) {
                        Text("Arşiv")
                    }
                    val lastMedia = room.media.lastOrNull()
                    if (lastMedia != null) {
                        OutlinedButton(onClick = { onAnnotateLastPhoto(lastMedia) }) {
                            Text("Hasar")
                        }
                    }
                }
            }
        }
    }
}
