package dev.kutluhangil.kirakanit.ui

import android.graphics.Bitmap
import android.graphics.pdf.PdfRenderer
import android.os.ParcelFileDescriptor
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.asPaddingValues
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.navigationBars
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.produceState
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import dev.kutluhangil.kirakanit.R
import dev.kutluhangil.kirakanit.core.designsystem.KK
import dev.kutluhangil.kirakanit.data.InspectionReport
import dev.kutluhangil.kirakanit.pdf.AndroidPdfReportExporter
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext
import java.io.File

/** Pages are drawn one at a time; [PdfRenderer] allows a single open page. */
private class PdfPages(file: File) : AutoCloseable {
    private val renderer = PdfRenderer(ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY))
    private val lock = Mutex()
    private var isClosed = false
    val count = renderer.pageCount

    suspend fun page(index: Int, width: Int): Bitmap? = withContext(Dispatchers.IO) {
        lock.withLock {
            if (isClosed) return@withLock null
            renderer.openPage(index).use { page ->
                Bitmap.createBitmap(width, width * page.height / page.width, Bitmap.Config.ARGB_8888).also {
                    it.eraseColor(android.graphics.Color.WHITE)
                    page.render(it, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                }
            }
        }
    }

    override fun close() {
        // Waits for a page that is being drawn; closing under it would crash.
        kotlinx.coroutines.runBlocking {
            lock.withLock {
                if (isClosed) return@withLock
                isClosed = true
                renderer.close()
            }
        }
    }
}

@Composable
fun PdfScreen(state: AppState, report: InspectionReport) {
    val context = LocalContext.current
    var file by remember { mutableStateOf<File?>(null) }
    var pages by remember { mutableStateOf<PdfPages?>(null) }
    var hasFailed by remember { mutableStateOf(false) }
    LaunchedEffect(report) {
        runCatching {
            withContext(Dispatchers.IO) {
                AndroidPdfReportExporter.export(context, report, state.container.repository, state.container.server.baseUrl).let { it to PdfPages(it) }
            }
        }.onSuccess { (built, opened) ->
            file = built
            pages = opened
        }.onFailure { hasFailed = true }
    }
    DisposableEffect(pages) {
        val opened = pages
        onDispose { opened?.close() }
    }

    PageFrame(
        stringResource(R.string.pdf_title), state::back,
        actionLabel = file?.let { stringResource(R.string.action_share) },
        onAction = { file?.let { context.shareFile(it, "application/pdf") } }
    ) {
        val opened = pages
        if (opened == null) {
            Column(
                Modifier.fillMaxSize(),
                verticalArrangement = Arrangement.spacedBy(16.dp, Alignment.CenterVertically),
                horizontalAlignment = Alignment.CenterHorizontally
            ) {
                if (!hasFailed) CircularProgressIndicator(color = KK.colors.action)
                Text(stringResource(if (hasFailed) R.string.error_export else R.string.pdf_working), style = KK.type.body)
            }
            return@PageFrame
        }
        val preview = stringResource(R.string.pdf_preview)
        LazyColumn(
            Modifier.fillMaxSize(),
            contentPadding = PaddingValues(12.dp, 4.dp, 12.dp, WindowInsets.navigationBars.asPaddingValues().calculateBottomPadding() + 12.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp),
            horizontalAlignment = Alignment.CenterHorizontally
        ) {
            items(opened.count) { index ->
                val bitmap by produceState<Bitmap?>(null, opened, index) { value = opened.page(index, 1240) }
                Box(
                    Modifier
                        .widthIn(max = 720.dp)
                        .fillMaxWidth()
                        .aspectRatio(595f / 842f)
                        .background(Color.White)
                        .semantics { contentDescription = "$preview ${index + 1}/${opened.count}" }
                ) { bitmap?.let { Image(it.asImageBitmap(), null, Modifier.fillMaxSize()) } }
            }
        }
    }
}
