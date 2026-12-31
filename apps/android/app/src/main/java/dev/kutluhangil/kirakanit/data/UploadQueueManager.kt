package dev.kutluhangil.kirakanit.data

import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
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

/** Upload jobs that survive a restart. Screens and the background worker share one instance. */
class UploadQueueManager(private val stateFile: File? = null) {
    private val json = Json { ignoreUnknownKeys = true }
    private val lock = Any()
    private val processing = Any()
    private val _jobs: MutableList<UploadJob> = loadInitial()
    val jobs: List<UploadJob> get() = synchronized(lock) { _jobs.toList() }
    val pendingCount: Int get() = jobs.count { it.isOpen }

    private val _pending = MutableStateFlow(pendingCount)
    val pending: StateFlow<Int> = _pending.asStateFlow()

    private val UploadJob.isOpen get() = state != UploadJobState.COMPLETED && attemptCount < MAX_ATTEMPTS

    private fun loadInitial(): MutableList<UploadJob> {
        val file = stateFile?.takeIf { it.exists() } ?: return mutableListOf()
        val loaded = runCatching { json.decodeFromString<List<UploadJob>>(file.readText(Charsets.UTF_8)) }.getOrNull()
        // A job caught mid-upload by a crash starts over.
        return loaded.orEmpty()
            .map { if (it.state == UploadJobState.UPLOADING) it.copy(state = UploadJobState.PENDING) else it }
            .toMutableList()
    }

    fun enqueue(reportId: String, media: MediaRecord) = change {
        if (_jobs.none { it.mediaId == media.id }) {
            _jobs.add(UploadJob(reportId = reportId, mediaId = media.id, sha256 = media.sha256))
        }
    }

    /** Gives jobs that used up their attempts a new chance when the person asks for the upload again. */
    fun retryFailed(reportId: String) = change {
        _jobs.replaceAll {
            if (it.reportId == reportId && it.state == UploadJobState.FAILED) it.copy(state = UploadJobState.PENDING, attemptCount = 0) else it
        }
    }

    fun removeJobsForReport(reportId: String) = change { _jobs.removeAll { it.reportId == reportId } }

    fun removeJobForMedia(mediaId: String) = change { _jobs.removeAll { it.mediaId == mediaId } }

    fun clearAll() = change { _jobs.clear() }

    /** Blocking; call from a background thread. Two callers never upload the same file at once. */
    fun processQueue(transport: MediaUploadTransport) = synchronized(processing) {
        val targets = jobs.filter { it.isOpen }.map { it.id }
        for (id in targets) {
            val started = update(id) { it.copy(state = UploadJobState.UPLOADING, attemptCount = it.attemptCount + 1) } ?: continue
            val result = transport.upload(started)
            update(id) {
                if (result.isSuccess) {
                    it.copy(state = UploadJobState.COMPLETED, lastError = null, serverReceivedAt = result.getOrNull())
                } else {
                    it.copy(state = UploadJobState.FAILED, lastError = result.exceptionOrNull()?.message ?: "network")
                }
            }
        }
    }

    private fun update(id: String, transform: (UploadJob) -> UploadJob): UploadJob? {
        var changed: UploadJob? = null
        change {
            val index = _jobs.indexOfFirst { it.id == id }
            if (index >= 0) {
                changed = transform(_jobs[index])
                _jobs[index] = changed!!
            }
        }
        return changed
    }

    private fun change(block: () -> Unit) {
        synchronized(lock) {
            block()
            persist()
        }
        _pending.value = pendingCount
    }

    private fun persist() {
        val file = stateFile ?: return
        // A queue that cannot be saved is rebuilt from the reports when the person shares again.
        runCatching {
            file.parentFile?.mkdirs()
            val tmp = File(file.parentFile, "${file.name}.tmp")
            tmp.writeText(json.encodeToString(_jobs), Charsets.UTF_8)
            check(tmp.renameTo(file)) { "rename failed" }
        }
    }

    companion object {
        const val MAX_ATTEMPTS = 5
    }
}
