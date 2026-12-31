package dev.kutluhangil.kirakanit.data

import android.content.Context
import androidx.work.Constraints
import androidx.work.CoroutineWorker
import androidx.work.ExistingWorkPolicy
import androidx.work.NetworkType
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONObject
import java.io.File
import java.net.HttpURLConnection
import java.net.URL

data class ServerUploadConfig(
    val baseUrl: String,
    val accessToken: String
)

class ServerMediaUploader(
    private val config: ServerUploadConfig,
    private val mediaDir: File
) : MediaUploadTransport {
    override fun upload(job: UploadJob): Result<String> {
        val mediaFile = File(mediaDir, "${job.mediaId}.jpg").takeIf { it.exists() }
            ?: File(mediaDir, "${job.mediaId}.mp4").takeIf { it.exists() }
            ?: return Result.failure(IllegalStateException("Medya dosyası bulunamadı"))

        return runCatching {
            val endpoint = URL("${config.baseUrl.trimEnd('/')}/api/v1/media/upload")
            val conn = (endpoint.openConnection() as HttpURLConnection).apply {
                requestMethod = "POST"
                doOutput = true
                // Stream directly without buffering 50 MB videos in JVM heap
                setFixedLengthStreamingMode(mediaFile.length())
                connectTimeout = 15_000
                readTimeout = 60_000
                setRequestProperty("Authorization", "Bearer ${config.accessToken}")
                setRequestProperty("x-kirakanit-report-id", job.reportId)
                setRequestProperty("x-kirakanit-filename", mediaFile.name)
                setRequestProperty("x-kirakanit-sha256", job.sha256)
                setRequestProperty(
                    "Content-Type",
                    if (mediaFile.name.endsWith(".mp4")) "video/mp4" else "image/jpeg"
                )
            }
            conn.outputStream.use { out ->
                mediaFile.inputStream().use { input -> input.copyTo(out) }
            }
            val code = conn.responseCode
            val stream = if (code in 200..299) conn.inputStream else conn.errorStream
            val text = stream?.bufferedReader()?.use { it.readText() }.orEmpty()
            conn.disconnect()
            if (code !in 200..299) {
                error("Sunucu hatası ($code): $text")
            }
            runCatching { JSONObject(text).optString("received_at_server", "") }.getOrDefault("")
        }
    }
}

class MediaUploadWorker(
    appContext: Context,
    workerParams: WorkerParameters
) : CoroutineWorker(appContext, workerParams) {

    override suspend fun doWork(): Result = withContext(Dispatchers.IO) {
        val queueFile = File(applicationContext.filesDir, "upload-queue-v1.json")
        val mediaDir = File(applicationContext.filesDir, "media")
        val queue = UploadQueueManager(queueFile)
        if (queue.pendingCount == 0) return@withContext Result.success()

        val client = KiraKanitServerClient(applicationContext)
        val session = client.currentSession() ?: return@withContext Result.success()

        val uploader = ServerMediaUploader(
            config = ServerUploadConfig(client.baseUrl, session.accessToken),
            mediaDir = mediaDir
        )
        queue.processQueue(uploader)

        // Reflect completed uploads in persisted ReportRepository
        val completed = queue.jobs.filter { it.state == UploadJobState.COMPLETED && !it.serverReceivedAt.isNullOrBlank() }
        if (completed.isNotEmpty()) {
            val repo = ReportRepository(
                storageFile = File(applicationContext.filesDir, "kirakanit-store-v1.json"),
                mediaDir = mediaDir
            )
            completed.forEach { job ->
                repo.markMediaUploaded(job.reportId, job.mediaId, job.serverReceivedAt ?: "")
            }
        }

        // Only retry if retryable jobs remain under MAX_ATTEMPTS
        if (queue.pendingCount > 0) Result.retry() else Result.success()
    }

    companion object {
        private const val UNIQUE_WORK_NAME = "kirakanit_media_upload"

        fun schedule(context: Context, wifiOnly: Boolean = true) {
            val constraints = Constraints.Builder()
                .setRequiredNetworkType(if (wifiOnly) NetworkType.UNMETERED else NetworkType.CONNECTED)
                .build()
            val req = OneTimeWorkRequestBuilder<MediaUploadWorker>()
                .setConstraints(constraints)
                .build()
            WorkManager.getInstance(context)
                .enqueueUniqueWork(UNIQUE_WORK_NAME, ExistingWorkPolicy.KEEP, req)
        }

        fun cancelAll(context: Context) {
            WorkManager.getInstance(context).cancelUniqueWork(UNIQUE_WORK_NAME)
        }
    }
}
