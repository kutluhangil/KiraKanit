package dev.kutluhangil.kirakanit.data

import android.app.Application
import android.content.Context
import androidx.core.content.edit
import java.io.File

/** The long-lived objects of the app. One instance per process, shared by the screens and the upload worker. */
class AppContainer(context: Context) {
    private val app = context.applicationContext
    val mediaDir = File(app.filesDir, "media")
    val repository = ReportRepository(
        initialReports = emptyList(),
        storageFile = File(app.filesDir, "kirakanit-store-v1.json"),
        mediaDir = mediaDir,
        text = app::getString
    )
    val uploads = UploadQueueManager(File(app.filesDir, "upload-queue-v1.json"))
    val server = KiraKanitServerClient(app)
    val billing = PlayBillingManager(app)
    val settings = AppSettings(app)

    fun syncFinishedUploads() = repository.applyCompleted(uploads)

    fun setWifiOnly(isOn: Boolean) {
        settings.wifiOnly = isOn
        MediaUploadWorker.cancelAll(app)
        scheduleUploads()
    }

    fun scheduleUploads() {
        if (server.currentSession() != null && uploads.pendingCount > 0) MediaUploadWorker.schedule(app, settings.wifiOnly)
    }

    fun clearDevice() {
        MediaUploadWorker.cancelAll(app)
        uploads.clearAll()
        repository.deleteAllLocalData()
    }
}

class AppSettings(context: Context) {
    private val prefs = context.getSharedPreferences("kirakanit_app", Context.MODE_PRIVATE)

    var hasCompletedOnboarding: Boolean
        get() = prefs.getBoolean("onboarding_done", false)
        set(value) = prefs.edit { putBoolean("onboarding_done", value) }
    var wifiOnly: Boolean
        get() = prefs.getBoolean("wifi_only", true)
        set(value) = prefs.edit { putBoolean("wifi_only", value) }
    /** Zero keeps reports forever. */
    var retentionYears: Int
        get() = prefs.getInt("retention_years", 3)
        set(value) = prefs.edit { putInt("retention_years", value) }
    var retentionAskAfterMillis: Long
        get() = prefs.getLong("retention_ask_after", 0)
        set(value) = prefs.edit { putLong("retention_ask_after", value) }
}

class KiraKanitApp : Application() {
    val container by lazy { AppContainer(this) }
}
