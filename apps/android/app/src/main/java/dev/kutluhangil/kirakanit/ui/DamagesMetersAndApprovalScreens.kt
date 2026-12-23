package dev.kutluhangil.kirakanit.ui

import android.content.Intent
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
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import dev.kutluhangil.kirakanit.core.designsystem.KiraKanitSpacing
import dev.kutluhangil.kirakanit.core.designsystem.LocalKiraKanitColors
import dev.kutluhangil.kirakanit.core.integrity.DamageSeverity
import dev.kutluhangil.kirakanit.core.integrity.MeterKind
import dev.kutluhangil.kirakanit.core.integrity.ReportStatus
import dev.kutluhangil.kirakanit.data.InspectionReport

@Composable
fun DamagesAndMetersScreen(
    report: InspectionReport,
    onUpdateMeter: (MeterKind, String) -> Unit,
    onClose: () -> Unit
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
            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                Text("Hasar ve Sayaçlar", style = MaterialTheme.typography.headlineSmall)
                OutlinedButton(onClick = onClose) { Text("Kapat") }
            }

            Text("Sayaçlar (OCR Onaylı)", style = MaterialTheme.typography.titleLarge)
            report.meters.forEach { meter ->
                var draft by remember(meter.kind, meter.value) { mutableStateOf(meter.value) }
                Surface(color = MaterialTheme.colorScheme.surface, shape = RoundedCornerShape(18.dp)) {
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(14.dp),
                        horizontalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        OutlinedTextField(
                            value = draft,
                            onValueChange = { draft = it },
                            label = { Text("${meter.kind.labelTr} (${meter.kind.unit})") },
                            modifier = Modifier.weight(1f)
                        )
                        Button(onClick = { onUpdateMeter(meter.kind, draft) }) {
                            Text(if (meter.ocrConfirmed) "Güncelle" else "Onayla")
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
    onApproveOrDispute: (partyName: String, email: String, decision: String, note: String?) -> Unit,
    onCreateNewVersion: () -> Unit,
    onClose: () -> Unit
) {
    val context = LocalContext.current
    val ext = LocalKiraKanitColors.current
    var partyName by remember { mutableStateOf("") }
    var email by remember { mutableStateOf("") }
    var disputeNote by remember { mutableStateOf("") }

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
                onClick = {
                    val shareUrl = "https://kirakanit.kutluhangil.dev/onay/${report.id}"
                    val send = Intent(Intent.ACTION_SEND).apply {
                        type = "text/plain"
                        putExtra(Intent.EXTRA_TEXT, "KiraKanıt tutanağı (${report.propertyLabel}): $shareUrl")
                    }
                    context.startActivity(Intent.createChooser(send, "Karşı tarafa gönder"))
                },
                modifier = Modifier.fillMaxWidth()
            ) {
                Text("Onay bağlantısını paylaş")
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
                OutlinedTextField(value = partyName, onValueChange = { partyName = it }, label = { Text("Karşı taraf adı soyadı") }, modifier = Modifier.fillMaxWidth())
                OutlinedTextField(value = email, onValueChange = { email = it }, label = { Text("Doğrulanan e-posta") }, modifier = Modifier.fillMaxWidth())
                OutlinedTextField(value = disputeNote, onValueChange = { disputeNote = it }, label = { Text("İtiraz varsa açıklama") }, modifier = Modifier.fillMaxWidth())
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp), modifier = Modifier.fillMaxWidth()) {
                    Button(
                        onClick = {
                            onApproveOrDispute(
                                partyName.ifBlank { "Karşı Taraf" },
                                email.ifBlank { "onay@ornek.tr" },
                                "approved",
                                null
                            )
                        },
                        modifier = Modifier.weight(1f)
                    ) { Text("Onayla ve Kilitle") }
                    OutlinedButton(
                        onClick = {
                            onApproveOrDispute(
                                partyName.ifBlank { "Karşı Taraf" },
                                email.ifBlank { "onay@ornek.tr" },
                                "disputed",
                                disputeNote.ifBlank { "İtiraz notu eklendi" }
                            )
                        },
                        modifier = Modifier.weight(1f)
                    ) { Text("İtiraz Ekle") }
                }
            }
            Spacer(Modifier.height(24.dp))
        }
    }
}
