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
import java.io.File
import java.net.HttpURLConnection
import java.net.URL

data class SupabaseConfig(
    val projectUrl: String,
    val anonKey: String,
    val accessToken: String,
    val ownerId: String
)

class SupabaseMediaUploader(
    private val config: SupabaseConfig,
    private val mediaDir: File
) : MediaUploadTransport {
    override fun upload(job: UploadJob): Result<String> {
        val mediaFile = File(mediaDir, "${job.mediaId}.jpg").takeIf { it.exists() }
            ?: File(mediaDir, "${job.mediaId}.mp4").takeIf { it.exists() }
            ?: return Result.failure(IllegalStateException("Medya dosyası bulunamadı"))

        return runCatching {
            val endpoint = URL("${config.projectUrl.trimEnd('/')}/storage/v1/object/report-media/${config.ownerId}/${job.reportId}/${mediaFile.name}")
            val conn = (endpoint.openConnection() as HttpURLConnection).apply {
                requestMethod = "POST"
                doOutput = true
                connectTimeout = 15_000
                readTimeout = 30_000
                setRequestProperty("Authorization", "Bearer ${config.accessToken}")
                setRequestProperty("apikey", config.anonKey)
                setRequestProperty("x-upsert", "true")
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
            val serverDate = conn.getHeaderField("Date") ?: ""
            conn.disconnect()
            if (code !in 200..299) {
                error("Sunucu hatası ($code)")
            }
            serverDate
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

        val prefs = applicationContext.getSharedPreferences("kirakanit_cloud", Context.MODE_PRIVATE)
        val url = prefs.getString("supabase_url", null).orEmpty()
        val anonKey = prefs.getString("supabase_anon_key", null).orEmpty()
        val token = prefs.getString("access_token", null).orEmpty()
        val ownerId = prefs.getString("owner_id", null).orEmpty()
        if (url.isBlank() || anonKey.isBlank() || token.isBlank() || ownerId.isBlank()) {
            // Local-only mode: do not spin retries until user signs in
            return@withContext Result.success()
        }

        val uploader = SupabaseMediaUploader(
            config = SupabaseConfig(url, anonKey, token, ownerId),
            mediaDir = mediaDir
        )
        queue.processQueue(uploader)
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
    }
}
