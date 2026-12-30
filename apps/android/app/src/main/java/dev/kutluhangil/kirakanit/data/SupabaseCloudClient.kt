package dev.kutluhangil.kirakanit.data

import android.content.Context
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.net.HttpURLConnection
import java.net.URL
import java.util.UUID

data class CloudSession(
    val accessToken: String,
    val refreshToken: String,
    val userId: String,
    val email: String
)

class SupabaseCloudClient(context: Context) {
    private val prefs = context.getSharedPreferences("kirakanit_cloud", Context.MODE_PRIVATE)

    val projectUrl: String
        get() = prefs.getString("supabase_url", DEFAULT_SUPABASE_URL).orEmpty().trimEnd('/')

    val anonKey: String
        get() = prefs.getString("supabase_anon_key", "").orEmpty()

    val isConfigured: Boolean
        get() = projectUrl.isNotBlank() && anonKey.isNotBlank()

    fun currentSession(): CloudSession? {
        val token = prefs.getString("access_token", null).orEmpty()
        val uid = prefs.getString("owner_id", null).orEmpty()
        val email = prefs.getString("user_email", null).orEmpty()
        if (token.isBlank() || uid.isBlank()) return null
        return CloudSession(
            accessToken = token,
            refreshToken = prefs.getString("refresh_token", null).orEmpty(),
            userId = uid,
            email = email
        )
    }

    fun configureProject(url: String, key: String) {
        prefs.edit()
            .putString("supabase_url", url.trim().trimEnd('/'))
            .putString("supabase_anon_key", key.trim())
            .apply()
    }

    fun signOut() {
        prefs.edit()
            .remove("access_token")
            .remove("refresh_token")
            .remove("owner_id")
            .remove("user_email")
            .apply()
    }

    suspend fun sendEmailOtp(email: String): Result<String> = withContext(Dispatchers.IO) {
        if (!isConfigured) return@withContext Result.failure(IllegalStateException("Bulut bağlantısı yapılandırılmadı."))
        val cleaned = email.trim().lowercase()
        runCatching {
            val body = JSONObject().put("email", cleaned).put("create_user", true).toString()
            postJson("$projectUrl/auth/v1/otp", body, null)
            "Tek kullanımlık giriş kodu e-postanıza gönderildi."
        }
    }

    suspend fun verifyEmailOtp(email: String, code: String): Result<CloudSession> = withContext(Dispatchers.IO) {
        if (!isConfigured) return@withContext Result.failure(IllegalStateException("Bulut bağlantısı yapılandırılmadı."))
        val cleaned = email.trim().lowercase()
        runCatching {
            val body = JSONObject()
                .put("email", cleaned)
                .put("token", code.trim())
                .put("type", "email")
                .toString()
            val raw = postJson("$projectUrl/auth/v1/verify", body, null)
            val json = JSONObject(raw)
            val user = json.getJSONObject("user")
            val session = CloudSession(
                accessToken = json.getString("access_token"),
                refreshToken = json.optString("refresh_token", ""),
                userId = user.getString("id"),
                email = user.optString("email", cleaned)
            )
            prefs.edit()
                .putString("access_token", session.accessToken)
                .putString("refresh_token", session.refreshToken)
                .putString("owner_id", session.userId)
                .putString("user_email", session.email)
                .apply()
            session
        }
    }

    suspend fun deleteCloudAccount(): Result<Unit> = withContext(Dispatchers.IO) {
        val session = currentSession() ?: return@withContext Result.success(Unit)
        if (!isConfigured) {
            signOut()
            return@withContext Result.success(Unit)
        }
        runCatching {
            postJson("$projectUrl/functions/v1/account-delete", "{}", session.accessToken)
            signOut()
        }
    }

    suspend fun syncAndCreateShareLink(
        report: InspectionReport,
        repository: ReportRepository,
        uploadQueue: UploadQueueManager,
        mediaDir: File,
        recipientEmail: String?
    ): Result<String> = withContext(Dispatchers.IO) {
        if (report.id == "demo-kadikoy-giris") {
            return@withContext Result.success("https://kirakanit.kutluhangil.dev/onay/demo")
        }
        if (!isConfigured) {
            return@withContext Result.failure(IllegalStateException("Bulut bağlantısı yapılandırılmadı."))
        }
        val session = currentSession()
            ?: return@withContext Result.failure(IllegalStateException("Bulut paylaşımı için Ayarlar'dan e-posta koduyla giriş yapın."))

        runCatching {
            // 1. Upload pending original media files
            val uploader = SupabaseMediaUploader(
                config = SupabaseConfig(projectUrl, anonKey, session.accessToken, session.userId),
                mediaDir = mediaDir
            )
            report.rooms.forEach { rm ->
                rm.media.filter { !it.uploaded }.forEach { m ->
                    uploadQueue.enqueue(report.id, m)
                }
            }
            uploadQueue.processQueue(uploader)
            uploadQueue.jobs.filter { it.state == UploadJobState.COMPLETED }.forEach { job ->
                val srv = job.serverReceivedAt ?: ""
                if (srv.isNotBlank()) {
                    repository.markMediaUploaded(job.reportId, job.mediaId, srv)
                }
            }

            val latest = repository.reports.firstOrNull { it.id == report.id } ?: report
            val manifest = latest.computeManifestSha256()
            val propId = ensureUuid(latest.propertyId)

            // 2. Upsert property
            upsertTable(
                "properties",
                JSONArray().put(
                    JSONObject()
                        .put("id", propId)
                        .put("owner", session.userId)
                        .put("label", latest.propertyLabel)
                        .put("address_text", latest.addressText)
                        .put("city", latest.city)
                        .put("floor_unit", latest.floorUnit)
                ),
                session.accessToken
            )

            // 3. Upsert report
            val reportObj = JSONObject()
                .put("id", latest.id)
                .put("property_id", propId)
                .put("kind", latest.kind.wireValue)
                .put("version", latest.version)
                .put("status", latest.status.wireValue)
                .put("manifest_sha256", manifest)
                .put("key_count", latest.keyCount)
                .put("fixtures_json", JSONArray(latest.fixtures))
            latest.basedOnReportId?.takeIf { isUuid(it) }?.let { reportObj.put("based_on", it) }
            upsertTable("reports", JSONArray().put(reportObj), session.accessToken)

            // 4. Upsert parties
            val partyArr = JSONArray()
            latest.parties.filter { isUuid(it.id) }.forEach { p ->
                partyArr.put(
                    JSONObject()
                        .put("id", p.id)
                        .put("report_id", latest.id)
                        .put("name", p.name)
                        .put("role", p.role.wireValue)
                        .put("contact_hint", p.contactHint)
                )
            }
            if (partyArr.length() > 0) upsertTable("parties", partyArr, session.accessToken)

            // 5. Upsert rooms, media, damages
            val roomArr = JSONArray()
            val mediaArr = JSONArray()
            val damageArr = JSONArray()
            latest.rooms.filter { isUuid(it.id) }.forEach { rm ->
                roomArr.put(
                    JSONObject()
                        .put("id", rm.id)
                        .put("report_id", latest.id)
                        .put("name", rm.name)
                        .put("sort", rm.sort)
                )
                rm.media.filter { isUuid(it.id) }.forEach { m ->
                    val ext = if (m.kind == "video") "mp4" else "jpg"
                    mediaArr.put(
                        JSONObject()
                            .put("id", m.id)
                            .put("room_id", rm.id)
                            .put("step_key", m.stepKey)
                            .put("kind", m.kind)
                            .put("storage_path", "${session.userId}/${latest.id}/${m.id}.$ext")
                            .put("sha256", m.sha256)
                            .put("captured_at_device", m.capturedAtIsoUtc)
                    )
                }
                rm.damages.filter { isUuid(it.id) && isUuid(it.mediaId) }.forEach { d ->
                    damageArr.put(
                        JSONObject()
                            .put("id", d.id)
                            .put("media_id", d.mediaId)
                            .put(
                                "shape",
                                JSONObject()
                                    .put("centerX", d.circle.clampedCenterX)
                                    .put("centerY", d.circle.clampedCenterY)
                                    .put("radius", d.circle.clampedRadius)
                            )
                            .put("note", d.note)
                            .put("severity", d.severity.wireValue)
                            .put("existed_at_move_in", d.existedAtMoveIn)
                    )
                }
            }
            if (roomArr.length() > 0) upsertTable("rooms", roomArr, session.accessToken)
            if (mediaArr.length() > 0) upsertTable("media", mediaArr, session.accessToken)
            if (damageArr.length() > 0) upsertTable("damages", damageArr, session.accessToken)

            // 6. Upsert meters
            val meterArr = JSONArray()
            latest.meters.filter { it.value.isNotBlank() }.forEach { m ->
                meterArr.put(
                    JSONObject()
                        .put("report_id", latest.id)
                        .put("kind", m.kind.wireValue)
                        .put("value", m.value)
                )
            }
            if (meterArr.length() > 0) upsertTable("meters", meterArr, session.accessToken)

            // 7. Create counterparty invite link via Edge Function
            val shareBody = JSONObject()
                .put("report_id", latest.id)
                .put("manifest_sha256", manifest)
            recipientEmail?.trim()?.takeIf { it.contains("@") }?.let {
                shareBody.put("recipient_email", it)
            }
            val resp = JSONObject(postJson("$projectUrl/functions/v1/report-share", shareBody.toString(), session.accessToken))
            resp.getString("share_url")
        }
    }

    private fun upsertTable(table: String, rows: JSONArray, accessToken: String) {
        postJson(
            urlStr = "$projectUrl/rest/v1/$table",
            body = rows.toString(),
            bearerToken = accessToken,
            extraHeaders = mapOf("Prefer" to "resolution=merge-duplicates,return=minimal")
        )
    }

    private fun postJson(
        urlStr: String,
        body: String,
        bearerToken: String?,
        extraHeaders: Map<String, String> = emptyMap()
    ): String {
        val conn = (URL(urlStr).openConnection() as HttpURLConnection).apply {
            requestMethod = "POST"
            doOutput = true
            connectTimeout = 15_000
            readTimeout = 30_000
            setRequestProperty("apikey", anonKey)
            setRequestProperty("Content-Type", "application/json")
            if (!bearerToken.isNullOrBlank()) {
                setRequestProperty("Authorization", "Bearer $bearerToken")
            }
            extraHeaders.forEach { (k, v) -> setRequestProperty(k, v) }
        }
        conn.outputStream.use { it.write(body.toByteArray(Charsets.UTF_8)) }
        val code = conn.responseCode
        val stream = if (code in 200..299) conn.inputStream else conn.errorStream
        val text = stream?.bufferedReader()?.use { it.readText() }.orEmpty()
        conn.disconnect()
        if (code !in 200..299) {
            error("Sunucu hatası ($code): $text")
        }
        return text
    }

    private fun isUuid(value: String): Boolean =
        runCatching { UUID.fromString(value) }.isSuccess

    private fun ensureUuid(value: String): String =
        if (isUuid(value) && value != "00000000-0000-0000-0000-000000000000") value else UUID.randomUUID().toString()

    companion object {
        const val DEFAULT_SUPABASE_URL = "https://rjwtpyvqhucvxyrzvwmm.supabase.co"
    }
}
