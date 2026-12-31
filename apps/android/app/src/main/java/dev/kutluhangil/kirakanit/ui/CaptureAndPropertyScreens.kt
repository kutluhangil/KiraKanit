package dev.kutluhangil.kirakanit.ui

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.BitmapFactory
import android.net.Uri
import android.provider.MediaStore
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageCapture
import androidx.camera.core.ImageCaptureException
import androidx.camera.core.Preview
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.camera.view.PreviewView
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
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
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import androidx.compose.ui.viewinterop.AndroidView
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import androidx.lifecycle.compose.LocalLifecycleOwner
import dev.kutluhangil.kirakanit.core.designsystem.KiraKanitSpacing
import dev.kutluhangil.kirakanit.core.integrity.CaptureStep
import dev.kutluhangil.kirakanit.core.integrity.PartyRole
import dev.kutluhangil.kirakanit.data.ApartmentType
import dev.kutluhangil.kirakanit.data.DepositInfo
import dev.kutluhangil.kirakanit.data.InspectionReport
import dev.kutluhangil.kirakanit.data.KeyInventory
import dev.kutluhangil.kirakanit.data.MediaRecord
import dev.kutluhangil.kirakanit.data.PaintCondition
import dev.kutluhangil.kirakanit.data.PartyMember
import dev.kutluhangil.kirakanit.data.RoomRecord
import dev.kutluhangil.kirakanit.data.SystemChecklist
import dev.kutluhangil.kirakanit.data.TurkeyHandoverDetails
import java.io.File
import java.util.UUID

@Composable
fun PropertyFormScreen(
    onCancel: () -> Unit,
    onCreate: (
        label: String,
        address: String,
        city: String,
        floorUnit: String,
        keyCount: Int,
        parties: List<PartyMember>,
        fixtures: List<String>,
        turkeyDetails: TurkeyHandoverDetails
    ) -> Unit
) {
    var label by remember { mutableStateOf("") }
    var city by remember { mutableStateOf("İstanbul") }
    var address by remember { mutableStateOf("") }
    var floorUnit by remember { mutableStateOf("") }

    // Turkey specifics
    var apartmentType by remember { mutableStateOf(ApartmentType.TWO_PLUS_ONE) }
    var furnished by remember { mutableStateOf(false) }
    var paintCondition by remember { mutableStateOf(PaintCondition.CLEAN_MINOR_WEAR) }
    var paintNote by remember { mutableStateOf("") }

    var doorKeys by remember { mutableIntStateOf(2) }
    var lockChanged by remember { mutableStateOf(false) }
    var buildingTags by remember { mutableIntStateOf(2) }
    var garageRemotes by remember { mutableIntStateOf(0) }
    var mailboxKeys by remember { mutableIntStateOf(1) }
    var siteCards by remember { mutableIntStateOf(0) }

    var depositAmount by remember { mutableStateOf("") }
    var depositCurrency by remember { mutableStateOf("TL") }
    var depositMethod by remember { mutableStateOf("IBAN / Havale") }
    var duesCleared by remember { mutableStateOf(true) }
    var duesNote by remember { mutableStateOf("") }

    var combiStatus by remember { mutableStateOf("Çalışıyor") }
    var dampnessStatus by remember { mutableStateOf("Rutubet / küf yok") }
    var windowsStatus by remember { mutableStateOf("Pimapen ve kilitler sağlam") }
    var plumbingStatus by remember { mutableStateOf("Musluk / sifon kaçağı yok") }

    var tenantName by remember { mutableStateOf("") }
    var tenantEmail by remember { mutableStateOf("") }
    var landlordName by remember { mutableStateOf("") }
    var landlordEmail by remember { mutableStateOf("") }
    var agentName by remember { mutableStateOf("") }
    var fixtureDraft by remember { mutableStateOf("") }
    var fixtures by remember { mutableStateOf(InspectionReport.defaultFixtures(false)) }

    Surface(color = MaterialTheme.colorScheme.background, modifier = Modifier.fillMaxSize()) {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .verticalScroll(rememberScrollState())
                .padding(KiraKanitSpacing.xl),
            verticalArrangement = Arrangement.spacedBy(KiraKanitSpacing.sm)
        ) {
            Text("Yeni Giriş Tutanağı", style = MaterialTheme.typography.headlineSmall)

            Text("Daire Tipi", style = MaterialTheme.typography.titleSmall)
            Row(
                modifier = Modifier.horizontalScroll(rememberScrollState()),
                horizontalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                ApartmentType.entries.forEach { t ->
                    val selected = apartmentType == t
                    Box(
                        modifier = Modifier
                            .clip(RoundedCornerShape(999.dp))
                            .background(if (selected) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.surfaceVariant)
                            .clickable { apartmentType = t }
                            .padding(horizontal = 12.dp, vertical = 8.dp)
                    ) {
                        Text(t.labelTr, color = if (selected) Color.White else MaterialTheme.colorScheme.onSurface)
                    }
                }
            }

            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text("Eşyalı daire (hazır demirbaş listesi)", style = MaterialTheme.typography.bodyMedium)
                Switch(
                    checked = furnished,
                    onCheckedChange = {
                        furnished = it
                        fixtures = InspectionReport.defaultFixtures(it)
                    }
                )
            }

            OutlinedTextField(value = label, onValueChange = { label = it }, label = { Text("Mülk adı (ör. Kadıköy daire)") }, modifier = Modifier.fillMaxWidth())
            OutlinedTextField(value = city, onValueChange = { city = it }, label = { Text("İl") }, modifier = Modifier.fillMaxWidth())
            OutlinedTextField(value = address, onValueChange = { address = it }, label = { Text("Açık adres") }, modifier = Modifier.fillMaxWidth())
            OutlinedTextField(value = floorUnit, onValueChange = { floorUnit = it }, label = { Text("Kat / Daire") }, modifier = Modifier.fillMaxWidth())

            Text("Boya ve Badana Durumu (TBK md. 334)", style = MaterialTheme.typography.titleSmall)
            Row(
                modifier = Modifier.horizontalScroll(rememberScrollState()),
                horizontalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                PaintCondition.entries.forEach { cond ->
                    val selected = paintCondition == cond
                    Box(
                        modifier = Modifier
                            .clip(RoundedCornerShape(999.dp))
                            .background(if (selected) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.surfaceVariant)
                            .clickable { paintCondition = cond }
                            .padding(horizontal = 10.dp, vertical = 8.dp)
                    ) {
                        Text(cond.labelTr, color = if (selected) Color.White else MaterialTheme.colorScheme.onSurface, style = MaterialTheme.typography.bodySmall)
                    }
                }
            }
            OutlinedTextField(value = paintNote, onValueChange = { paintNote = it }, label = { Text("Boya rengi / not (isteğe bağlı)") }, modifier = Modifier.fillMaxWidth())

            Text("Anahtar, Kart ve Kumanda Envanteri", style = MaterialTheme.typography.titleSmall)
            CounterRow("Çelik kapı anahtarı", doorKeys) { doorKeys = it }
            CounterRow("Bina giriş tag / kart", buildingTags) { buildingTags = it }
            CounterRow("Otopark / garaj kumandası", garageRemotes) { garageRemotes = it }
            CounterRow("Posta kutusu / depo anahtarı", mailboxKeys) { mailboxKeys = it }
            CounterRow("Site giriş kartı", siteCards) { siteCards = it }
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text("Girişte kilit/göbek değiştirildi", style = MaterialTheme.typography.bodyMedium)
                Switch(checked = lockChanged, onCheckedChange = { lockChanged = it })
            }

            Text("Depozito (Güvence Bedeli) ve Aidat", style = MaterialTheme.typography.titleSmall)
            OutlinedTextField(value = depositAmount, onValueChange = { depositAmount = it }, label = { Text("Depozito tutarı (ör. 40.000)") }, modifier = Modifier.fillMaxWidth())
            Row(
                modifier = Modifier.horizontalScroll(rememberScrollState()),
                horizontalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                listOf("TL", "USD", "EUR", "Gram Altın").forEach { cur ->
                    val selected = depositCurrency == cur
                    Box(
                        modifier = Modifier
                            .clip(RoundedCornerShape(999.dp))
                            .background(if (selected) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.surfaceVariant)
                            .clickable { depositCurrency = cur }
                            .padding(horizontal = 10.dp, vertical = 6.dp)
                    ) {
                        Text(cur, color = if (selected) Color.White else MaterialTheme.colorScheme.onSurface, style = MaterialTheme.typography.bodySmall)
                    }
                }
            }
            OutlinedTextField(value = depositMethod, onValueChange = { depositMethod = it }, label = { Text("Ödeme yöntemi (IBAN / Elden / Vadeli)") }, modifier = Modifier.fillMaxWidth())
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text("Geçmiş dönem aidat/fatura borcu yok", style = MaterialTheme.typography.bodyMedium)
                Switch(checked = duesCleared, onCheckedChange = { duesCleared = it })
            }
            if (!duesCleared) {
                OutlinedTextField(value = duesNote, onValueChange = { duesNote = it }, label = { Text("Devredilen borç açıklaması") }, modifier = Modifier.fillMaxWidth())
            }

            Text("Kombi, Rutubet ve Tesisat Hızlı Kontrol", style = MaterialTheme.typography.titleSmall)
            OutlinedTextField(value = combiStatus, onValueChange = { combiStatus = it }, label = { Text("Kombi & petekler") }, modifier = Modifier.fillMaxWidth())
            OutlinedTextField(value = dampnessStatus, onValueChange = { dampnessStatus = it }, label = { Text("Nem / rutubet / küf") }, modifier = Modifier.fillMaxWidth())
            OutlinedTextField(value = windowsStatus, onValueChange = { windowsStatus = it }, label = { Text("Pimapen kol / fitil") }, modifier = Modifier.fillMaxWidth())
            OutlinedTextField(value = plumbingStatus, onValueChange = { plumbingStatus = it }, label = { Text("Duşakabin / tesisat") }, modifier = Modifier.fillMaxWidth())

            Text("Taraflar", style = MaterialTheme.typography.titleSmall)
            OutlinedTextField(value = tenantName, onValueChange = { tenantName = it }, label = { Text("Kiracı adı soyadı") }, modifier = Modifier.fillMaxWidth())
            OutlinedTextField(value = tenantEmail, onValueChange = { tenantEmail = it }, label = { Text("Kiracı e-posta (isteğe bağlı)") }, modifier = Modifier.fillMaxWidth())
            OutlinedTextField(value = landlordName, onValueChange = { landlordName = it }, label = { Text("Ev sahibi adı soyadı") }, modifier = Modifier.fillMaxWidth())
            OutlinedTextField(value = landlordEmail, onValueChange = { landlordEmail = it }, label = { Text("Ev sahibi e-posta (isteğe bağlı)") }, modifier = Modifier.fillMaxWidth())
            OutlinedTextField(value = agentName, onValueChange = { agentName = it }, label = { Text("Emlakçı adı (isteğe bağlı)") }, modifier = Modifier.fillMaxWidth())

            Text("Demirbaşlar (${fixtures.size})", style = MaterialTheme.typography.titleSmall)
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.fillMaxWidth()) {
                OutlinedTextField(value = fixtureDraft, onValueChange = { fixtureDraft = it }, label = { Text("Demirbaş ekle") }, modifier = Modifier.weight(1f))
                Button(
                    enabled = fixtureDraft.isNotBlank(),
                    onClick = {
                        fixtures = fixtures + fixtureDraft.trim()
                        fixtureDraft = ""
                    }
                ) { Text("Ekle") }
            }
            Text(fixtures.joinToString(" · "), style = MaterialTheme.typography.bodySmall)

            Spacer(Modifier.height(8.dp))
            Row(horizontalArrangement = Arrangement.spacedBy(12.dp), modifier = Modifier.fillMaxWidth()) {
                OutlinedButton(onClick = onCancel, modifier = Modifier.weight(1f)) { Text("Vazgeç") }
                Button(
                    enabled = label.isNotBlank(),
                    onClick = {
                        val parties = buildList {
                            if (tenantName.isNotBlank()) add(PartyMember(UUID.randomUUID().toString(), tenantName.trim(), PartyRole.TENANT, tenantEmail.trim()))
                            if (landlordName.isNotBlank()) add(PartyMember(UUID.randomUUID().toString(), landlordName.trim(), PartyRole.LANDLORD, landlordEmail.trim()))
                            if (agentName.isNotBlank()) add(PartyMember(UUID.randomUUID().toString(), agentName.trim(), PartyRole.AGENT))
                        }
                        val keys = KeyInventory(doorKeys, lockChanged, buildingTags, garageRemotes, mailboxKeys, siteCards)
                        val trDetails = TurkeyHandoverDetails(
                            apartmentType = apartmentType,
                            furnished = furnished,
                            paintCondition = paintCondition,
                            paintNote = paintNote.trim(),
                            keys = keys,
                            deposit = DepositInfo(depositAmount.trim(), depositCurrency, depositMethod.trim()),
                            duesCleared = duesCleared,
                            duesNote = duesNote.trim(),
                            systems = SystemChecklist(combiStatus.trim(), dampnessStatus.trim(), windowsStatus.trim(), plumbingStatus.trim())
                        )
                        onCreate(label, address, city, floorUnit, keys.totalCount, parties, fixtures, trDetails)
                    },
                    modifier = Modifier.weight(1f)
                ) { Text("Oluştur") }
            }
            Spacer(Modifier.height(24.dp))
        }
    }
}

@Composable
private fun CounterRow(label: String, count: Int, onChange: (Int) -> Unit) {
    Row(
        modifier = Modifier.fillMaxWidth(),
        horizontalArrangement = Arrangement.SpaceBetween,
        verticalAlignment = Alignment.CenterVertically
    ) {
        Text(label, style = MaterialTheme.typography.bodyMedium)
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.CenterVertically) {
            OutlinedButton(onClick = { if (count > 0) onChange(count - 1) }) { Text("-") }
            Text("$count", style = MaterialTheme.typography.titleMedium)
            OutlinedButton(onClick = { if (count < 15) onChange(count + 1) }) { Text("+") }
        }
    }
}

@Composable
fun GuidedCaptureScreen(
    room: RoomRecord,
    tabletopMode: Boolean,
    ghostFileForStep: (String) -> File? = { null },
    onClose: () -> Unit,
    onCaptureStep: (stepKey: String, rawBytes: ByteArray, kind: String) -> Unit,
    onAnnotateLastPhoto: (MediaRecord) -> Unit = {}
) {
    val context = LocalContext.current
    val lifecycleOwner = LocalLifecycleOwner.current
    val steps = CaptureStep.standardSteps
    var stepIndex by remember { mutableIntStateOf(0) }
    val step = steps[stepIndex.coerceIn(0, steps.lastIndex)]
    var pendingVideoFile by remember { mutableStateOf<File?>(null) }
    var showGhostOverlay by remember { mutableStateOf(true) }
    var hasCameraPermission by remember {
        mutableStateOf(
            ContextCompat.checkSelfPermission(context, Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED
        )
    }
    var imageCapture by remember { mutableStateOf<ImageCapture?>(null) }

    val permissionLauncher = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        hasCameraPermission = granted
    }
    LaunchedEffect(Unit) {
        if (!hasCameraPermission) {
            permissionLauncher.launch(Manifest.permission.CAMERA)
        }
    }

    val ghostBitmap = remember(step.key) {
        ghostFileForStep(step.key)?.takeIf { it.exists() }
            ?.let { runCatching { BitmapFactory.decodeFile(it.absolutePath) }.getOrNull() }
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
        // Upper live CameraX viewfinder + framing guide + 30% ghost overlay
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .weight(if (tabletopMode) 0.52f else 0.65f),
            contentAlignment = Alignment.Center
        ) {
            if (hasCameraPermission) {
                AndroidView(
                    factory = { ctx ->
                        val previewView = PreviewView(ctx)
                        val cameraProviderFuture = ProcessCameraProvider.getInstance(ctx)
                        cameraProviderFuture.addListener({
                            runCatching {
                                val provider = cameraProviderFuture.get()
                                val preview = Preview.Builder().build().also {
                                    it.surfaceProvider = previewView.surfaceProvider
                                }
                                val capture = ImageCapture.Builder()
                                    .setCaptureMode(ImageCapture.CAPTURE_MODE_MINIMIZE_LATENCY)
                                    .build()
                                imageCapture = capture
                                provider.unbindAll()
                                provider.bindToLifecycle(
                                    lifecycleOwner,
                                    CameraSelector.DEFAULT_BACK_CAMERA,
                                    preview,
                                    capture
                                )
                            }
                        }, ContextCompat.getMainExecutor(ctx))
                        previewView
                    },
                    modifier = Modifier.fillMaxSize()
                )
            }

            if (showGhostOverlay && ghostBitmap != null) {
                Image(
                    bitmap = ghostBitmap.asImageBitmap(),
                    contentDescription = "Giriş açısı hayalet kılavuzu",
                    contentScale = ContentScale.Crop,
                    modifier = Modifier.fillMaxSize().alpha(0.30f)
                )
            }

            Box(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(24.dp)
                    .border(2.dp, Color.White.copy(alpha = 0.5f), RoundedCornerShape(24.dp))
            )

            Row(
                modifier = Modifier
                    .align(Alignment.TopStart)
                    .fillMaxWidth()
                    .padding(KiraKanitSpacing.lg),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                OutlinedButton(onClick = onClose) { Text("Kapat", color = Color.White) }
                Surface(
                    color = Color.Black.copy(alpha = 0.50f),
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

            Column(
                modifier = Modifier
                    .align(Alignment.BottomCenter)
                    .padding(bottom = 18.dp, start = 24.dp, end = 24.dp),
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                Surface(color = Color.Black.copy(alpha = 0.55f), shape = RoundedCornerShape(14.dp)) {
                    Text(
                        text = step.guidanceTr,
                        style = MaterialTheme.typography.bodySmall,
                        color = Color.White,
                        modifier = Modifier.padding(horizontal = 12.dp, vertical = 6.dp)
                    )
                }
                if (ghostBitmap != null) {
                    OutlinedButton(onClick = { showGhostOverlay = !showGhostOverlay }) {
                        Text(if (showGhostOverlay) "Hayalet kılavuz: Açık (%30)" else "Hayalet kılavuz: Kapalı", color = Color.White)
                    }
                }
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
                            val cap = imageCapture
                            if (cap != null && hasCameraPermission) {
                                val tmp = File(context.cacheDir, "camerax_${System.currentTimeMillis()}.jpg")
                                val opts = ImageCapture.OutputFileOptions.Builder(tmp).build()
                                cap.takePicture(
                                    opts,
                                    ContextCompat.getMainExecutor(context),
                                    object : ImageCapture.OnImageSavedCallback {
                                        override fun onImageSaved(outputFileResults: ImageCapture.OutputFileResults) {
                                            val bytes = tmp.readBytes()
                                            tmp.delete()
                                            if (bytes.isNotEmpty()) {
                                                onCaptureStep(step.key, bytes, "photo")
                                                if (stepIndex < steps.lastIndex) stepIndex += 1
                                            }
                                        }

                                        override fun onError(exception: ImageCaptureException) {
                                            tmp.delete()
                                            android.widget.Toast.makeText(
                                                context,
                                                "Fotoğraf çekilemedi; lütfen tekrar deneyin veya Galeriden seçin.",
                                                android.widget.Toast.LENGTH_SHORT
                                            ).show()
                                        }
                                    }
                                )
                            } else {
                                android.widget.Toast.makeText(
                                    context,
                                    "Kamera izni kapalı; izin verin veya Galeriden fotoğraf seçin.",
                                    android.widget.Toast.LENGTH_SHORT
                                ).show()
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
