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
    companion object {
        const val MAX_ATTEMPTS = 5
    }

    private val json = Json { ignoreUnknownKeys = true }
    private val _jobs: MutableList<UploadJob> = loadInitial()
    val jobs: List<UploadJob> get() = _jobs.toList()
    var wifiOnly: Boolean = true

    private fun loadInitial(): MutableList<UploadJob> {
        val file = stateFile ?: return mutableListOf()
        if (file.exists()) {
            val loaded = runCatching {
                json.decodeFromString<List<UploadJob>>(file.readText(Charsets.UTF_8))
            }.getOrNull()
            if (loaded != null) {
                // Recover jobs interrupted mid-upload by crash/process death
                return loaded.map { job ->
                    if (job.state == UploadJobState.UPLOADING) job.copy(state = UploadJobState.PENDING) else job
                }.toMutableList()
            }
        }
        return mutableListOf()
    }

    fun enqueue(reportId: String, media: MediaRecord) {
        if (_jobs.any { it.mediaId == media.id }) return
        _jobs.add(UploadJob(reportId = reportId, mediaId = media.id, sha256 = media.sha256))
        persist()
    }

    fun clearAll() {
        _jobs.clear()
        stateFile?.delete()
    }

    fun processQueue(transport: MediaUploadTransport) {
        val targetIds = _jobs
            .filter {
                (it.state == UploadJobState.PENDING || it.state == UploadJobState.FAILED) &&
                    it.attemptCount < MAX_ATTEMPTS
            }
            .map { it.id }

        for (jobId in targetIds) {
            val idx = _jobs.indexOfFirst { it.id == jobId }
            if (idx < 0) continue
            val current = _jobs[idx]
            val started = current.copy(state = UploadJobState.UPLOADING, attemptCount = current.attemptCount + 1)
            _jobs[idx] = started
            persist()

            val result = transport.upload(started)
            val endIdx = _jobs.indexOfFirst { it.id == jobId }
            if (endIdx < 0) continue
            _jobs[endIdx] = if (result.isSuccess) {
                started.copy(state = UploadJobState.COMPLETED, lastError = null, serverReceivedAt = result.getOrNull())
            } else {
                started.copy(state = UploadJobState.FAILED, lastError = result.exceptionOrNull()?.message ?: "Ağ hatası")
            }
            persist()
        }
    }

    val pendingCount: Int get() = _jobs.count { it.state != UploadJobState.COMPLETED && it.attemptCount < MAX_ATTEMPTS }

    private fun persist() {
        val file = stateFile ?: return
        file.parentFile?.mkdirs()
        val tmp = File(file.parentFile, "${file.name}.tmp")
        tmp.writeText(json.encodeToString(_jobs), Charsets.UTF_8)
        if (!tmp.renameTo(file)) {
            file.writeText(tmp.readText(Charsets.UTF_8), Charsets.UTF_8)
            tmp.delete()
        }
    }
}
