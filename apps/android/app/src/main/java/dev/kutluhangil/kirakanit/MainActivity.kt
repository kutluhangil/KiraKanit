package dev.kutluhangil.kirakanit

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.net.Uri
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectHorizontalDragGestures
import androidx.compose.foundation.horizontalScroll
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
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Add
import androidx.compose.material.icons.outlined.CameraAlt
import androidx.compose.material.icons.outlined.Compare
import androidx.compose.material.icons.outlined.Description
import androidx.compose.material.icons.outlined.Group
import androidx.compose.material.icons.outlined.Home
import androidx.compose.material.icons.outlined.Settings
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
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
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.core.content.FileProvider
import androidx.window.layout.FoldingFeature
import androidx.window.layout.WindowInfoTracker
import dev.kutluhangil.kirakanit.core.designsystem.KiraKanitRadius
import dev.kutluhangil.kirakanit.core.designsystem.KiraKanitSpacing
import dev.kutluhangil.kirakanit.core.designsystem.KiraKanitTheme
import dev.kutluhangil.kirakanit.core.designsystem.LocalKiraKanitColors
import dev.kutluhangil.kirakanit.core.integrity.CaptureStep
import dev.kutluhangil.kirakanit.core.integrity.NormalizedCircle
import dev.kutluhangil.kirakanit.core.integrity.ReportKind
import dev.kutluhangil.kirakanit.core.integrity.ReportStatus
import dev.kutluhangil.kirakanit.data.InspectionReport
import dev.kutluhangil.kirakanit.data.KiraKanitServerClient
import dev.kutluhangil.kirakanit.data.MediaRecord
import dev.kutluhangil.kirakanit.data.MediaUploadWorker
import dev.kutluhangil.kirakanit.data.PlayBillingManager
import dev.kutluhangil.kirakanit.data.ReportRepository
import dev.kutluhangil.kirakanit.data.RoomRecord
import dev.kutluhangil.kirakanit.data.UploadQueueManager
import dev.kutluhangil.kirakanit.pdf.AndroidPdfReportExporter
import dev.kutluhangil.kirakanit.ui.ApprovalAndVersionScreen
import dev.kutluhangil.kirakanit.ui.DamageAnnotationScreen
import dev.kutluhangil.kirakanit.ui.DamagesAndMetersScreen
import dev.kutluhangil.kirakanit.ui.GuidedCaptureScreen
import dev.kutluhangil.kirakanit.ui.PropertyFormScreen
import dev.kutluhangil.kirakanit.ui.RoomDetailScreen
import dev.kutluhangil.kirakanit.ui.TurkeyDetailsEditorScreen
import kotlinx.coroutines.launch
import java.io.File
import java.time.LocalDate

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
            var isTabletopPosture by remember { mutableStateOf(false) }
            LaunchedEffect(Unit) {
                WindowInfoTracker.getOrCreate(this@MainActivity)
                    .windowLayoutInfo(this@MainActivity)
                    .collect { info ->
                        val fold = info.displayFeatures.filterIsInstance<FoldingFeature>().firstOrNull()
                        isTabletopPosture = fold?.state == FoldingFeature.State.HALF_OPENED &&
                            fold.orientation == FoldingFeature.Orientation.HORIZONTAL
                    }
            }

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
                KiraKanitRootScreen(isTabletopPosture = isTabletopPosture)
            }
        }
    }
}

@Composable
fun KiraKanitRootScreen(isTabletopPosture: Boolean = false) {
    val context = LocalContext.current
    val activity = context as? Activity
    val mediaDir = remember { File(context.filesDir, "media") }
    val repository = remember {
        ReportRepository(
            storageFile = File(context.filesDir, "kirakanit-store-v1.json"),
            mediaDir = mediaDir
        )
    }
    val uploadQueue = remember { UploadQueueManager(File(context.filesDir, "upload-queue-v1.json")) }
    val cloudClient = remember { KiraKanitServerClient(context) }
    val billingManager = remember { PlayBillingManager(context) }
    val entitlement by billingManager.entitlement.collectAsState()
    val billingProducts by billingManager.products.collectAsState()
    val billingStatus by billingManager.statusMessage.collectAsState()

    DisposableEffect(billingManager) {
        billingManager.connectAndRefresh()
        onDispose { billingManager.endConnection() }
    }

    val appPrefs = remember { context.getSharedPreferences("kirakanit_app", Context.MODE_PRIVATE) }
    var hasCompletedOnboarding by rememberSaveable {
        mutableStateOf(appPrefs.getBoolean("onboarding_done", true))
    }
    var report by remember { mutableStateOf<InspectionReport?>(repository.reports.firstOrNull()) }
    var destinationName by rememberSaveable { mutableStateOf(AppDestination.REPORT.name) }
    var selectedRoomId by rememberSaveable {
        mutableStateOf(report?.rooms?.firstOrNull { it.name == "Mutfak" }?.id ?: report?.rooms?.firstOrNull()?.id ?: "")
    }
    var showPropertyForm by rememberSaveable { mutableStateOf(false) }
    var showDamagesAndMeters by rememberSaveable { mutableStateOf(false) }
    var showTurkeyDetails by rememberSaveable { mutableStateOf(false) }
    var showApproval by rememberSaveable { mutableStateOf(false) }
    var showPaywallDialog by rememberSaveable { mutableStateOf(false) }
    var showAddRoomDialog by rememberSaveable { mutableStateOf(false) }
    var customRoomName by rememberSaveable { mutableStateOf("") }
    var detailRoomId by rememberSaveable { mutableStateOf<String?>(null) }
    var captureRoomId by rememberSaveable { mutableStateOf<String?>(null) }
    var annotateTarget by remember { mutableStateOf<Pair<String, MediaRecord>?>(null) }
    val destination = AppDestination.valueOf(destinationName)

    if (!hasCompletedOnboarding) {
        OnboardingScreen(
            onStart = {
                hasCompletedOnboarding = true
                appPrefs.edit().putBoolean("onboarding_done", true).apply()
            }
        )
        return
    }

    if (showPropertyForm) {
        PropertyFormScreen(
            onCancel = { showPropertyForm = false },
            onCreate = { label, address, city, floorUnit, keyCount, parties, fixtures, trDetails ->
                val created = repository.createPropertyReport(label, address, city, floorUnit, keyCount, parties, fixtures, trDetails)
                report = created
                selectedRoomId = created.rooms.first().id
                showPropertyForm = false
            }
        )
        return
    }

    val activeReport = report

    if (showDamagesAndMeters && activeReport != null) {
        DamagesAndMetersScreen(
            report = activeReport,
            onUpdateMeter = { kind, value, subscriberNo ->
                repository.updateMeter(activeReport.id, kind, value, true, subscriberNo)?.let { report = it }
            },
            onClose = { showDamagesAndMeters = false }
        )
        return
    }

    if (showTurkeyDetails && activeReport != null) {
        TurkeyDetailsEditorScreen(
            report = activeReport,
            onSave = { details ->
                repository.updateTurkeyDetails(activeReport.id, details)?.let { report = it }
            },
            onClose = { showTurkeyDetails = false }
        )
        return
    }

    if (showApproval && activeReport != null) {
        ApprovalAndVersionScreen(
            report = activeReport,
            onCreateCloudShareLink = { recipientEmail ->
                val isDemo = activeReport.id == "demo-kadikoy-giris"
                if (!entitlement.canExportOrShare(isDemoReport = isDemo)) {
                    showPaywallDialog = true
                    Result.failure(IllegalStateException("Paylaşım için tutanak paketi gereklidir."))
                } else {
                    cloudClient.syncAndCreateShareLink(activeReport, repository, uploadQueue, mediaDir, recipientEmail)
                }
            },
            onRefreshServerStatus = {
                val res = cloudClient.refreshReportStatus(activeReport.id, repository)
                res.onSuccess { report = it }
                res
            },
            onBuildWhatsAppText = { url -> cloudClient.buildWhatsAppShareText(activeReport, url) },
            onSaveHandoverStatement = { details ->
                repository.updateTurkeyDetails(activeReport.id, details)?.let { report = it }
            },
            onApproveOrDispute = { partyName, email, decision, note ->
                repository.recordApproval(activeReport.id, partyName, decision, note, email, "local-device")?.let { report = it }
            },
            onCreateNewVersion = {
                repository.createNewVersion(activeReport.id)?.let {
                    report = it
                    showApproval = false
                }
            },
            onClose = { showApproval = false }
        )
        return
    }

    val activeAnnotate = annotateTarget
    if (activeAnnotate != null && activeReport != null) {
        DamageAnnotationScreen(
            mediaFile = repository.mediaFileFor(activeAnnotate.second),
            onCancel = { annotateTarget = null },
            onSave = { circle, severity, note ->
                repository.addDamage(activeReport.id, activeAnnotate.first, activeAnnotate.second.id, circle, note, severity)?.let {
                    report = it
                }
                annotateTarget = null
            }
        )
        return
    }

    fun tryOpenCapture(room: RoomRecord) {
        val cur = activeReport ?: return
        val isDemo = cur.id == "demo-kadikoy-giris"
        if (!isDemo && !room.isCompleted && !entitlement.isFreeRoomCaptureAllowed(cur.completedRoomCount)) {
            showPaywallDialog = true
            return
        }
        selectedRoomId = room.id
        captureRoomId = room.id
    }

    fun openRoom(room: RoomRecord) {
        selectedRoomId = room.id
        if (room.isCompleted) {
            detailRoomId = room.id
        } else {
            tryOpenCapture(room)
        }
    }

    val activeDetailRoom = detailRoomId?.let { id -> activeReport?.rooms?.firstOrNull { it.id == id } }
    if (activeDetailRoom != null && activeReport != null) {
        RoomDetailScreen(
            room = activeDetailRoom,
            isLocked = activeReport.status == ReportStatus.LOCKED,
            mediaDir = mediaDir,
            onClose = { detailRoomId = null },
            onStartCapture = {
                detailRoomId = null
                tryOpenCapture(activeDetailRoom)
            },
            onAnnotateMedia = { media ->
                detailRoomId = null
                annotateTarget = activeDetailRoom.id to media
            },
            onDeleteMedia = { mediaId ->
                repository.deleteMedia(activeReport.id, activeDetailRoom.id, mediaId)?.let { report = it }
            },
            onDeleteDamage = { damageId ->
                repository.deleteDamage(activeReport.id, activeDetailRoom.id, damageId)?.let { report = it }
            }
        )
        return
    }

    val activeCaptureRoom = captureRoomId?.let { id -> activeReport?.rooms?.firstOrNull { it.id == id } }
    if (activeCaptureRoom != null && activeReport != null) {
        GuidedCaptureScreen(
            room = activeCaptureRoom,
            tabletopMode = isTabletopPosture,
            ghostFileForStep = { stepKey ->
                repository.ghostOverlayFile(activeReport.id, activeCaptureRoom.name, stepKey)
            },
            onClose = { captureRoomId = null },
            onCaptureStep = { stepKey, rawBytes, kind ->
                repository.addCapturedMedia(activeReport.id, activeCaptureRoom.id, stepKey, rawBytes, kind)?.let { (updated, media) ->
                    report = updated
                    uploadQueue.enqueue(updated.id, media)
                    MediaUploadWorker.schedule(context, wifiOnly = uploadQueue.wifiOnly)
                }
            },
            onAnnotateLastPhoto = { media ->
                captureRoomId = null
                annotateTarget = activeCaptureRoom.id to media
            }
        )
        return
    }

    fun switchKindChip(kindLabel: String) {
        val cur = activeReport ?: return
        if (kindLabel == "Giriş") {
            val moveIn = cur.basedOnReportId?.let { bid -> repository.reports.firstOrNull { it.id == bid } }
                ?: repository.reports.firstOrNull { it.propertyId == cur.propertyId && it.kind == ReportKind.MOVE_IN }
            if (moveIn != null) {
                report = moveIn
                selectedRoomId = moveIn.rooms.firstOrNull()?.id ?: ""
            }
        } else if (kindLabel == "Çıkış") {
            val existingOut = repository.reports.firstOrNull {
                it.kind == ReportKind.MOVE_OUT && (it.basedOnReportId == cur.id || it.propertyId == cur.propertyId)
            }
            if (existingOut != null) {
                report = existingOut
                selectedRoomId = existingOut.rooms.firstOrNull()?.id ?: ""
            } else if (cur.kind == ReportKind.MOVE_IN) {
                repository.createMoveOutReport(cur.id)?.let {
                    report = it
                    selectedRoomId = it.rooms.firstOrNull()?.id ?: ""
                }
            }
        }
    }

    BoxWithConstraints(
        modifier = Modifier
            .fillMaxSize()
            .background(MaterialTheme.colorScheme.background)
    ) {
        val isExpanded = maxWidth >= 840.dp

        if (isExpanded && activeReport != null) {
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
                if (destination == AppDestination.SETTINGS) {
                    Box(modifier = Modifier.weight(1f).fillMaxHeight()) {
                        SettingsPane(
                            report = activeReport,
                            cloudClient = cloudClient,
                            billingStatus = billingStatus,
                            onOpenPaywall = { showPaywallDialog = true },
                            onExportPdf = {
                                val isDemo = activeReport.id == "demo-kadikoy-giris"
                                if (!entitlement.canExportOrShare(isDemoReport = isDemo)) {
                                    showPaywallDialog = true
                                } else {
                                    runCatching {
                                        val bytes = AndroidPdfReportExporter.generatePdfBytes(activeReport, context, mediaDir)
                                        val name = AndroidPdfReportExporter.exportFilename(activeReport, LocalDate.now().toString())
                                        val pdf = File(context.cacheDir, name)
                                        pdf.writeBytes(bytes)
                                        val uri = FileProvider.getUriForFile(context, "${context.packageName}.fileprovider", pdf)
                                        val share = Intent(Intent.ACTION_SEND).apply {
                                            type = "application/pdf"
                                            putExtra(Intent.EXTRA_STREAM, uri)
                                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                                        }
                                        context.startActivity(Intent.createChooser(share, "PDF Tutanak Paylaş"))
                                    }
                                }
                            },
                            onSignedIn = {
                                MediaUploadWorker.schedule(context, wifiOnly = uploadQueue.wifiOnly)
                            },
                            onDeleteAll = {
                                MediaUploadWorker.cancelAll(context)
                                uploadQueue.clearAll()
                                repository.deleteAllLocalData()
                                report = null
                            }
                        )
                    }
                } else {
                    Row(
                        modifier = Modifier
                            .fillMaxSize()
                            .padding(KiraKanitSpacing.lg),
                        horizontalArrangement = Arrangement.spacedBy(KiraKanitSpacing.lg)
                    ) {
                        Box(modifier = Modifier.weight(1f).fillMaxHeight()) {
                            if (destination == AppDestination.ROOMS) {
                                RoomsDirectoryPane(
                                    report = activeReport,
                                    onSelectRoom = { openRoom(it) },
                                    onAddCustomRoom = { showAddRoomDialog = true }
                                )
                            } else {
                                ReportOverviewContent(
                                    report = activeReport,
                                    allReports = repository.reports,
                                    onSelectReport = { selected ->
                                        report = selected
                                        selectedRoomId = selected.rooms.firstOrNull()?.id ?: ""
                                    },
                                    onSelectKindChip = { switchKindChip(it) },
                                    onSelectRoom = { openRoom(it) },
                                    onAddProperty = { showPropertyForm = true },
                                    onAddCustomRoom = { showAddRoomDialog = true },
                                    onOpenApproval = { showApproval = true },
                                    onOpenDamagesAndMeters = { showDamagesAndMeters = true },
                                    onOpenTurkeyDetails = { showTurkeyDetails = true }
                                )
                            }
                        }
                        Box(modifier = Modifier.weight(1f).fillMaxHeight()) {
                            val selectedRoom = activeReport.rooms.firstOrNull { it.id == selectedRoomId } ?: activeReport.rooms.first()
                            val moveInReport = activeReport.basedOnReportId?.let { bid -> repository.reports.firstOrNull { it.id == bid } }
                                ?: if (activeReport.kind == ReportKind.MOVE_IN) activeReport else null
                            val moveOutReport = if (activeReport.kind == ReportKind.MOVE_OUT) activeReport
                                else repository.reports.firstOrNull { it.kind == ReportKind.MOVE_OUT && it.basedOnReportId == activeReport.id }
                            ComparisonDetailCard(
                                report = activeReport,
                                room = selectedRoom,
                                moveInRoom = moveInReport?.rooms?.firstOrNull { it.name == selectedRoom.name },
                                moveOutRoom = moveOutReport?.rooms?.firstOrNull { it.name == selectedRoom.name },
                                mediaDir = mediaDir,
                                isExpanded = true,
                                onSelectRoom = { selectedRoomId = it.id },
                                onStartMoveOut = {
                                    repository.createMoveOutReport(activeReport.id)?.let { report = it }
                                }
                            )
                        }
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
                    if (activeReport != null && (destination == AppDestination.REPORT || destination == AppDestination.ROOMS)) {
                        ExtendedFloatingActionButton(
                            onClick = {
                                val nextRoom = activeReport.rooms.firstOrNull { !it.isCompleted } ?: activeReport.rooms.first()
                                tryOpenCapture(nextRoom)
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
                        AppDestination.REPORT -> {
                            if (activeReport == null) {
                                EmptyReportsPane(onCreateNew = { showPropertyForm = true })
                            } else {
                                ReportOverviewContent(
                                    report = activeReport,
                                    allReports = repository.reports,
                                    onSelectReport = { selected ->
                                        report = selected
                                        selectedRoomId = selected.rooms.firstOrNull()?.id ?: ""
                                    },
                                    onSelectKindChip = { switchKindChip(it) },
                                    onSelectRoom = { openRoom(it) },
                                    onAddProperty = { showPropertyForm = true },
                                    onAddCustomRoom = { showAddRoomDialog = true },
                                    onOpenApproval = { showApproval = true },
                                    onOpenDamagesAndMeters = { showDamagesAndMeters = true },
                                    onOpenTurkeyDetails = { showTurkeyDetails = true }
                                )
                            }
                        }
                        AppDestination.ROOMS -> {
                            if (activeReport == null) {
                                EmptyReportsPane(onCreateNew = { showPropertyForm = true })
                            } else {
                                RoomsDirectoryPane(
                                    report = activeReport,
                                    onSelectRoom = { openRoom(it) },
                                    onAddCustomRoom = { showAddRoomDialog = true }
                                )
                            }
                        }
                        AppDestination.COMPARE -> {
                            if (activeReport == null) {
                                EmptyReportsPane(onCreateNew = { showPropertyForm = true })
                            } else {
                                val selectedRoom = activeReport.rooms.firstOrNull { it.id == selectedRoomId } ?: activeReport.rooms.first()
                                val moveInReport = activeReport.basedOnReportId?.let { bid -> repository.reports.firstOrNull { it.id == bid } }
                                    ?: if (activeReport.kind == ReportKind.MOVE_IN) activeReport else null
                                val moveOutReport = if (activeReport.kind == ReportKind.MOVE_OUT) activeReport
                                    else repository.reports.firstOrNull { it.kind == ReportKind.MOVE_OUT && it.basedOnReportId == activeReport.id }
                                Box(modifier = Modifier.padding(KiraKanitSpacing.md).verticalScroll(rememberScrollState())) {
                                    ComparisonDetailCard(
                                        report = activeReport,
                                        room = selectedRoom,
                                        moveInRoom = moveInReport?.rooms?.firstOrNull { it.name == selectedRoom.name },
                                        moveOutRoom = moveOutReport?.rooms?.firstOrNull { it.name == selectedRoom.name },
                                        mediaDir = mediaDir,
                                        isExpanded = false,
                                        onSelectRoom = { selectedRoomId = it.id },
                                        onStartMoveOut = {
                                            repository.createMoveOutReport(activeReport.id)?.let { report = it }
                                        }
                                    )
                                }
                            }
                        }
                        AppDestination.SETTINGS -> {
                            SettingsPane(
                                report = activeReport,
                                cloudClient = cloudClient,
                                billingStatus = billingStatus,
                                onOpenPaywall = { showPaywallDialog = true },
                                onExportPdf = {
                                    val target = activeReport ?: return@SettingsPane
                                    val isDemo = target.id == "demo-kadikoy-giris"
                                    if (!entitlement.canExportOrShare(isDemoReport = isDemo)) {
                                        showPaywallDialog = true
                                        return@SettingsPane
                                    }
                                    val bytes = AndroidPdfReportExporter.generatePdfBytes(target, context, mediaDir)
                                    val name = AndroidPdfReportExporter.exportFilename(target, LocalDate.now().toString())
                                    val pdfFile = File(context.cacheDir, name)
                                    pdfFile.writeBytes(bytes)
                                    val uri = FileProvider.getUriForFile(context, "${context.packageName}.fileprovider", pdfFile)
                                    val share = Intent(Intent.ACTION_SEND).apply {
                                        type = "application/pdf"
                                        putExtra(Intent.EXTRA_STREAM, uri)
                                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                                    }
                                    context.startActivity(Intent.createChooser(share, "PDF Tutanak Paylaş"))
                                },
                                onSignedIn = {
                                    MediaUploadWorker.schedule(context, wifiOnly = uploadQueue.wifiOnly)
                                },
                                onDeleteAll = {
                                    MediaUploadWorker.cancelAll(context)
                                    uploadQueue.clearAll()
                                    repository.deleteAllLocalData()
                                    report = null
                                }
                            )
                        }
                    }
                }
            }
        }
    }

    if (showAddRoomDialog && activeReport != null) {
        AlertDialog(
            onDismissRequest = { showAddRoomDialog = false },
            title = { Text("Özel oda ekle") },
            text = {
                OutlinedTextField(
                    value = customRoomName,
                    onValueChange = { customRoomName = it },
                    label = { Text("Oda adı (ör. Kiler / Giyinme)") }
                )
            },
            confirmButton = {
                TextButton(
                    onClick = {
                        repository.addCustomRoom(activeReport.id, customRoomName)?.let { report = it }
                        customRoomName = ""
                        showAddRoomDialog = false
                    }
                ) { Text("Ekle") }
            },
            dismissButton = {
                TextButton(onClick = { customRoomName = ""; showAddRoomDialog = false }) { Text("Vazgeç") }
            }
        )
    }

    if (showPaywallDialog) {
        val pack = billingProducts.firstOrNull()
        AlertDialog(
            onDismissRequest = { showPaywallDialog = false },
            title = { Text("KiraKanıt Tutanak Paketi") },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Text("İlk taslak ve 2 oda çekimi ücretsizdir. Sınırsız oda, Türkçe PDF ve karşı taraf web onayı tek seferlik tutanak paketiyle açılır. Reklam yoktur.")
                    if (pack != null) {
                        val price = pack.oneTimePurchaseOfferDetails?.formattedPrice ?: ""
                        Text("Paket: ${pack.name} · $price", style = MaterialTheme.typography.titleMedium)
                    } else {
                        Text("Play Console ürünleri tanımlandığında TL fiyatı burada otomatik görünür.", style = MaterialTheme.typography.bodySmall)
                    }
                    if (!billingStatus.isNullOrBlank()) {
                        Text(billingStatus!!, style = MaterialTheme.typography.bodySmall)
                    }
                }
            },
            confirmButton = {
                TextButton(
                    onClick = {
                        if (pack != null && activity != null) {
                            billingManager.launchPurchase(activity, pack)
                        }
                        showPaywallDialog = false
                    }
                ) { Text(if (pack != null) "Satın Al" else "Tamam") }
            },
            dismissButton = {
                TextButton(onClick = { billingManager.restorePurchases() }) { Text("Satın alımları geri yükle") }
            }
        )
    }
}

@Composable
private fun RoomsDirectoryPane(
    report: InspectionReport,
    onSelectRoom: (RoomRecord) -> Unit,
    onAddCustomRoom: () -> Unit
) {
    val ext = LocalKiraKanitColors.current
    LazyColumn(
        contentPadding = PaddingValues(KiraKanitSpacing.lg),
        verticalArrangement = Arrangement.spacedBy(10.dp)
    ) {
        item {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Column {
                    Text("ODALAR · ${report.propertyLabel.uppercase()}", style = MaterialTheme.typography.labelLarge, color = ext.muted)
                    Text("${report.completedRoomCount}/${report.totalRoomCount} tamamlandı", style = MaterialTheme.typography.headlineSmall)
                }
                OutlinedButton(onClick = onAddCustomRoom) { Text("+ Oda ekle") }
            }
        }
        items(report.rooms.size) { idx ->
            val room = report.rooms[idx]
            Surface(
                color = MaterialTheme.colorScheme.surface,
                shape = RoundedCornerShape(18.dp),
                modifier = Modifier.fillMaxWidth().clickable { onSelectRoom(room) }
            ) {
                Row(
                    modifier = Modifier.fillMaxWidth().padding(16.dp),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Column(modifier = Modifier.weight(1f)) {
                        Text(room.name, style = MaterialTheme.typography.titleMedium)
                        Text(
                            if (room.isCompleted) "${room.photoCount} fotoğraf · ${room.noteCount} hasar notu"
                            else "Henüz çekilmedi · çekime başlamak için dokunun",
                            style = MaterialTheme.typography.bodySmall,
                            color = ext.muted
                        )
                    }
                    Text(
                        if (!room.isCompleted) "Eksik" else if (room.noteCount > 0) "${room.noteCount} not" else "Tamam",
                        style = MaterialTheme.typography.titleMedium,
                        color = if (room.isCompleted && room.noteCount == 0) MaterialTheme.colorScheme.primary else ext.pendingText
                    )
                }
            }
        }
        item { Spacer(Modifier.height(72.dp)) }
    }
}

@Composable
private fun OnboardingScreen(onStart: () -> Unit) {
    val ext = LocalKiraKanitColors.current
    Surface(color = MaterialTheme.colorScheme.background, modifier = Modifier.fillMaxSize()) {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(KiraKanitSpacing.xl),
            verticalArrangement = Arrangement.SpaceBetween
        ) {
            Spacer(Modifier.height(24.dp))
            Column(verticalArrangement = Arrangement.spacedBy(14.dp)) {
                Text("KiraKanıt", style = MaterialTheme.typography.displayLarge, color = MaterialTheme.colorScheme.primary)
                Text(
                    "Eve girerken taşınmazın durumunu kaydet, çıkışta düzenli ve tarihli durum kaydın hazır olsun.",
                    style = MaterialTheme.typography.headlineSmall
                )
                Text(
                    "KiraKanıt noter tasdiki veya 5070 sayılı e-imza üretmez; HMK md. 199 kapsamında takdiri delil olarak değerlendirilebilecek, SHA-256 parmak izli tarihli durum kaydı tutar.",
                    style = MaterialTheme.typography.bodyMedium,
                    color = ext.muted
                )
            }
            Button(
                onClick = onStart,
                modifier = Modifier.fillMaxWidth().height(52.dp)
            ) {
                Text("Giriş tutanağı başlat")
            }
        }
    }
}

@Composable
private fun EmptyReportsPane(onCreateNew: () -> Unit) {
    val ext = LocalKiraKanitColors.current
    Column(
        modifier = Modifier.fillMaxSize().padding(KiraKanitSpacing.xl),
        verticalArrangement = Arrangement.Center,
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        Text("Henüz tutanak yok", style = MaterialTheme.typography.headlineSmall)
        Spacer(Modifier.height(8.dp))
        Text("Yeni bir mülk ekleyerek giriş tutanağınızı başlatın.", style = MaterialTheme.typography.bodyMedium, color = ext.muted)
        Spacer(Modifier.height(16.dp))
        Button(onClick = onCreateNew) { Text("Yeni giriş tutanağı") }
    }
}

@Composable
private fun ReportOverviewContent(
    report: InspectionReport,
    allReports: List<InspectionReport>,
    onSelectReport: (InspectionReport) -> Unit,
    onSelectKindChip: (String) -> Unit,
    onSelectRoom: (RoomRecord) -> Unit,
    onAddProperty: () -> Unit,
    onAddCustomRoom: () -> Unit,
    onOpenApproval: () -> Unit,
    onOpenDamagesAndMeters: () -> Unit,
    onOpenTurkeyDetails: () -> Unit
) {
    val ext = LocalKiraKanitColors.current
    var showReportPicker by remember { mutableStateOf(false) }
    val missingNames = report.rooms.filter { !it.isCompleted }.map { it.name }
    val missingText = if (missingNames.isEmpty()) "Tüm alanlar tamamlandı" else "${missingNames.joinToString(" ve ")} kaldı"
    val selectedKindLabel = if (report.kind == ReportKind.MOVE_OUT) "Çıkış" else "Giriş"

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
                Box {
                    Column(
                        modifier = Modifier.clickable(enabled = allReports.size > 1) { showReportPicker = true }
                    ) {
                        Text(
                            if (allReports.size > 1) "TUTANAKLARIM (${allReports.size}) ▾" else "TUTANAKLARIM",
                            style = MaterialTheme.typography.labelLarge,
                            color = ext.muted
                        )
                        Text(report.propertyLabel, style = MaterialTheme.typography.displayLarge, color = MaterialTheme.colorScheme.onBackground)
                    }
                    DropdownMenu(expanded = showReportPicker, onDismissRequest = { showReportPicker = false }) {
                        allReports.forEach { item ->
                            DropdownMenuItem(
                                text = { Text("${item.propertyLabel} · ${item.kind.labelTr} v${item.version}") },
                                onClick = {
                                    onSelectReport(item)
                                    showReportPicker = false
                                }
                            )
                        }
                    }
                }
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    IconButton(
                        onClick = onAddProperty,
                        modifier = Modifier.size(48.dp).clip(CircleShape).background(ext.surfaceSubtle)
                    ) {
                        Icon(Icons.Outlined.Add, contentDescription = "Yeni mülk ekle")
                    }
                    IconButton(
                        onClick = onOpenApproval,
                        modifier = Modifier.size(48.dp).clip(CircleShape).background(ext.surfaceSubtle)
                    ) {
                        Icon(Icons.Outlined.Group, contentDescription = "Karşı tarafa gönder")
                    }
                }
            }
        }

        item {
            Row(
                modifier = Modifier.horizontalScroll(rememberScrollState()),
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                listOf("Giriş", "Çıkış", "Teslim & Depozito", "Hasar & Sayaç").forEach { label ->
                    val selected = selectedKindLabel == label
                    val shape = RoundedCornerShape(if (selected) KiraKanitRadius.chip else 10.dp)
                    Box(
                        modifier = Modifier
                            .clip(shape)
                            .background(if (selected) MaterialTheme.colorScheme.primaryContainer else MaterialTheme.colorScheme.background)
                            .then(if (!selected) Modifier.border(1.dp, MaterialTheme.colorScheme.outline, shape) else Modifier)
                            .clickable {
                                when (label) {
                                    "Hasar & Sayaç" -> onOpenDamagesAndMeters()
                                    "Teslim & Depozito" -> onOpenTurkeyDetails()
                                    else -> onSelectKindChip(label)
                                }
                            }
                            .padding(horizontal = 14.dp, vertical = 10.dp)
                    ) {
                        Text(
                            text = label,
                            style = MaterialTheme.typography.labelLarge,
                            color = if (selected) MaterialTheme.colorScheme.onPrimaryContainer else MaterialTheme.colorScheme.onBackground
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
                    modifier = Modifier.fillMaxWidth().padding(KiraKanitSpacing.xl),
                    verticalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    Text("${report.kind.labelTr} · v${report.version} · ${report.dateDisplay}", style = MaterialTheme.typography.labelLarge)
                    Text("${report.completedRoomCount} / ${report.totalRoomCount}", style = MaterialTheme.typography.headlineLarge)
                    LinearProgressIndicator(
                        progress = { report.completedRoomCount.toFloat() / report.totalRoomCount.coerceAtLeast(1) },
                        modifier = Modifier.fillMaxWidth().height(12.dp).clip(RoundedCornerShape(6.dp)),
                        color = MaterialTheme.colorScheme.primary,
                        trackColor = MaterialTheme.colorScheme.onPrimaryContainer.copy(alpha = 0.15f)
                    )
                    Text(
                        "$missingText · ${report.turkeyDetails.apartmentType.labelTr} · ${report.turkeyDetails.paintCondition.labelTr}",
                        style = MaterialTheme.typography.bodySmall
                    )
                }
            }
        }

        item {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text("Odalar", style = MaterialTheme.typography.titleLarge)
                TextButton(onClick = onAddCustomRoom) { Text("+ Oda ekle") }
            }
            Surface(color = MaterialTheme.colorScheme.surface, shape = RoundedCornerShape(KiraKanitRadius.hero)) {
                Column(modifier = Modifier.padding(horizontal = KiraKanitSpacing.lg, vertical = 4.dp)) {
                    report.rooms.forEachIndexed { idx, room ->
                        Row(
                            modifier = Modifier.fillMaxWidth().clickable { onSelectRoom(room) }.padding(vertical = 14.dp),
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
                                color = if (room.isCompleted && room.noteCount == 0) MaterialTheme.colorScheme.onSurface else ext.pendingText
                            )
                        }
                        if (idx < report.rooms.lastIndex) HorizontalDivider(color = ext.divider)
                    }
                }
            }
        }

        item { Spacer(Modifier.height(72.dp)) }
    }
}

@Composable
private fun ComparisonDetailCard(
    report: InspectionReport,
    room: RoomRecord,
    moveInRoom: RoomRecord?,
    moveOutRoom: RoomRecord?,
    mediaDir: File,
    isExpanded: Boolean,
    onSelectRoom: (RoomRecord) -> Unit,
    onStartMoveOut: () -> Unit
) {
    val ext = LocalKiraKanitColors.current
    val haptics = LocalHapticFeedback.current
    var splitRatio by remember { mutableFloatStateOf(0.5f) }
    var selectedStepKey by remember { mutableStateOf(CaptureStep.standardSteps.first().key) }

    val moveInMedia = moveInRoom?.media?.firstOrNull { it.stepKey == selectedStepKey } ?: moveInRoom?.media?.firstOrNull()
    val moveOutMedia = moveOutRoom?.media?.firstOrNull { it.stepKey == selectedStepKey } ?: moveOutRoom?.media?.firstOrNull()
    val moveInCircles = moveInMedia?.let { m -> moveInRoom?.damages?.filter { it.mediaId == m.id }?.map { it.circle } }.orEmpty()
    val moveOutCircles = moveOutMedia?.let { m -> moveOutRoom?.damages?.filter { it.mediaId == m.id }?.map { it.circle } }.orEmpty()

    val moveInBmp = remember(moveInMedia?.id) {
        moveInMedia?.let { File(mediaDir, "${it.id}.jpg").takeIf { f -> f.exists() }?.let { f -> runCatching { BitmapFactory.decodeFile(f.absolutePath) }.getOrNull() } }
    }
    val moveOutBmp = remember(moveOutMedia?.id) {
        moveOutMedia?.let { File(mediaDir, "${it.id}.jpg").takeIf { f -> f.exists() }?.let { f -> runCatching { BitmapFactory.decodeFile(f.absolutePath) }.getOrNull() } }
    }

    Surface(
        color = MaterialTheme.colorScheme.surface,
        shape = RoundedCornerShape(KiraKanitRadius.heroAndroid),
        modifier = Modifier.fillMaxWidth()
    ) {
        Column(
            modifier = Modifier.padding(KiraKanitSpacing.xl),
            verticalArrangement = Arrangement.spacedBy(KiraKanitSpacing.md)
        ) {
            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                Text("KARŞILAŞTIR · ${room.name.uppercase()}", style = MaterialTheme.typography.labelLarge, color = ext.muted)
                if (report.kind == ReportKind.MOVE_IN) {
                    TextButton(onClick = onStartMoveOut) { Text("Çıkış başlat") }
                }
            }

            // Room selector pills
            Row(
                modifier = Modifier.horizontalScroll(rememberScrollState()),
                horizontalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                report.rooms.forEach { rm ->
                    val selected = rm.id == room.id
                    Box(
                        modifier = Modifier
                            .clip(RoundedCornerShape(999.dp))
                            .background(if (selected) MaterialTheme.colorScheme.primary else ext.surfaceSubtle)
                            .clickable { onSelectRoom(rm) }
                            .padding(horizontal = 10.dp, vertical = 6.dp)
                    ) {
                        Text(rm.name, color = if (selected) Color.White else MaterialTheme.colorScheme.onSurface, style = MaterialTheme.typography.bodySmall)
                    }
                }
            }

            // Step selector pills
            Row(
                modifier = Modifier.horizontalScroll(rememberScrollState()),
                horizontalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                CaptureStep.standardSteps.forEach { step ->
                    val selected = step.key == selectedStepKey
                    Box(
                        modifier = Modifier
                            .clip(RoundedCornerShape(999.dp))
                            .background(if (selected) MaterialTheme.colorScheme.primaryContainer else MaterialTheme.colorScheme.background)
                            .clickable { selectedStepKey = step.key }
                            .padding(horizontal = 10.dp, vertical = 6.dp)
                    ) {
                        Text(step.titleTr, color = MaterialTheme.colorScheme.onSurface, style = MaterialTheme.typography.bodySmall)
                    }
                }
            }

            Text(room.damages.firstOrNull()?.note ?: "Tezgâh, sol köşe", style = MaterialTheme.typography.headlineSmall)

            if (isExpanded) {
                Row(horizontalArrangement = Arrangement.spacedBy(28.dp)) {
                    PhotoSlot(
                        label = "Giriş fotoğrafı",
                        caption = moveInMedia?.let { "Giriş · #${it.sha256.take(10)}" } ?: "Giriş · Yok",
                        bitmap = moveInBmp,
                        circles = moveInCircles,
                        modifier = Modifier.weight(1f)
                    )
                    PhotoSlot(
                        label = "Çıkış fotoğrafı",
                        caption = moveOutMedia?.let { "Çıkış · #${it.sha256.take(10)}" } ?: "Çıkış · Henüz çekilmedi",
                        bitmap = moveOutBmp,
                        circles = moveOutCircles,
                        modifier = Modifier.weight(1f)
                    )
                }
            } else {
                BoxWithConstraints(
                    modifier = Modifier
                        .fillMaxWidth()
                        .aspectRatio(4f / 3f)
                        .clip(RoundedCornerShape(18.dp))
                        .background(ext.surfaceSubtle)
                        .pointerInput(Unit) {
                            detectHorizontalDragGestures { change, _ ->
                                val prevBucket = (splitRatio * 4).toInt()
                                splitRatio = (change.position.x / size.width.coerceAtLeast(1)).coerceIn(0.08f, 0.92f)
                                if ((splitRatio * 4).toInt() != prevBucket) {
                                    haptics.performHapticFeedback(HapticFeedbackType.TextHandleMove)
                                }
                            }
                        }
                ) {
                    if (moveOutBmp != null) {
                        Image(
                            bitmap = moveOutBmp.asImageBitmap(),
                            contentDescription = "Çıkış fotoğrafı",
                            contentScale = ContentScale.Crop,
                            modifier = Modifier.fillMaxSize()
                        )
                    } else {
                        Box(modifier = Modifier.fillMaxSize(), contentAlignment = Alignment.CenterEnd) {
                            Text("Çıkış", modifier = Modifier.padding(16.dp), color = ext.muted)
                        }
                    }
                    Box(
                        modifier = Modifier
                            .fillMaxHeight()
                            .width(maxWidth * splitRatio)
                            .clip(RoundedCornerShape(topStart = 18.dp, bottomStart = 18.dp))
                            .background(MaterialTheme.colorScheme.primaryContainer),
                        contentAlignment = Alignment.CenterStart
                    ) {
                        if (moveInBmp != null) {
                            Image(
                                bitmap = moveInBmp.asImageBitmap(),
                                contentDescription = "Giriş fotoğrafı",
                                contentScale = ContentScale.Crop,
                                modifier = Modifier.fillMaxSize()
                            )
                        } else {
                            Text("Giriş (%${(splitRatio * 100).toInt()})", modifier = Modifier.padding(16.dp), color = MaterialTheme.colorScheme.onPrimaryContainer)
                        }
                    }
                    if (moveInCircles.isNotEmpty() || moveOutCircles.isNotEmpty()) {
                        Canvas(modifier = Modifier.fillMaxSize()) {
                            (moveInCircles + moveOutCircles).forEach { c ->
                                val (cx, cy, r) = c.project(size.width.toDouble(), size.height.toDouble())
                                drawCircle(color = ext.pendingDot, radius = r.toFloat(), center = Offset(cx.toFloat(), cy.toFloat()), style = Stroke(width = 4f))
                            }
                        }
                    }
                    Box(
                        modifier = Modifier
                            .fillMaxHeight()
                            .padding(start = maxWidth * splitRatio)
                            .width(3.dp)
                            .background(Color.White)
                    )
                }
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
                                color = if (dmg.existedAtMoveIn) MaterialTheme.colorScheme.primaryContainer else ext.pendingDot.copy(alpha = 0.18f),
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
                    text = "Her fotoğrafın SHA-256 parmak izi ve sunucu alış zaman kaydı tutanağa yazılır. İki tarafın onayı ve doğrulama QR kodu PDF'te yer alır.",
                    style = MaterialTheme.typography.bodySmall,
                    color = ext.muted
                )
            }
        }
    }
}

@Composable
private fun PhotoSlot(
    label: String,
    caption: String,
    bitmap: android.graphics.Bitmap?,
    circles: List<NormalizedCircle> = emptyList(),
    modifier: Modifier = Modifier
) {
    val ext = LocalKiraKanitColors.current
    Column(modifier = modifier, verticalArrangement = Arrangement.spacedBy(6.dp)) {
        Box(
            modifier = Modifier.fillMaxWidth().aspectRatio(3f / 4f).clip(RoundedCornerShape(18.dp)).background(ext.surfaceSubtle),
            contentAlignment = Alignment.Center
        ) {
            if (bitmap != null) {
                Image(
                    bitmap = bitmap.asImageBitmap(),
                    contentDescription = label,
                    contentScale = ContentScale.Crop,
                    modifier = Modifier.fillMaxSize()
                )
            } else {
                Text(label, style = MaterialTheme.typography.bodySmall, color = ext.muted)
            }
            if (circles.isNotEmpty()) {
                Canvas(modifier = Modifier.fillMaxSize()) {
                    circles.forEach { c ->
                        val (cx, cy, r) = c.project(size.width.toDouble(), size.height.toDouble())
                        drawCircle(color = ext.pendingDot.copy(alpha = 0.20f), radius = r.toFloat(), center = Offset(cx.toFloat(), cy.toFloat()))
                        drawCircle(color = ext.pendingDot, radius = r.toFloat(), center = Offset(cx.toFloat(), cy.toFloat()), style = Stroke(width = 4f))
                    }
                }
            }
        }
        Text(caption, style = MaterialTheme.typography.bodySmall, color = ext.muted)
    }
}

@Composable
private fun SettingsPane(
    report: InspectionReport?,
    cloudClient: KiraKanitServerClient,
    billingStatus: String?,
    onOpenPaywall: () -> Unit,
    onExportPdf: () -> Unit,
    onSignedIn: () -> Unit = {},
    onDeleteAll: () -> Unit
) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    var showDeleteConfirm by remember { mutableStateOf(false) }
    var showSignOutConfirm by remember { mutableStateOf(false) }
    var session by remember { mutableStateOf(cloudClient.currentSession()) }
    var email by remember { mutableStateOf("") }
    var otpCode by remember { mutableStateOf("") }
    var otpSent by remember { mutableStateOf(false) }
    var authStatus by remember { mutableStateOf<String?>(null) }

    Column(
        modifier = Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(KiraKanitSpacing.xl),
        verticalArrangement = Arrangement.spacedBy(KiraKanitSpacing.sm)
    ) {
        Text("Ayarlar", style = MaterialTheme.typography.displayLarge)
        if (report != null) {
            Button(onClick = onExportPdf, modifier = Modifier.fillMaxWidth()) {
                Text("PDF tutanak oluştur ve paylaş (${report.propertyLabel})")
            }
        }
        OutlinedButton(onClick = onOpenPaywall, modifier = Modifier.fillMaxWidth()) {
            Text("Tutanak paketi ve satın alımları geri yükle")
        }
        if (!billingStatus.isNullOrBlank()) {
            Text(billingStatus, style = MaterialTheme.typography.bodySmall, color = LocalKiraKanitColors.current.muted)
        }

        Spacer(Modifier.height(8.dp))
        Text("Bulut Hesabı (Yedekleme ve Web Onayı)", style = MaterialTheme.typography.titleLarge)
        if (session != null) {
            Text("Oturum: ${session!!.email}", style = MaterialTheme.typography.bodyMedium)
            OutlinedButton(
                onClick = { showSignOutConfirm = true },
                modifier = Modifier.fillMaxWidth()
            ) { Text("Oturumu kapat") }
        } else {
            OutlinedTextField(
                value = email,
                onValueChange = { email = it },
                enabled = !otpSent,
                label = { Text("E-posta adresiniz") },
                modifier = Modifier.fillMaxWidth()
            )
            if (!otpSent) {
                Button(
                    enabled = email.contains("@") && email.contains("."),
                    onClick = {
                        scope.launch {
                            cloudClient.sendEmailOtp(email).onSuccess {
                                otpSent = true
                                authStatus = it
                            }.onFailure { authStatus = it.message }
                        }
                    },
                    modifier = Modifier.fillMaxWidth()
                ) { Text("Tek kullanımlık giriş kodu gönder") }
            } else {
                OutlinedTextField(
                    value = otpCode,
                    onValueChange = { otpCode = it },
                    label = { Text("6 haneli doğrulama kodu") },
                    modifier = Modifier.fillMaxWidth()
                )
                Button(
                    enabled = otpCode.trim().length >= 6,
                    onClick = {
                        scope.launch {
                            cloudClient.verifyEmailOtp(email, otpCode).onSuccess {
                                session = it
                                otpSent = false
                                otpCode = ""
                                authStatus = "Giriş yapıldı: ${it.email}"
                                onSignedIn()
                            }.onFailure { authStatus = it.message }
                        }
                    },
                    modifier = Modifier.fillMaxWidth()
                ) { Text("Girişi doğrula") }
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.fillMaxWidth()) {
                    OutlinedButton(
                        onClick = {
                            scope.launch {
                                cloudClient.sendEmailOtp(email)
                                    .onSuccess { authStatus = it }
                                    .onFailure { authStatus = it.message }
                            }
                        },
                        modifier = Modifier.weight(1f)
                    ) { Text("Tekrar gönder") }
                    OutlinedButton(
                        onClick = {
                            otpSent = false
                            otpCode = ""
                            authStatus = null
                        },
                        modifier = Modifier.weight(1f)
                    ) { Text("E-posta değiştir") }
                }
            }
        }
        if (authStatus != null) {
            Text(authStatus!!, style = MaterialTheme.typography.bodySmall, color = LocalKiraKanitColors.current.muted)
        }

        Spacer(Modifier.height(8.dp))
        Text("Depolama: Önce cihaz (Yerel) · Sunucu: Türkiye (kirakanit.kutluhangil.dev)", style = MaterialTheme.typography.bodyMedium)
        OutlinedButton(
            onClick = {
                val intent = Intent(Intent.ACTION_VIEW, Uri.parse("https://kirakanit.kutluhangil.dev/gizlilik"))
                context.startActivity(intent)
            },
            modifier = Modifier.fillMaxWidth()
        ) { Text("Gizlilik Politikası ve KVKK") }
        Text(
            "KiraKanıt hukuki görüş, noter tasdiki veya 5070 sayılı e-imza/zaman damgası üretmez; HMK md. 199 kapsamında takdiri delil olarak değerlendirilebilecek, SHA-256 parmak izli tarihli durum kaydı tutar.",
            style = MaterialTheme.typography.bodySmall,
            color = LocalKiraKanitColors.current.muted
        )
        Spacer(Modifier.height(8.dp))
        OutlinedButton(onClick = { showDeleteConfirm = true }, modifier = Modifier.fillMaxWidth()) {
            Text(if (session != null) "Hesabı ve tüm kayıtları kalıcı olarak sil" else "Cihazdaki yerel kayıtları sil")
        }
    }

    if (showSignOutConfirm) {
        AlertDialog(
            onDismissRequest = { showSignOutConfirm = false },
            title = { Text("Oturumu kapat?") },
            text = { Text("Başka bir hesapla karışmaması için oturum sunucuda sonlandırılır, bekleyen yüklemeler ve cihazdaki yerel kayıtlar temizlenir.") },
            confirmButton = {
                TextButton(onClick = {
                    scope.launch {
                        cloudClient.signOutRemote()
                        session = null
                        onDeleteAll()
                        authStatus = "Oturum kapatıldı ve cihaz temizlendi."
                        showSignOutConfirm = false
                    }
                }) { Text("Oturumu kapat") }
            },
            dismissButton = { TextButton(onClick = { showSignOutConfirm = false }) { Text("Vazgeç") } }
        )
    }

    if (showDeleteConfirm) {
        AlertDialog(
            onDismissRequest = { showDeleteConfirm = false },
            title = { Text(if (session != null) "Hesap ve tüm kayıtlar silinsin mi?" else "Yerel kayıtlar silinsin mi?") },
            text = {
                Text(
                    if (session != null) {
                        "Sunucudaki hesabınız, tüm fotoğraf/videolarınız ve cihazdaki yerel tutanaklar kalıcı olarak silinir."
                    } else {
                        "Cihazdaki tüm yerel tutanaklar silinir. Sunucu verilerinizi silmek için önce giriş yapın."
                    }
                )
            },
            confirmButton = {
                TextButton(onClick = {
                    scope.launch {
                        if (session != null) {
                            cloudClient.deleteCloudAccount().onSuccess {
                                session = null
                                onDeleteAll()
                                authStatus = "Sunucu hesabı ve tüm kayıtlar kalıcı olarak silindi."
                                showDeleteConfirm = false
                            }.onFailure { err ->
                                authStatus = "Sunucu hesabı silinemedi: ${err.message}"
                                showDeleteConfirm = false
                            }
                        } else {
                            onDeleteAll()
                            authStatus = "Yerel kayıtlar silindi."
                            showDeleteConfirm = false
                        }
                    }
                }) { Text("Kalıcı olarak sil") }
            },
            dismissButton = { TextButton(onClick = { showDeleteConfirm = false }) { Text("Vazgeç") } }
        )
    }
}
