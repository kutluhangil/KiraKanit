package dev.kutluhangil.kirakanit.ui

import android.content.Intent
import android.net.Uri
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.layout.Arrangement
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
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import dev.kutluhangil.kirakanit.core.designsystem.KiraKanitSpacing
import dev.kutluhangil.kirakanit.core.designsystem.LocalKiraKanitColors
import dev.kutluhangil.kirakanit.core.integrity.DamageSeverity
import dev.kutluhangil.kirakanit.core.integrity.MeterKind
import dev.kutluhangil.kirakanit.core.integrity.MeterOcrParser
import dev.kutluhangil.kirakanit.core.integrity.ReportKind
import dev.kutluhangil.kirakanit.core.integrity.ReportStatus
import dev.kutluhangil.kirakanit.data.InspectionReport
import dev.kutluhangil.kirakanit.data.MoveOutHandover
import dev.kutluhangil.kirakanit.data.TurkeyHandoverDetails
import kotlinx.coroutines.launch

@Composable
fun DamagesAndMetersScreen(
    report: InspectionReport,
    onUpdateMeter: (MeterKind, String, String) -> Unit,
    onClose: () -> Unit
) {
    val context = LocalContext.current
    val ext = LocalKiraKanitColors.current
    var ocrTargetKind by remember { mutableStateOf<MeterKind?>(null) }
    var ocrStatus by remember { mutableStateOf<String?>(null) }

    val ocrPicker = rememberLauncherForActivityResult(ActivityResultContracts.PickVisualMedia()) { uri: Uri? ->
        val kind = ocrTargetKind
        if (uri != null && kind != null) {
            ocrStatus = "Sayaç fotoğrafı OCR ile okunuyor..."
            runCatching {
                val image = InputImage.fromFilePath(context, uri)
                val recognizer = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
                recognizer.process(image)
                    .addOnSuccessListener { visionText ->
                        val lines = visionText.textBlocks.flatMap { blk -> blk.lines.map { it.text } }
                        val reading = MeterOcrParser.extractReading(lines)
                        if (reading != null) {
                            val existingSub = report.meters.firstOrNull { it.kind == kind }?.subscriberNo.orEmpty()
                            onUpdateMeter(kind, reading, existingSub)
                            ocrStatus = "${kind.labelTr} OCR okundu: $reading (lütfen kontrol edip onaylayın)."
                        } else {
                            ocrStatus = "Fotoğraftan sayaç rakamı okunamadı; elle girebilirsiniz."
                        }
                    }
                    .addOnFailureListener {
                        ocrStatus = "OCR okuma başarısız oldu."
                    }
            }.onFailure {
                ocrStatus = "Görsel açılamadı."
            }
        }
    }

    Surface(color = MaterialTheme.colorScheme.background, modifier = Modifier.fillMaxSize()) {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .verticalScroll(rememberScrollState())
                .padding(KiraKanitSpacing.xl),
            verticalArrangement = Arrangement.spacedBy(KiraKanitSpacing.md)
        ) {
            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                Text("Hasar ve Sayaçlar", style = MaterialTheme.typography.headlineSmall)
                OutlinedButton(onClick = onClose) { Text("Kapat") }
            }

            Text("Sayaçlar ve Tesisat Numaraları (OCR Onaylı)", style = MaterialTheme.typography.titleLarge)
            if (ocrStatus != null) {
                Text(ocrStatus!!, style = MaterialTheme.typography.bodySmall, color = ext.pendingText)
            }
            report.meters.forEach { meter ->
                var draft by remember(meter.kind, meter.value) { mutableStateOf(meter.value) }
                var subDraft by remember(meter.kind, meter.subscriberNo) { mutableStateOf(meter.subscriberNo) }
                Surface(color = MaterialTheme.colorScheme.surface, shape = RoundedCornerShape(18.dp)) {
                    Column(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(14.dp),
                        verticalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.spacedBy(8.dp)
                        ) {
                            OutlinedTextField(
                                value = draft,
                                onValueChange = { draft = it },
                                label = { Text("${meter.kind.labelTr} (${meter.kind.unit})") },
                                modifier = Modifier.weight(1f)
                            )
                            Button(onClick = { onUpdateMeter(meter.kind, draft, subDraft) }) {
                                Text(if (meter.ocrConfirmed) "Güncelle" else "Onayla")
                            }
                        }
                        OutlinedTextField(
                            value = subDraft,
                            onValueChange = { subDraft = it },
                            label = { Text("Tesisat / Abone No (İSKİ, İGDAŞ, CK vb.)") },
                            modifier = Modifier.fillMaxWidth()
                        )
                        OutlinedButton(
                            onClick = {
                                ocrTargetKind = meter.kind
                                ocrPicker.launch(PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly))
                            }
                        ) {
                            Text("Fotoğraftan OCR oku")
                        }
                    }
                }
            }

            Text("Hasar Listesi (Şiddete Göre)", style = MaterialTheme.typography.titleLarge)
            val allDamages = report.rooms.flatMap { rm -> rm.damages.map { rm.name to it } }
            DamageSeverity.entries.forEach { level ->
                val matching = allDamages.filter { it.second.severity == level }
                if (matching.isNotEmpty()) {
                    Text(level.labelTr, style = MaterialTheme.typography.titleMedium, color = ext.pendingText)
                    matching.forEach { (roomName, dmg) ->
                        Surface(color = MaterialTheme.colorScheme.surface, shape = RoundedCornerShape(16.dp)) {
                            Column(modifier = Modifier.fillMaxWidth().padding(14.dp)) {
                                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                                    Text(roomName, style = MaterialTheme.typography.titleMedium)
                                    if (dmg.existedAtMoveIn) {
                                        Text("Girişte vardı", style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.primary)
                                    }
                                }
                                Text(dmg.note, style = MaterialTheme.typography.bodySmall, color = ext.muted)
                            }
                        }
                    }
                }
            }
        }
    }
}

@Composable
fun ApprovalAndVersionScreen(
    report: InspectionReport,
    onCreateCloudShareLink: suspend (recipientEmail: String?) -> Result<String>,
    onRefreshServerStatus: suspend () -> Result<InspectionReport>,
    onBuildWhatsAppText: (String) -> String,
    onSaveHandoverStatement: (TurkeyHandoverDetails) -> Unit,
    onApproveOrDispute: (partyName: String, email: String, decision: String, note: String?) -> Unit,
    onCreateNewVersion: () -> Unit,
    onClose: () -> Unit
) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    val ext = LocalKiraKanitColors.current
    var partyName by remember { mutableStateOf("") }
    var email by remember { mutableStateOf("") }
    var disputeNote by remember { mutableStateOf("") }
    var shareStatus by remember { mutableStateOf<String?>(null) }
    var lastShareUrl by remember { mutableStateOf<String?>(null) }
    var syncing by remember { mutableStateOf(false) }

    var keysReturnedAt by remember(report.id) { mutableStateOf(report.turkeyDetails.handover.keysReturnedAt) }
    var receivedBy by remember(report.id) { mutableStateOf(report.turkeyDetails.handover.receivedBy) }
    var tbk335Statement by remember(report.id) { mutableStateOf(report.turkeyDetails.handover.tbk335Statement) }

    Surface(color = MaterialTheme.colorScheme.background, modifier = Modifier.fillMaxSize()) {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .verticalScroll(rememberScrollState())
                .padding(KiraKanitSpacing.xl),
            verticalArrangement = Arrangement.spacedBy(KiraKanitSpacing.md)
        ) {
            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                Text("Çift Onay ve Kilit", style = MaterialTheme.typography.headlineSmall)
                OutlinedButton(onClick = onClose) { Text("Kapat") }
            }

            Surface(color = MaterialTheme.colorScheme.surface, shape = RoundedCornerShape(20.dp)) {
                Column(modifier = Modifier.fillMaxWidth().padding(16.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    Text("${report.kind.labelTr} · Sürüm ${report.version}", style = MaterialTheme.typography.titleMedium)
                    Text(report.status.labelTr, color = if (report.status == ReportStatus.LOCKED) MaterialTheme.colorScheme.primary else ext.pendingText)
                    Text("Manifest SHA-256: ${report.manifestSha256}", style = MaterialTheme.typography.bodySmall, color = ext.muted)
                }
            }

            Button(
                enabled = !syncing,
                onClick = {
                    scope.launch {
                        syncing = true
                        shareStatus = "Onay bağlantısı hazırlanıyor..."
                        val result = onCreateCloudShareLink(email.ifBlank { null })
                        syncing = false
                        result.onSuccess { url ->
                            lastShareUrl = url
                            shareStatus = "Bağlantı hazır: $url"
                            val send = Intent(Intent.ACTION_SEND).apply {
                                type = "text/plain"
                                putExtra(Intent.EXTRA_TEXT, onBuildWhatsAppText(url))
                            }
                            context.startActivity(Intent.createChooser(send, "WhatsApp / Karşı tarafa gönder"))
                        }.onFailure { err ->
                            shareStatus = err.message ?: "Bağlantı oluşturulamadı."
                        }
                    }
                },
                modifier = Modifier.fillMaxWidth()
            ) {
                Text(if (syncing) "Sunucuya yükleniyor..." else "Onay bağlantısı oluştur ve WhatsApp ile paylaş")
            }

            if (lastShareUrl != null) {
                OutlinedButton(
                    onClick = {
                        val send = Intent(Intent.ACTION_SEND).apply {
                            type = "text/plain"
                            putExtra(Intent.EXTRA_TEXT, onBuildWhatsAppText(lastShareUrl!!))
                        }
                        context.startActivity(Intent.createChooser(send, "WhatsApp / Mesaj ile paylaş"))
                    },
                    modifier = Modifier.fillMaxWidth()
                ) { Text("WhatsApp özetini tekrar paylaş") }
            }

            OutlinedButton(
                enabled = !syncing,
                onClick = {
                    scope.launch {
                        syncing = true
                        val res = onRefreshServerStatus()
                        syncing = false
                        res.onSuccess { updated ->
                            shareStatus = "Sunucu durumu yenilendi: ${updated.status.labelTr} (${updated.approvals.size} onay)."
                        }.onFailure { err ->
                            shareStatus = err.message ?: "Durum yenilenemedi."
                        }
                    }
                },
                modifier = Modifier.fillMaxWidth()
            ) { Text("Sunucudan onay durumunu yenile") }

            if (shareStatus != null) {
                Text(shareStatus!!, style = MaterialTheme.typography.bodySmall, color = ext.pendingText)
            }

            if (report.kind == ReportKind.MOVE_OUT && report.status != ReportStatus.LOCKED) {
                Surface(color = MaterialTheme.colorScheme.surface, shape = RoundedCornerShape(18.dp)) {
                    Column(modifier = Modifier.fillMaxWidth().padding(14.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        Text("Anahtar Teslim ve TBK md. 335 Şerhi", style = MaterialTheme.typography.titleMedium)
                        OutlinedTextField(value = keysReturnedAt, onValueChange = { keysReturnedAt = it }, label = { Text("Anahtar teslim tarih / saati") }, modifier = Modifier.fillMaxWidth())
                        OutlinedTextField(value = receivedBy, onValueChange = { receivedBy = it }, label = { Text("Teslim alan (Ev sahibi / yetkili)") }, modifier = Modifier.fillMaxWidth())
                        OutlinedTextField(value = tbk335Statement, onValueChange = { tbk335Statement = it }, label = { Text("TBK md. 335 yazılı bildirim şerhi") }, modifier = Modifier.fillMaxWidth())
                        Button(
                            onClick = {
                                val text = tbk335Statement.ifBlank {
                                    "Taşınmaz bu tarih itibarıyla tahliye edilip anahtarlar teslim alınmıştır; TBK md. 335 uyarınca bildirilen eksikler yukarıdaki hasar listesiyle sınırlıdır."
                                }
                                onSaveHandoverStatement(
                                    report.turkeyDetails.copy(
                                        handover = MoveOutHandover(keysReturnedAt.trim(), receivedBy.trim(), text)
                                    )
                                )
                                shareStatus = "Anahtar teslim ve TBK md. 335 şerhi kaydedildi."
                            },
                            modifier = Modifier.fillMaxWidth()
                        ) { Text("Tahliye şerhini kaydet") }
                    }
                }
            }

            if (report.status == ReportStatus.LOCKED) {
                Surface(color = MaterialTheme.colorScheme.primaryContainer, shape = RoundedCornerShape(18.dp)) {
                    Column(modifier = Modifier.fillMaxWidth().padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        Text("Kilitli Sürüm", style = MaterialTheme.typography.titleMedium)
                        Text("Onaylanan sürüm değiştirilemez. Yeni düzenleme için v${report.version + 1} açabilirsiniz.")
                        Button(onClick = onCreateNewVersion, modifier = Modifier.fillMaxWidth()) {
                            Text("Yeni sürüm aç (v${report.version + 1})")
                        }
                    }
                }
            } else {
                OutlinedTextField(value = partyName, onValueChange = { partyName = it }, label = { Text("Karşı taraf adı soyadı (zorunlu)") }, modifier = Modifier.fillMaxWidth())
                OutlinedTextField(value = email, onValueChange = { email = it }, label = { Text("Karşı taraf e-postası (isteğe bağlı)") }, modifier = Modifier.fillMaxWidth())
                OutlinedTextField(value = disputeNote, onValueChange = { disputeNote = it }, label = { Text("İtiraz varsa açıklama (en az 3 karakter)") }, modifier = Modifier.fillMaxWidth())
                val canSubmitLocal = partyName.trim().isNotEmpty()
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp), modifier = Modifier.fillMaxWidth()) {
                    Button(
                        enabled = canSubmitLocal,
                        onClick = {
                            val trimmedEmail = email.trim()
                            val contact = if (trimmedEmail.contains("@") && trimmedEmail.contains(".")) {
                                trimmedEmail.lowercase()
                            } else {
                                "Yüz yüze cihaz onayı (e-posta OTP yok)"
                            }
                            onApproveOrDispute(partyName.trim(), contact, "approved", null)
                        },
                        modifier = Modifier.weight(1f)
                    ) { Text("Yüz Yüze Kilitle") }
                    OutlinedButton(
                        enabled = canSubmitLocal && disputeNote.trim().length >= 3,
                        onClick = {
                            val trimmedEmail = email.trim()
                            val contact = if (trimmedEmail.contains("@") && trimmedEmail.contains(".")) {
                                trimmedEmail.lowercase()
                            } else {
                                "Yüz yüze cihaz kaydı"
                            }
                            onApproveOrDispute(partyName.trim(), contact, "disputed", disputeNote.trim())
                        },
                        modifier = Modifier.weight(1f)
                    ) { Text("İtiraz Ekle") }
                }
            }

            if (report.approvals.isNotEmpty()) {
                Text("Onay Geçmişi", style = MaterialTheme.typography.titleLarge)
                report.approvals.forEach { item ->
                    Surface(color = MaterialTheme.colorScheme.surface, shape = RoundedCornerShape(16.dp)) {
                        Column(modifier = Modifier.fillMaxWidth().padding(14.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                            Text(
                                "${item.partyName} · ${if (item.decision == "approved") "Onaylandı" else "İtiraz"}",
                                style = MaterialTheme.typography.titleMedium
                            )
                            Text("${item.verifiedEmail} · IP ${item.ipPrefix}", style = MaterialTheme.typography.bodySmall, color = ext.muted)
                            if (!item.note.isNullOrBlank()) {
                                Text(item.note, style = MaterialTheme.typography.bodySmall, color = ext.pendingText)
                            }
                        }
                    }
                }
            }
            Spacer(Modifier.height(24.dp))
        }
    }
}
