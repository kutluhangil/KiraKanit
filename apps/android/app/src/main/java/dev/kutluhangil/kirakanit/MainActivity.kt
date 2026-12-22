package dev.kutluhangil.kirakanit

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.CameraAlt
import androidx.compose.material.icons.outlined.Compare
import androidx.compose.material.icons.outlined.Description
import androidx.compose.material.icons.outlined.Group
import androidx.compose.material.icons.outlined.Home
import androidx.compose.material.icons.outlined.Settings
import androidx.compose.material3.ExtendedFloatingActionButton
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.NavigationRail
import androidx.compose.material3.NavigationRailItem
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import dev.kutluhangil.kirakanit.core.designsystem.KiraKanitRadius
import dev.kutluhangil.kirakanit.core.designsystem.KiraKanitSpacing
import dev.kutluhangil.kirakanit.core.designsystem.KiraKanitTheme
import dev.kutluhangil.kirakanit.core.designsystem.LocalKiraKanitColors
import dev.kutluhangil.kirakanit.data.InspectionReport
import dev.kutluhangil.kirakanit.data.ReportRepository
import dev.kutluhangil.kirakanit.data.RoomRecord
import dev.kutluhangil.kirakanit.ui.GuidedCaptureScreen
import dev.kutluhangil.kirakanit.ui.PropertyFormScreen
import androidx.compose.runtime.remember
import androidx.compose.material.icons.outlined.Add

enum class AppDestination(val label: String, val icon: ImageVector) {
    REPORT("Tutanak", Icons.Outlined.Description),
    ROOMS("Odalar", Icons.Outlined.Home),
    COMPARE("Karşılaştır", Icons.Outlined.Compare),
    SETTINGS("Ayarlar", Icons.Outlined.Settings)
}

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent {
            val displayFont = FontFamily(
                Font(R.font.source_serif_4_600, FontWeight.SemiBold),
                Font(R.font.source_serif_4_700, FontWeight.Bold)
            )
            val bodyFont = FontFamily(
                Font(R.font.inter_400, FontWeight.Normal),
                Font(R.font.inter_500, FontWeight.Medium),
                Font(R.font.inter_600, FontWeight.SemiBold),
                Font(R.font.inter_700, FontWeight.Bold)
            )
            KiraKanitTheme(displayFontFamily = displayFont, bodyFontFamily = bodyFont) {
                KiraKanitRootScreen()
            }
        }
    }
}

@Composable
fun KiraKanitRootScreen() {
    val repository = remember { ReportRepository() }
    var report by remember { mutableStateOf(repository.reports.first()) }
    var destinationName by rememberSaveable { mutableStateOf(AppDestination.REPORT.name) }
    var selectedChip by rememberSaveable { mutableStateOf("Giriş") }
    var selectedRoomId by rememberSaveable { mutableStateOf("r-mutfak") }
    var showPropertyForm by rememberSaveable { mutableStateOf(false) }
    var captureRoomId by rememberSaveable { mutableStateOf<String?>(null) }
    val destination = AppDestination.valueOf(destinationName)

    if (showPropertyForm) {
        PropertyFormScreen(
            onCancel = { showPropertyForm = false },
            onCreate = { label, address, city, floorUnit, keyCount, parties ->
                report = repository.createPropertyReport(label, address, city, floorUnit, keyCount, parties)
                selectedRoomId = report.rooms.first().id
                showPropertyForm = false
            }
        )
        return
    }

    val activeCaptureRoom = captureRoomId?.let { id -> report.rooms.firstOrNull { it.id == id } }
    if (activeCaptureRoom != null) {
        GuidedCaptureScreen(
            room = activeCaptureRoom,
            tabletopMode = false,
            onClose = { captureRoomId = null },
            onCaptureStep = { stepKey, rawBytes ->
                repository.addCapturedMedia(report.id, activeCaptureRoom.id, stepKey, rawBytes)?.let {
                    report = it.first
                }
            }
        )
        return
    }

    BoxWithConstraints(
        modifier = Modifier
            .fillMaxSize()
            .background(MaterialTheme.colorScheme.background)
    ) {
        val isExpanded = maxWidth >= 840.dp

        if (isExpanded) {
            // Fold / large screen: NavigationRail + main list + comparison detail pane
            Row(modifier = Modifier.fillMaxSize()) {
                NavigationRail(containerColor = MaterialTheme.colorScheme.surface) {
                    Spacer(Modifier.height(16.dp))
                    AppDestination.entries.forEach { dest ->
                        NavigationRailItem(
                            selected = destination == dest,
                            onClick = { destinationName = dest.name },
                            icon = { Icon(dest.icon, contentDescription = dest.label) },
                            label = { Text(dest.label) }
                        )
                    }
                }
                Row(
                    modifier = Modifier
                        .fillMaxSize()
                        .padding(KiraKanitSpacing.lg),
                    horizontalArrangement = Arrangement.spacedBy(KiraKanitSpacing.lg)
                ) {
                    Box(modifier = Modifier.weight(1f).fillMaxHeight()) {
                        ReportOverviewContent(
                            report = report,
                            selectedChip = selectedChip,
                            onSelectChip = { selectedChip = it },
                            onSelectRoom = { selectedRoomId = it.id },
                            onAddProperty = { showPropertyForm = true }
                        )
                    }
                    Box(modifier = Modifier.weight(1f).fillMaxHeight()) {
                        val selectedRoom = report.rooms.firstOrNull { it.id == selectedRoomId } ?: report.rooms.first()
                        ComparisonDetailCard(room = selectedRoom)
                    }
                }
            }
        } else {
            Scaffold(
                containerColor = MaterialTheme.colorScheme.background,
                bottomBar = {
                    NavigationBar(containerColor = MaterialTheme.colorScheme.surface) {
                        AppDestination.entries.forEach { dest ->
                            NavigationBarItem(
                                selected = destination == dest,
                                onClick = { destinationName = dest.name },
                                icon = { Icon(dest.icon, contentDescription = dest.label) },
                                label = { Text(dest.label) }
                            )
                        }
                    }
                },
                floatingActionButton = {
                    if (destination == AppDestination.REPORT || destination == AppDestination.ROOMS) {
                        ExtendedFloatingActionButton(
                            onClick = {
                                captureRoomId = report.rooms.firstOrNull { !it.isCompleted }?.id ?: report.rooms.first().id
                            },
                            icon = { Icon(Icons.Outlined.CameraAlt, contentDescription = null) },
                            text = { Text("Oda çek") },
                            containerColor = MaterialTheme.colorScheme.primary,
                            contentColor = MaterialTheme.colorScheme.onPrimary
                        )
                    }
                }
            ) { innerPadding ->
                Box(modifier = Modifier.padding(innerPadding).fillMaxSize()) {
                    when (destination) {
                        AppDestination.REPORT, AppDestination.ROOMS -> {
                            ReportOverviewContent(
                                report = report,
                                selectedChip = selectedChip,
                                onSelectChip = { selectedChip = it },
                                onSelectRoom = {
                                    selectedRoomId = it.id
                                    captureRoomId = it.id
                                },
                                onAddProperty = { showPropertyForm = true }
                            )
                        }
                        AppDestination.COMPARE -> {
                            val selectedRoom = report.rooms.firstOrNull { it.id == selectedRoomId } ?: report.rooms.first()
                            Box(modifier = Modifier.padding(KiraKanitSpacing.md)) {
                                ComparisonDetailCard(room = selectedRoom)
                            }
                        }
                        AppDestination.SETTINGS -> {
                            SettingsPane()
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun ReportOverviewContent(
    report: InspectionReport,
    selectedChip: String,
    onSelectChip: (String) -> Unit,
    onSelectRoom: (RoomRecord) -> Unit,
    onAddProperty: () -> Unit = {}
) {
    val ext = LocalKiraKanitColors.current
    val missingNames = report.rooms.filter { !it.isCompleted }.map { it.name }
    val missingText = if (missingNames.isEmpty()) "Tüm alanlar tamamlandı" else "${missingNames.joinToString(" ve ")} kaldı"

    LazyColumn(
        contentPadding = PaddingValues(horizontal = KiraKanitSpacing.md, vertical = KiraKanitSpacing.md),
        verticalArrangement = Arrangement.spacedBy(KiraKanitSpacing.md)
    ) {
        item {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Column {
                    Text(
                        text = "TUTANAKLARIM",
                        style = MaterialTheme.typography.labelLarge,
                        color = ext.muted
                    )
                    Text(
                        text = "KiraKanıt",
                        style = MaterialTheme.typography.displayLarge,
                        color = MaterialTheme.colorScheme.onBackground
                    )
                }
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    IconButton(
                        onClick = onAddProperty,
                        modifier = Modifier
                            .size(48.dp)
                            .clip(CircleShape)
                            .background(ext.surfaceSubtle)
                    ) {
                        Icon(Icons.Outlined.Add, contentDescription = "Yeni mülk ekle")
                    }
                    IconButton(
                        onClick = {},
                        modifier = Modifier
                            .size(48.dp)
                            .clip(CircleShape)
                            .background(ext.surfaceSubtle)
                    ) {
                        Icon(Icons.Outlined.Group, contentDescription = "Karşı tarafa gönder")
                    }
                }
            }
        }

        item {
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                listOf("Giriş", "Çıkış", "Karşılaştır").forEach { label ->
                    val selected = selectedChip == label
                    val shape = RoundedCornerShape(if (selected) KiraKanitRadius.chip else 10.dp)
                    Box(
                        modifier = Modifier
                            .clip(shape)
                            .background(
                                if (selected) MaterialTheme.colorScheme.primaryContainer
                                else MaterialTheme.colorScheme.background
                            )
                            .then(
                                if (!selected) Modifier.border(1.dp, MaterialTheme.colorScheme.outline, shape)
                                else Modifier
                            )
                            .clickable { onSelectChip(label) }
                            .padding(horizontal = 16.dp, vertical = 10.dp)
                    ) {
                        Text(
                            text = label,
                            style = MaterialTheme.typography.labelLarge,
                            color = if (selected) MaterialTheme.colorScheme.onPrimaryContainer
                            else MaterialTheme.colorScheme.onBackground
                        )
                    }
                }
            }
        }

        item {
            Surface(
                color = MaterialTheme.colorScheme.primaryContainer,
                contentColor = MaterialTheme.colorScheme.onPrimaryContainer,
                shape = RoundedCornerShape(KiraKanitRadius.heroAndroid)
            ) {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(KiraKanitSpacing.xl),
                    verticalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    Text(
                        text = "${report.kind.labelTr} · ${report.dateDisplay}",
                        style = MaterialTheme.typography.labelLarge
                    )
                    Text(
                        text = "${report.completedRoomCount} / ${report.totalRoomCount}",
                        style = MaterialTheme.typography.headlineLarge
                    )
                    LinearProgressIndicator(
                        progress = { report.completedRoomCount.toFloat() / report.totalRoomCount.coerceAtLeast(1) },
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(12.dp)
                            .clip(RoundedCornerShape(6.dp)),
                        color = MaterialTheme.colorScheme.primary,
                        trackColor = MaterialTheme.colorScheme.onPrimaryContainer.copy(alpha = 0.15f)
                    )
                    Text(text = missingText, style = MaterialTheme.typography.bodySmall)
                }
            }
        }

        item {
            Surface(
                color = MaterialTheme.colorScheme.surface,
                shape = RoundedCornerShape(KiraKanitRadius.hero)
            ) {
                Column(modifier = Modifier.padding(horizontal = KiraKanitSpacing.lg, vertical = 4.dp)) {
                    report.rooms.forEachIndexed { idx, room ->
                        Row(
                            modifier = Modifier
                                .fillMaxWidth()
                                .clickable { onSelectRoom(room) }
                                .padding(vertical = 14.dp),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Column(modifier = Modifier.weight(1f)) {
                                Text(room.name, style = MaterialTheme.typography.titleMedium)
                                val sub = when {
                                    room.isMetersArea && !room.isCompleted -> "Elektrik, su, doğalgaz"
                                    !room.isCompleted -> "Henüz çekilmedi"
                                    room.noteCount > 0 -> "${room.photoCount} fotoğraf · ${room.noteCount} hasar notu"
                                    else -> "${room.photoCount} fotoğraf"
                                }
                                Text(sub, style = MaterialTheme.typography.bodySmall, color = ext.muted)
                            }
                            val badge = when {
                                !room.isCompleted -> "Eksik"
                                room.noteCount > 0 -> "${room.noteCount} not"
                                else -> "Tamam"
                            }
                            Text(
                                text = badge,
                                style = MaterialTheme.typography.titleMedium,
                                color = if (room.isCompleted && room.noteCount == 0)
                                    MaterialTheme.colorScheme.onSurface
                                else ext.pendingText
                            )
                        }
                        if (idx < report.rooms.lastIndex) {
                            HorizontalDivider(color = ext.divider)
                        }
                    }
                }
            }
        }

        item { Spacer(Modifier.height(72.dp)) }
    }
}

@Composable
private fun ComparisonDetailCard(room: RoomRecord) {
    val ext = LocalKiraKanitColors.current
    Surface(
        color = MaterialTheme.colorScheme.surface,
        shape = RoundedCornerShape(KiraKanitRadius.heroAndroid),
        modifier = Modifier.fillMaxWidth()
    ) {
        Column(
            modifier = Modifier.padding(KiraKanitSpacing.xl),
            verticalArrangement = Arrangement.spacedBy(KiraKanitSpacing.md)
        ) {
            Text(
                text = "KARŞILAŞTIR · ${room.name.uppercase()}",
                style = MaterialTheme.typography.labelLarge,
                color = ext.muted
            )
            Text(
                text = room.damages.firstOrNull()?.note ?: "Tezgâh, sol köşe",
                style = MaterialTheme.typography.headlineSmall
            )
            // Center crease clearance (28.dp) on Fold / side-by-side layout
            Row(horizontalArrangement = Arrangement.spacedBy(28.dp)) {
                PhotoSlot("Giriş fotoğrafı", "Giriş · 3 Mar 2026 10:42", Modifier.weight(1f))
                PhotoSlot("Çıkış fotoğrafı", "Çıkış · Henüz çekilmedi", Modifier.weight(1f))
            }
            if (room.damages.isNotEmpty()) {
                Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    room.damages.forEach { dmg ->
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Text("• ${dmg.note}", style = MaterialTheme.typography.bodySmall, modifier = Modifier.weight(1f))
                            Surface(
                                color = if (dmg.existedAtMoveIn) MaterialTheme.colorScheme.primaryContainer
                                else ext.pendingDot.copy(alpha = 0.18f),
                                shape = RoundedCornerShape(999.dp)
                            ) {
                                Text(
                                    text = if (dmg.existedAtMoveIn) "Girişte vardı" else "Yeni",
                                    style = MaterialTheme.typography.bodySmall,
                                    color = if (dmg.existedAtMoveIn) MaterialTheme.colorScheme.onPrimaryContainer else ext.pendingText,
                                    modifier = Modifier.padding(horizontal = 8.dp, vertical = 3.dp)
                                )
                            }
                        }
                    }
                }
            }
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(16.dp))
                    .background(MaterialTheme.colorScheme.background)
                    .padding(KiraKanitSpacing.sm)
            ) {
                Text(
                    text = "Her fotoğrafın parmak izi (SHA-256) ve sunucu saati tutanağa yazılır. İki tarafın onayı PDF'in son sayfasında.",
                    style = MaterialTheme.typography.bodySmall,
                    color = ext.muted
                )
            }
        }
    }
}

@Composable
private fun PhotoSlot(label: String, caption: String, modifier: Modifier = Modifier) {
    val ext = LocalKiraKanitColors.current
    Column(modifier = modifier, verticalArrangement = Arrangement.spacedBy(6.dp)) {
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .aspectRatio(3f / 4f)
                .clip(RoundedCornerShape(18.dp))
                .background(ext.surfaceSubtle),
            contentAlignment = Alignment.Center
        ) {
            Text(label, style = MaterialTheme.typography.bodySmall, color = ext.muted)
        }
        Text(caption, style = MaterialTheme.typography.bodySmall, color = ext.muted)
    }
}

@Composable
private fun SettingsPane() {
    Column(
        modifier = Modifier
            .fillMaxSize()
            .padding(KiraKanitSpacing.xl),
        verticalArrangement = Arrangement.spacedBy(KiraKanitSpacing.sm)
    ) {
        Text("Ayarlar", style = MaterialTheme.typography.displayLarge)
        Text("Depolama: Önce cihaz (Yerel) · Bulut bölgesi: AB (Frankfurt)", style = MaterialTheme.typography.bodyMedium)
        Text("Veri saklama süresi: Çıkıştan 3 yıl sonra sor", style = MaterialTheme.typography.bodyMedium)
        Text(
            "KiraKanıt bir hukuki belge veya e-imza üretmez; delil olarak sunulabilecek tarihli ve SHA-256 parmak izli kayıt tutar.",
            style = MaterialTheme.typography.bodySmall,
            color = LocalKiraKanitColors.current.muted
        )
    }
}
