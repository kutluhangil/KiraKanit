package dev.kutluhangil.kirakanit.ui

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
import androidx.compose.material3.Switch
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
import androidx.compose.ui.unit.dp
import dev.kutluhangil.kirakanit.core.designsystem.KiraKanitSpacing
import dev.kutluhangil.kirakanit.core.designsystem.LocalKiraKanitColors
import dev.kutluhangil.kirakanit.core.integrity.ReportStatus
import dev.kutluhangil.kirakanit.data.ApartmentType
import dev.kutluhangil.kirakanit.data.DepositInfo
import dev.kutluhangil.kirakanit.data.InspectionReport
import dev.kutluhangil.kirakanit.data.KeyInventory
import dev.kutluhangil.kirakanit.data.MoveOutHandover
import dev.kutluhangil.kirakanit.data.PaintCondition
import dev.kutluhangil.kirakanit.data.SystemChecklist
import dev.kutluhangil.kirakanit.data.TurkeyHandoverDetails

@Composable
fun TurkeyDetailsEditorScreen(
    report: InspectionReport,
    onSave: (TurkeyHandoverDetails) -> Unit,
    onClose: () -> Unit
) {
    val isLocked = report.status == ReportStatus.LOCKED
    val ext = LocalKiraKanitColors.current
    val initial = report.turkeyDetails

    var apartmentType by remember(report.id) { mutableStateOf(initial.apartmentType) }
    var furnished by remember(report.id) { mutableStateOf(initial.furnished) }
    var paintCondition by remember(report.id) { mutableStateOf(initial.paintCondition) }
    var paintNote by remember(report.id) { mutableStateOf(initial.paintNote) }

    var doorKeys by remember(report.id) { mutableIntStateOf(initial.keys.doorKeys) }
    var lockChanged by remember(report.id) { mutableStateOf(initial.keys.lockChanged) }
    var buildingTags by remember(report.id) { mutableIntStateOf(initial.keys.buildingTags) }
    var garageRemotes by remember(report.id) { mutableIntStateOf(initial.keys.garageRemotes) }
    var mailboxKeys by remember(report.id) { mutableIntStateOf(initial.keys.mailboxKeys) }
    var siteCards by remember(report.id) { mutableIntStateOf(initial.keys.siteCards) }

    var depositAmount by remember(report.id) { mutableStateOf(initial.deposit.amount) }
    var depositCurrency by remember(report.id) { mutableStateOf(initial.deposit.currency) }
    var depositMethod by remember(report.id) { mutableStateOf(initial.deposit.paymentMethod) }
    var depositRefundNote by remember(report.id) { mutableStateOf(initial.deposit.refundNote) }
    var duesCleared by remember(report.id) { mutableStateOf(initial.duesCleared) }
    var duesNote by remember(report.id) { mutableStateOf(initial.duesNote) }

    var combiStatus by remember(report.id) { mutableStateOf(initial.systems.combiStatus) }
    var dampnessStatus by remember(report.id) { mutableStateOf(initial.systems.dampnessStatus) }
    var windowsStatus by remember(report.id) { mutableStateOf(initial.systems.windowsStatus) }
    var plumbingStatus by remember(report.id) { mutableStateOf(initial.systems.plumbingStatus) }

    var keysReturnedAt by remember(report.id) { mutableStateOf(initial.handover.keysReturnedAt) }
    var receivedBy by remember(report.id) { mutableStateOf(initial.handover.receivedBy) }
    var tbk335Statement by remember(report.id) { mutableStateOf(initial.handover.tbk335Statement) }

    Surface(color = MaterialTheme.colorScheme.background, modifier = Modifier.fillMaxSize()) {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .verticalScroll(rememberScrollState())
                .padding(KiraKanitSpacing.xl),
            verticalArrangement = Arrangement.spacedBy(KiraKanitSpacing.sm)
        ) {
            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                Text("Teslim & Depozito", style = MaterialTheme.typography.headlineSmall)
                OutlinedButton(onClick = onClose) { Text("Kapat") }
            }

            if (isLocked) {
                Text(
                    "Kilitli tutanakta teslim/depozito bilgileri değiştirilemez; yeni sürüm açın.",
                    style = MaterialTheme.typography.bodySmall,
                    color = ext.pendingText
                )
            }

            Text("Boya ve Daire Tipi (TBK md. 334)", style = MaterialTheme.typography.titleMedium)
            Row(modifier = Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                ApartmentType.entries.forEach { t ->
                    val selected = apartmentType == t
                    Box(
                        modifier = Modifier
                            .clip(RoundedCornerShape(999.dp))
                            .background(if (selected) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.surfaceVariant)
                            .clickable(enabled = !isLocked) { apartmentType = t }
                            .padding(horizontal = 10.dp, vertical = 6.dp)
                    ) { Text(t.labelTr, color = if (selected) Color.White else MaterialTheme.colorScheme.onSurface) }
                }
            }
            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                Text("Eşyalı daire")
                Switch(checked = furnished, onCheckedChange = { if (!isLocked) furnished = it }, enabled = !isLocked)
            }
            Row(modifier = Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                PaintCondition.entries.forEach { c ->
                    val selected = paintCondition == c
                    Box(
                        modifier = Modifier
                            .clip(RoundedCornerShape(999.dp))
                            .background(if (selected) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.surfaceVariant)
                            .clickable(enabled = !isLocked) { paintCondition = c }
                            .padding(horizontal = 10.dp, vertical = 6.dp)
                    ) { Text(c.labelTr, color = if (selected) Color.White else MaterialTheme.colorScheme.onSurface, style = MaterialTheme.typography.bodySmall) }
                }
            }
            OutlinedTextField(value = paintNote, onValueChange = { paintNote = it }, enabled = !isLocked, label = { Text("Boya rengi / not") }, modifier = Modifier.fillMaxWidth())

            Text("Anahtar, Kart ve Kumanda Envanteri", style = MaterialTheme.typography.titleMedium)
            EditableCounter("Çelik kapı anahtarı", doorKeys, !isLocked) { doorKeys = it }
            EditableCounter("Bina giriş tag / kart", buildingTags, !isLocked) { buildingTags = it }
            EditableCounter("Otopark / garaj kumandası", garageRemotes, !isLocked) { garageRemotes = it }
            EditableCounter("Posta kutusu / depo", mailboxKeys, !isLocked) { mailboxKeys = it }
            EditableCounter("Site giriş kartı", siteCards, !isLocked) { siteCards = it }
            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                Text("Kilit/göbek değiştirildi")
                Switch(checked = lockChanged, onCheckedChange = { if (!isLocked) lockChanged = it }, enabled = !isLocked)
            }

            Text("Depozito ve Aidat (TBK md. 342)", style = MaterialTheme.typography.titleMedium)
            OutlinedTextField(value = depositAmount, onValueChange = { depositAmount = it }, enabled = !isLocked, label = { Text("Depozito tutarı") }, modifier = Modifier.fillMaxWidth())
            Row(modifier = Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                listOf("TL", "USD", "EUR", "Gram Altın").forEach { cur ->
                    val selected = depositCurrency == cur
                    Box(
                        modifier = Modifier
                            .clip(RoundedCornerShape(999.dp))
                            .background(if (selected) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.surfaceVariant)
                            .clickable(enabled = !isLocked) { depositCurrency = cur }
                            .padding(horizontal = 10.dp, vertical = 6.dp)
                    ) { Text(cur, color = if (selected) Color.White else MaterialTheme.colorScheme.onSurface, style = MaterialTheme.typography.bodySmall) }
                }
            }
            OutlinedTextField(value = depositMethod, onValueChange = { depositMethod = it }, enabled = !isLocked, label = { Text("Ödeme yöntemi") }, modifier = Modifier.fillMaxWidth())
            OutlinedTextField(value = depositRefundNote, onValueChange = { depositRefundNote = it }, enabled = !isLocked, label = { Text("İade / kesinti mutabakat notu") }, modifier = Modifier.fillMaxWidth())
            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                Text("Geçmiş dönem aidat/fatura borcu yok")
                Switch(checked = duesCleared, onCheckedChange = { if (!isLocked) duesCleared = it }, enabled = !isLocked)
            }
            if (!duesCleared) {
                OutlinedTextField(value = duesNote, onValueChange = { duesNote = it }, enabled = !isLocked, label = { Text("Devredilen borç notu") }, modifier = Modifier.fillMaxWidth())
            }

            Text("Kombi, Rutubet ve Tesisat", style = MaterialTheme.typography.titleMedium)
            OutlinedTextField(value = combiStatus, onValueChange = { combiStatus = it }, enabled = !isLocked, label = { Text("Kombi & petekler") }, modifier = Modifier.fillMaxWidth())
            OutlinedTextField(value = dampnessStatus, onValueChange = { dampnessStatus = it }, enabled = !isLocked, label = { Text("Nem / rutubet / küf") }, modifier = Modifier.fillMaxWidth())
            OutlinedTextField(value = windowsStatus, onValueChange = { windowsStatus = it }, enabled = !isLocked, label = { Text("Pimapen kol / fitil") }, modifier = Modifier.fillMaxWidth())
            OutlinedTextField(value = plumbingStatus, onValueChange = { plumbingStatus = it }, enabled = !isLocked, label = { Text("Duşakabin / tesisat") }, modifier = Modifier.fillMaxWidth())

            Text("Anahtar Teslim & TBK md. 335 Şerhi", style = MaterialTheme.typography.titleMedium)
            OutlinedTextField(value = keysReturnedAt, onValueChange = { keysReturnedAt = it }, enabled = !isLocked, label = { Text("Anahtar teslim tarih / saati") }, modifier = Modifier.fillMaxWidth())
            OutlinedTextField(value = receivedBy, onValueChange = { receivedBy = it }, enabled = !isLocked, label = { Text("Teslim alan kişi") }, modifier = Modifier.fillMaxWidth())
            OutlinedTextField(value = tbk335Statement, onValueChange = { tbk335Statement = it }, enabled = !isLocked, label = { Text("TBK md. 335 yazılı bildirim şerhi") }, modifier = Modifier.fillMaxWidth())

            if (!isLocked) {
                Spacer(Modifier.height(8.dp))
                Button(
                    onClick = {
                        onSave(
                            TurkeyHandoverDetails(
                                apartmentType = apartmentType,
                                furnished = furnished,
                                paintCondition = paintCondition,
                                paintNote = paintNote.trim(),
                                keys = KeyInventory(doorKeys, lockChanged, buildingTags, garageRemotes, mailboxKeys, siteCards),
                                deposit = DepositInfo(depositAmount.trim(), depositCurrency, depositMethod.trim(), depositRefundNote.trim()),
                                duesCleared = duesCleared,
                                duesNote = duesNote.trim(),
                                systems = SystemChecklist(combiStatus.trim(), dampnessStatus.trim(), windowsStatus.trim(), plumbingStatus.trim()),
                                handover = MoveOutHandover(keysReturnedAt.trim(), receivedBy.trim(), tbk335Statement.trim())
                            )
                        )
                        onClose()
                    },
                    modifier = Modifier.fillMaxWidth()
                ) { Text("Değişiklikleri kaydet") }
            }
            Spacer(Modifier.height(24.dp))
        }
    }
}

@Composable
private fun EditableCounter(label: String, count: Int, enabled: Boolean, onChange: (Int) -> Unit) {
    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
        Text(label, style = MaterialTheme.typography.bodyMedium)
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.CenterVertically) {
            OutlinedButton(enabled = enabled && count > 0, onClick = { onChange(count - 1) }) { Text("-") }
            Text("$count", style = MaterialTheme.typography.titleMedium)
            OutlinedButton(enabled = enabled && count < 15, onClick = { onChange(count + 1) }) { Text("+") }
        }
    }
}
