package dev.kutluhangil.kirakanit.data

import kotlinx.serialization.Serializable
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json
import java.io.File
import java.util.UUID

@Serializable
enum class UploadJobState {
    PENDING,
    UPLOADING,
    FAILED,
    COMPLETED
}

@Serializable
data class UploadJob(
    val id: String = UUID.randomUUID().toString(),
    val reportId: String,
    val mediaId: String,
    val sha256: String,
    val attemptCount: Int = 0,
    val state: UploadJobState = UploadJobState.PENDING,
    val lastError: String? = null,
    val serverReceivedAt: String? = null
)

fun interface MediaUploadTransport {
    fun upload(job: UploadJob): Result<String>
}

class UploadQueueManager(private val stateFile: File? = null) {
    private val json = Json { ignoreUnknownKeys = true }
    private val _jobs: MutableList<UploadJob> = loadInitial()
    val jobs: List<UploadJob> get() = _jobs.toList()
    var wifiOnly: Boolean = true

    private fun loadInitial(): MutableList<UploadJob> {
        val file = stateFile ?: return mutableListOf()
        if (file.exists()) {
            return runCatching {
                json.decodeFromString<List<UploadJob>>(file.readText(Charsets.UTF_8)).toMutableList()
            }.getOrDefault(mutableListOf())
        }
        return mutableListOf()
    }

    fun enqueue(reportId: String, media: MediaRecord) {
        if (_jobs.any { it.mediaId == media.id }) return
        _jobs.add(UploadJob(reportId = reportId, mediaId = media.id, sha256 = media.sha256))
        persist()
    }

    fun processQueue(transport: MediaUploadTransport) {
        for (i in _jobs.indices) {
            val current = _jobs[i]
            if (current.state != UploadJobState.PENDING && current.state != UploadJobState.FAILED) continue
            val started = current.copy(state = UploadJobState.UPLOADING, attemptCount = current.attemptCount + 1)
            _jobs[i] = started
            persist()

            val result = transport.upload(started)
            _jobs[i] = if (result.isSuccess) {
                started.copy(state = UploadJobState.COMPLETED, lastError = null, serverReceivedAt = result.getOrNull())
            } else {
                started.copy(state = UploadJobState.FAILED, lastError = result.exceptionOrNull()?.message ?: "Ağ hatası")
            }
            persist()
        }
    }

    val pendingCount: Int get() = _jobs.count { it.state != UploadJobState.COMPLETED }

    private fun persist() {
        stateFile?.writeText(json.encodeToString(_jobs), Charsets.UTF_8)
    }
}
