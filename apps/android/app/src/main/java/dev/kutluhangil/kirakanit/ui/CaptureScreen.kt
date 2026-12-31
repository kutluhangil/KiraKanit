package dev.kutluhangil.kirakanit.ui

import android.Manifest
import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.net.Uri
import android.provider.MediaStore
import android.provider.Settings
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageCapture
import androidx.camera.core.ImageCaptureException
import androidx.camera.view.CameraController
import androidx.camera.view.LifecycleCameraController
import androidx.camera.view.PreviewView
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.CenterFocusStrong
import androidx.compose.material.icons.rounded.Close
import androidx.compose.material.icons.rounded.Layers
import androidx.compose.material.icons.rounded.LayersClear
import androidx.compose.material.icons.rounded.PhotoLibrary
import androidx.compose.material.icons.rounded.Videocam
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.produceState
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.viewinterop.AndroidView
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.compose.LifecycleEventEffect
import androidx.lifecycle.compose.LocalLifecycleOwner
import androidx.window.layout.FoldingFeature
import androidx.window.layout.WindowInfoTracker
import dev.kutluhangil.kirakanit.R
import dev.kutluhangil.kirakanit.core.designsystem.KK
import dev.kutluhangil.kirakanit.core.designsystem.KiraKanitModelColors
import dev.kutluhangil.kirakanit.core.designsystem.KiraKanitRadius
import dev.kutluhangil.kirakanit.core.designsystem.KiraKanitSpacing
import dev.kutluhangil.kirakanit.core.integrity.CaptureStep
import dev.kutluhangil.kirakanit.data.InspectionReport
import dev.kutluhangil.kirakanit.data.MediaRecord
import dev.kutluhangil.kirakanit.data.RoomRecord
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext
import java.io.ByteArrayOutputStream
import java.io.File
import java.security.MessageDigest
import kotlin.coroutines.resume

private const val MAX_VIDEO_SECONDS = 30
private const val MAX_VIDEO_BYTES = 45L * 1024 * 1024

@Composable
fun CaptureScreen(state: AppState, report: InspectionReport, room: RoomRecord) {
    val context = LocalContext.current
    val owner = LocalLifecycleOwner.current
    val scope = rememberCoroutineScope()
    val haptics = LocalHapticFeedback.current
    val repository = state.container.repository
    val steps = CaptureStep.standardSteps
    val isStill = KK.reducedMotion

    var stepIndex by rememberSaveable { mutableIntStateOf(0) }
    val step = steps[stepIndex]
    var error by remember { mutableStateOf<Int?>(null) }
    var isBusy by remember { mutableStateOf(false) }
    var showsGhost by rememberSaveable { mutableStateOf(true) }
    var videoPath by rememberSaveable { mutableStateOf<String?>(null) }
    val flash = remember { Animatable(0f) }

    fun granted() = ContextCompat.checkSelfPermission(context, Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED
    var hasPermission by remember { mutableStateOf(granted()) }
    var wasAsked by rememberSaveable { mutableStateOf(false) }
    val askPermission = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) {
        hasPermission = it
        wasAsked = true
    }
    LaunchedEffect(Unit) { if (!hasPermission && !wasAsked) askPermission.launch(Manifest.permission.CAMERA) }
    LifecycleEventEffect(Lifecycle.Event.ON_RESUME) { hasPermission = granted() }

    val hasCamera = remember { context.packageManager.hasSystemFeature(PackageManager.FEATURE_CAMERA_ANY) }
    val camera = remember {
        LifecycleCameraController(context).apply {
            setEnabledUseCases(CameraController.IMAGE_CAPTURE)
            imageCaptureMode = ImageCapture.CAPTURE_MODE_MAXIMIZE_QUALITY
        }
    }
    DisposableEffect(hasPermission, owner) {
        if (hasPermission && hasCamera) {
            camera.initializationFuture.addListener({
                runCatching {
                    if (!camera.hasCamera(CameraSelector.DEFAULT_BACK_CAMERA)) camera.cameraSelector = CameraSelector.DEFAULT_FRONT_CAMERA
                }
            }, ContextCompat.getMainExecutor(context))
            camera.bindToLifecycle(owner)
        }
        onDispose { camera.unbind() }
    }

    fun finish(saved: Pair<InspectionReport, MediaRecord>?) {
        if (saved == null) {
            error = R.string.error_photo_save
            return
        }
        haptics.performHapticFeedback(HapticFeedbackType.Confirm)
        state.enqueueUpload(saved.first, saved.second)
        if (stepIndex < steps.lastIndex) stepIndex++
    }

    fun takePhoto() {
        if (!hasCamera) {
            error = R.string.error_no_camera
            return
        }
        isBusy = true
        scope.launch {
            val bytes = camera.takeJpeg(ContextCompat.getMainExecutor(context))
            isBusy = false
            if (bytes == null) {
                error = R.string.error_photo_take
                return@launch
            }
            finish(repository.addCapturedMedia(report.id, room.id, step.key, bytes))
            if (!isStill) {
                flash.snapTo(0.85f)
                flash.animateTo(0f, tween(350))
            }
        }
    }

    val pickPhoto = rememberLauncherForActivityResult(ActivityResultContracts.PickVisualMedia()) { uri ->
        if (uri == null) return@rememberLauncherForActivityResult
        scope.launch {
            val bytes = context.readJpeg(uri)
            if (bytes == null) error = R.string.error_photo_load
            else finish(repository.addCapturedMedia(report.id, room.id, step.key, bytes))
        }
    }
    val recordVideo = rememberLauncherForActivityResult(ActivityResultContracts.StartActivityForResult()) { result ->
        val file = videoPath?.let(::File)
        videoPath = null
        if (file == null || result.resultCode != Activity.RESULT_OK || file.length() == 0L) {
            file?.delete()
            return@rememberLauncherForActivityResult
        }
        scope.launch {
            val sha256 = withContext(Dispatchers.IO) { file.sha256() }
            finish(repository.addCapturedVideoFile(report.id, room.id, step.key, file, sha256))
            file.delete()
        }
    }

    fun startVideo() {
        if (!hasCamera) {
            error = R.string.error_no_camera
            return
        }
        // The system camera refuses to open for an app whose own camera permission is off.
        if (!hasPermission) {
            askPermission.launch(Manifest.permission.CAMERA)
            return
        }
        val file = File(context.cacheDir, "video-${System.currentTimeMillis()}.mp4")
        val uri = FileProvider.getUriForFile(context, "${context.packageName}.fileprovider", file)
        val intent = Intent(MediaStore.ACTION_VIDEO_CAPTURE)
            .putExtra(MediaStore.EXTRA_OUTPUT, uri)
            .putExtra(MediaStore.EXTRA_DURATION_LIMIT, MAX_VIDEO_SECONDS)
            .putExtra(MediaStore.EXTRA_SIZE_LIMIT, MAX_VIDEO_BYTES)
            .addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION or Intent.FLAG_GRANT_READ_URI_PERMISSION)
        videoPath = file.path
        try {
            recordVideo.launch(intent)
        } catch (_: ActivityNotFoundException) {
            videoPath = null
            error = R.string.error_no_camera
        }
    }

    val ghost = rememberPhoto(remember(report, room.name, step.key) { repository.ghostOverlayFile(report.id, room.name, step.key) }, 1000)
    val isTabletop by produceState(false) {
        WindowInfoTracker.getOrCreate(context).windowLayoutInfo(context).collect { info ->
            value = info.displayFeatures.filterIsInstance<FoldingFeature>()
                .any { it.state == FoldingFeature.State.HALF_OPENED && it.orientation == FoldingFeature.Orientation.HORIZONTAL }
        }
    }

    val viewfinder: @Composable (Modifier) -> Unit = { modifier ->
        Viewfinder(modifier, camera, hasPermission && hasCamera, wasAsked && !hasPermission, room, step, ghost.takeIf { showsGhost }, flash.value)
    }
    val controls: @Composable (Modifier) -> Unit = { modifier ->
        Controls(
            room, stepIndex, steps, isBusy || (wasAsked && !hasPermission), modifier,
            onStep = { stepIndex = it },
            onShutter = ::takePhoto,
            onLibrary = { pickPhoto.launch(PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly)) },
            onVideo = ::startVideo,
            onMark = { state.open(Screen.Annotate(room.id, it.id)) }
        )
    }

    BoxWithConstraints(Modifier.fillMaxSize().background(KK.colors.bg)) {
        when {
            // Half-folded on a table: picture on the upright half, controls on the flat half.
            isTabletop -> Column {
                viewfinder(Modifier.weight(1f))
                controls(Modifier.weight(1f).fillMaxWidth())
            }
            maxWidth > maxHeight -> Row {
                viewfinder(Modifier.weight(1f).fillMaxHeight())
                controls(Modifier.width(360.dp).fillMaxHeight())
            }
            else -> Column {
                viewfinder(Modifier.weight(1f))
                controls(Modifier.fillMaxWidth())
            }
        }
        Row(
            Modifier
                .fillMaxWidth()
                .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Top + WindowInsetsSides.Horizontal))
                .padding(KiraKanitSpacing.sm)
        ) {
            RoundIconButton(Icons.Rounded.Close, stringResource(R.string.action_close), state::back)
            if (ghost != null) {
                Box(Modifier.width(KiraKanitSpacing.sm))
                RoundIconButton(
                    if (showsGhost) Icons.Rounded.Layers else Icons.Rounded.LayersClear,
                    stringResource(if (showsGhost) R.string.ghost_hide else R.string.ghost_show),
                    { showsGhost = !showsGhost }
                )
            }
        }
    }
    error?.let {
        MaketDialog(
            stringResource(R.string.error_title), stringResource(it), stringResource(R.string.action_ok),
            onConfirm = { error = null }, onDismiss = { error = null }
        )
    }
}

@Composable
private fun Viewfinder(
    modifier: Modifier,
    camera: LifecycleCameraController,
    isLive: Boolean,
    isDenied: Boolean,
    room: RoomRecord,
    step: CaptureStep,
    ghost: Bitmap?,
    flash: Float
) {
    Box(
        modifier
            .clip(RoundedCornerShape(bottomStart = KiraKanitRadius.card, bottomEnd = KiraKanitRadius.card))
            .background(KiraKanitModelColors.ink),
        contentAlignment = Alignment.Center
    ) {
        if (isLive) {
            AndroidView(
                { context ->
                    PreviewView(context).apply {
                        implementationMode = PreviewView.ImplementationMode.COMPATIBLE
                        scaleType = PreviewView.ScaleType.FILL_CENTER
                        controller = camera
                    }
                },
                Modifier.fillMaxSize()
            )
        } else if (!isDenied) {
            SamplePhoto(room, MediaRecord(id = "", roomId = room.id, stepKey = step.key, sha256 = ""), Modifier.fillMaxSize())
        }
        // On move-out the move-in photo of the same step lies over the picture to match the angle.
        if (ghost != null) Image(ghost.asImageBitmap(), null, Modifier.fillMaxSize().alpha(0.3f), contentScale = ContentScale.Crop)
        FrameCorners(
            Modifier
                .fillMaxSize()
                .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Top + WindowInsetsSides.Horizontal))
                .padding(26.dp, 72.dp, 26.dp, 26.dp)
        )
        if (isDenied) DeniedNotice()
        if (flash > 0f) Box(Modifier.fillMaxSize().graphicsLayer { alpha = flash }.background(Color.White))
    }
}

@Composable
private fun DeniedNotice() {
    val context = LocalContext.current
    MaketCard(Modifier.padding(KiraKanitSpacing.xl)) {
        Text(stringResource(R.string.camera_denied_title), style = KK.type.title)
        Text(stringResource(R.string.camera_denied_message), style = KK.type.body)
        MaketButton(stringResource(R.string.action_open_settings), {
            context.startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", context.packageName, null)))
        }, tone = ButtonTone.INK)
    }
}

@Composable
private fun FrameCorners(modifier: Modifier) = Canvas(modifier) {
    val arm = size.minDimension * 0.12f
    val path = Path()
    for ((corner, x, y) in listOf(
        Triple(Offset.Zero, 1, 1),
        Triple(Offset(size.width, 0f), -1, 1),
        Triple(Offset(size.width, size.height), -1, -1),
        Triple(Offset(0f, size.height), 1, -1)
    )) {
        path.moveTo(corner.x + arm * x, corner.y)
        path.lineTo(corner.x, corner.y)
        path.lineTo(corner.x, corner.y + arm * y)
    }
    drawPath(path, Color.White, style = Stroke(4.dp.toPx(), cap = StrokeCap.Round, join = StrokeJoin.Round))
}

@Composable
private fun Controls(
    room: RoomRecord,
    stepIndex: Int,
    steps: List<CaptureStep>,
    isShutterOff: Boolean,
    modifier: Modifier,
    onStep: (Int) -> Unit,
    onShutter: () -> Unit,
    onLibrary: () -> Unit,
    onVideo: () -> Unit,
    onMark: (MediaRecord) -> Unit
) {
    val text = stepText(steps[stepIndex].key)
    Column(
        modifier
            .verticalScroll(rememberScrollState())
            .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Bottom + WindowInsetsSides.End))
            .padding(KiraKanitSpacing.lg),
        verticalArrangement = Arrangement.spacedBy(KiraKanitSpacing.sm, Alignment.CenterVertically),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        Muted(stringResource(R.string.capture_step, roomLabel(room.name), stepIndex + 1, steps.size), onGround = true)
        Text(stringResource(text.title), style = KK.type.title, textAlign = TextAlign.Center)
        Text(stringResource(text.hint), style = KK.type.callout, textAlign = TextAlign.Center)
        StepBar(room, stepIndex, steps, onStep)
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
            SideButton(stringResource(R.string.capture_library), Icons.Rounded.PhotoLibrary, onLibrary)
            val shutterLabel = stringResource(R.string.capture_shutter)
            Box(
                Modifier
                    .size(82.dp)
                    .alpha(if (isShutterOff) 0.45f else 1f)
                    .pressable(CircleShape, !isShutterOff, onClick = onShutter)
                    .semantics { contentDescription = shutterLabel }
                    .background(KK.colors.surface)
                    .padding(7.dp)
                    .background(KK.colors.action, CircleShape)
            )
            SideButton(stringResource(R.string.capture_video), Icons.Rounded.Videocam, onVideo)
        }
        room.media.lastOrNull { it.kind != "video" }?.let { last ->
            MaketButton(stringResource(R.string.action_mark_damage), { onMark(last) }, tone = ButtonTone.QUIET, icon = Icons.Rounded.CenterFocusStrong)
        }
    }
}

@Composable
private fun StepBar(room: RoomRecord, stepIndex: Int, steps: List<CaptureStep>, onStep: (Int) -> Unit) {
    val shape = RoundedCornerShape(5.dp)
    Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
        steps.forEachIndexed { index, step ->
            val isDone = room.media.any { it.stepKey == step.key }
            val title = stringResource(stepText(step.key).title)
            val status = stringResource(if (isDone) R.string.badge_done else R.string.badge_missing)
            Box(
                Modifier
                    .weight(1f)
                    .heightIn(min = 48.dp)
                    .selectable(index == stepIndex, role = Role.Tab) { onStep(index) }
                    .semantics {
                        contentDescription = title
                        stateDescription = status
                    },
                contentAlignment = Alignment.Center
            ) {
                Box(
                    Modifier
                        .fillMaxWidth()
                        .height(14.dp)
                        .background(if (isDone) KK.colors.primary else KK.colors.surface, shape)
                        .border(3.dp, if (index == stepIndex) KK.colors.action else Color.Transparent, shape)
                )
            }
        }
    }
}

@Composable
private fun SideButton(title: String, icon: ImageVector, onClick: () -> Unit) = Column(
    Modifier.pressable(ControlShape, onClick = onClick).size(width = 88.dp, height = 64.dp),
    verticalArrangement = Arrangement.spacedBy(4.dp, Alignment.CenterVertically),
    horizontalAlignment = Alignment.CenterHorizontally
) {
    Icon(icon, null, Modifier.size(24.dp))
    Text(title, style = KK.type.micro)
}

private suspend fun LifecycleCameraController.takeJpeg(executor: java.util.concurrent.Executor): ByteArray? = suspendCancellableCoroutine { next ->
    val buffer = ByteArrayOutputStream()
    val callback = object : ImageCapture.OnImageSavedCallback {
        override fun onImageSaved(result: ImageCapture.OutputFileResults) = next.resume(buffer.toByteArray().takeIf { it.isNotEmpty() })
        override fun onError(exception: ImageCaptureException) = next.resume(null)
    }
    runCatching { takePicture(ImageCapture.OutputFileOptions.Builder(buffer).build(), executor, callback) }
        .onFailure { if (next.isActive) next.resume(null) }
}

private fun File.sha256(): String {
    val digest = MessageDigest.getInstance("SHA-256")
    inputStream().use { stream ->
        val buffer = ByteArray(64 * 1024)
        while (true) {
            val count = stream.read(buffer)
            if (count < 0) break
            digest.update(buffer, 0, count)
        }
    }
    return digest.digest().joinToString("") { "%02x".format(it) }
}
