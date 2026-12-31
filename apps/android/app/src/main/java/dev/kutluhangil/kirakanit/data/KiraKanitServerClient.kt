package dev.kutluhangil.kirakanit.data

import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import dev.kutluhangil.kirakanit.core.integrity.PartyRole
import dev.kutluhangil.kirakanit.core.integrity.ReportStatus
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.net.HttpURLConnection
import java.net.URL
import java.security.KeyStore
import java.util.UUID
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

data class CloudSession(
    val accessToken: String,
    val userId: String,
    val email: String
)

private object KeystoreTokenCipher {
    private const val ANDROID_KEYSTORE = "AndroidKeyStore"
    private const val KEY_ALIAS = "kirakanit_token_aes_v1"
    private const val TRANSFORMATION = "AES/GCM/NoPadding"

    private fun getOrCreateKey(): SecretKey {
        val ks = KeyStore.getInstance(ANDROID_KEYSTORE).apply { load(null) }
        (ks.getKey(KEY_ALIAS, null) as? SecretKey)?.let { return it }
        val keyGen = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, ANDROID_KEYSTORE)
        val spec = KeyGenParameterSpec.Builder(
            KEY_ALIAS,
            KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT
        )
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setKeySize(256)
            .build()
        keyGen.init(spec)
        return keyGen.generateKey()
    }

    fun encrypt(plaintext: String): String {
        val cipher = Cipher.getInstance(TRANSFORMATION)
        cipher.init(Cipher.ENCRYPT_MODE, getOrCreateKey())
        val iv = cipher.iv
        val ciphertext = cipher.doFinal(plaintext.toByteArray(Charsets.UTF_8))
        val combined = ByteArray(1 + iv.size + ciphertext.size)
        combined[0] = iv.size.toByte()
        System.arraycopy(iv, 0, combined, 1, iv.size)
        System.arraycopy(ciphertext, 0, combined, 1 + iv.size, ciphertext.size)
        return Base64.encodeToString(combined, Base64.NO_WRAP)
    }

    fun decrypt(encoded: String): String? = runCatching {
        val combined = Base64.decode(encoded, Base64.NO_WRAP)
        val ivLen = combined[0].toInt() and 0xFF
        val iv = combined.copyOfRange(1, 1 + ivLen)
        val ciphertext = combined.copyOfRange(1 + ivLen, combined.size)
        val cipher = Cipher.getInstance(TRANSFORMATION)
        cipher.init(Cipher.DECRYPT_MODE, getOrCreateKey(), GCMParameterSpec(128, iv))
        String(cipher.doFinal(ciphertext), Charsets.UTF_8)
    }.getOrNull()
}

class KiraKanitServerClient(context: Context) {
    private val prefs = context.getSharedPreferences("kirakanit_server", Context.MODE_PRIVATE)

    val baseUrl: String
        get() = prefs.getString("api_base_url", DEFAULT_BASE_URL).orEmpty().trimEnd('/')

    fun currentSession(): CloudSession? {
        val encToken = prefs.getString("access_token_enc", null)
        val token = if (!encToken.isNullOrBlank()) {
            KeystoreTokenCipher.decrypt(encToken).orEmpty()
        } else {
            // Migrate any legacy plaintext token into Android Keystore automatically
            val legacy = prefs.getString("access_token", null).orEmpty()
            if (legacy.isNotBlank()) {
                runCatching { KeystoreTokenCipher.encrypt(legacy) }.getOrNull()?.let { encrypted ->
                    prefs.edit().putString("access_token_enc", encrypted).remove("access_token").apply()
                }
            }
            legacy
        }
        val uid = prefs.getString("owner_id", null).orEmpty()
        val email = prefs.getString("user_email", null).orEmpty()
        if (token.isBlank() || uid.isBlank()) return null
        return CloudSession(accessToken = token, userId = uid, email = email)
    }

    fun signOut() {
        prefs.edit()
            .remove("access_token")
            .remove("access_token_enc")
            .remove("owner_id")
            .remove("user_email")
            .apply()
    }

    suspend fun signOutRemote() = withContext(Dispatchers.IO) {
        val token = currentSession()?.accessToken
        signOut()
        if (!token.isNullOrBlank()) {
            runCatching { postJson("$baseUrl/api/v1/auth/logout", "{}", token) }
        }
    }

    suspend fun sendEmailOtp(email: String): Result<String> = withContext(Dispatchers.IO) {
        val cleaned = email.trim().lowercase()
        runCatching {
            val body = JSONObject().put("email", cleaned).toString()
            postJson("$baseUrl/api/v1/auth/otp", body, null)
            "Tek kullanımlık giriş kodu e-postanıza gönderildi (10 dk geçerli)."
        }
    }

    suspend fun verifyEmailOtp(email: String, code: String): Result<CloudSession> = withContext(Dispatchers.IO) {
        val cleaned = email.trim().lowercase()
        runCatching {
            val body = JSONObject()
                .put("email", cleaned)
                .put("code", code.trim())
                .toString()
            val raw = postJson("$baseUrl/api/v1/auth/verify", body, null)
            val json = JSONObject(raw)
            val user = json.getJSONObject("user")
            val session = CloudSession(
                accessToken = json.getString("access_token"),
                userId = user.getString("id"),
                email = user.optString("email", cleaned)
            )
            val encrypted = KeystoreTokenCipher.encrypt(session.accessToken)
            prefs.edit()
                .remove("access_token")
                .putString("access_token_enc", encrypted)
                .putString("owner_id", session.userId)
                .putString("user_email", session.email)
                .apply()
            session
        }
    }

    suspend fun deleteCloudAccount(): Result<Unit> = withContext(Dispatchers.IO) {
        val session = currentSession() ?: return@withContext Result.success(Unit)
        runCatching {
            postJson("$baseUrl/api/v1/auth/delete", "{}", session.accessToken)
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
            return@withContext Result.success("$baseUrl/onay/demo")
        }
        val session = currentSession()
            ?: return@withContext Result.failure(IllegalStateException("Web onay paylaşımı için Ayarlar'dan e-posta koduyla giriş yapın."))

        runCatching {
            // 1. Upload pending original media files with server SHA-256 verification
            val uploader = ServerMediaUploader(
                config = ServerUploadConfig(baseUrl, session.accessToken),
                mediaDir = mediaDir
            )
            report.rooms.forEach { rm ->
                rm.media.filter { !it.uploaded }.forEach { m ->
                    uploadQueue.enqueue(report.id, m)
                }
            }
            uploadQueue.processQueue(uploader)
            val completedJobs = uploadQueue.jobs.filter { it.state == UploadJobState.COMPLETED }
            if (completedJobs.isNotEmpty()) {
                withContext(Dispatchers.Main) {
                    completedJobs.forEach { job ->
                        val srv = job.serverReceivedAt ?: ""
                        if (srv.isNotBlank()) {
                            repository.markMediaUploaded(job.reportId, job.mediaId, srv)
                        }
                    }
                }
            }

            val latest = withContext(Dispatchers.Main) {
                repository.reports.firstOrNull { it.id == report.id } ?: report
            }
            val unuploadedCount = latest.rooms.flatMap { it.media }.count { !it.uploaded }
            if (unuploadedCount > 0) {
                error("$unuploadedCount medya dosyası sunucuya yüklenemedi. İnternet bağlantınızı kontrol edip tekrar deneyin.")
            }

            val manifest = latest.computeManifestSha256()
            val propId = ensureUuid(latest.propertyId)

            // 2. Sync full report payload in one atomic server transaction
            val roomsArr = JSONArray()
            latest.rooms.forEach { rm ->
                val roomMediaIds = rm.media.map { it.id }.toSet()
                val mediaArr = JSONArray()
                rm.media.forEach { m ->
                    val ext = if (m.kind == "video") "mp4" else "jpg"
                    val mObj = JSONObject()
                        .put("id", m.id)
                        .put("step_key", m.stepKey)
                        .put("kind", m.kind)
                        .put("local_filename", "${m.id}.$ext")
                        .put("sha256", m.sha256)
                        .put("captured_at_device", m.capturedAtIsoUtc)
                        .put("width", 1200)
                        .put("height", 900)
                    m.receivedAtServerIsoUtc?.let { mObj.put("received_at_server", it) }
                    mediaArr.put(mObj)
                }
                val dmgArr = JSONArray()
                rm.damages.filter { roomMediaIds.contains(it.mediaId) }.forEach { d ->
                    dmgArr.put(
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
                roomsArr.put(
                    JSONObject()
                        .put("id", rm.id)
                        .put("name", rm.name)
                        .put("sort", rm.sort)
                        .put("media", mediaArr)
                        .put("damages", dmgArr)
                )
            }

            val partiesArr = JSONArray()
            latest.parties.forEach { p ->
                partiesArr.put(
                    JSONObject()
                        .put("id", p.id)
                        .put("name", p.name)
                        .put("role", p.role.wireValue)
                        .put("contact_hint", p.contactHint)
                )
            }

            val metersArr = JSONArray()
            latest.meters.forEach { m ->
                metersArr.put(
                    JSONObject()
                        .put("id", "${latest.id}-${m.kind.wireValue}")
                        .put("kind", m.kind.wireValue)
                        .put("value", m.value)
                        .put("subscriber_no", m.subscriberNo)
                )
            }

            val tr = latest.turkeyDetails
            val trJson = JSONObject()
                .put("apartmentType", tr.apartmentType.labelTr)
                .put("furnished", tr.furnished)
                .put("paintCondition", tr.paintCondition.labelTr)
                .put("paintNote", tr.paintNote)
                .put(
                    "keys",
                    JSONObject()
                        .put("doorKeys", tr.keys.doorKeys)
                        .put("lockChanged", tr.keys.lockChanged)
                        .put("buildingTags", tr.keys.buildingTags)
                        .put("garageRemotes", tr.keys.garageRemotes)
                        .put("mailboxKeys", tr.keys.mailboxKeys)
                        .put("siteCards", tr.keys.siteCards)
                )
                .put(
                    "deposit",
                    JSONObject()
                        .put("amount", tr.deposit.amount)
                        .put("currency", tr.deposit.currency)
                        .put("paymentMethod", tr.deposit.paymentMethod)
                        .put("refundNote", tr.deposit.refundNote)
                )
                .put("duesCleared", tr.duesCleared)
                .put("duesNote", tr.duesNote)
                .put(
                    "systems",
                    JSONObject()
                        .put("combiStatus", tr.systems.combiStatus)
                        .put("dampnessStatus", tr.systems.dampnessStatus)
                        .put("windowsStatus", tr.systems.windowsStatus)
                        .put("plumbingStatus", tr.systems.plumbingStatus)
                )
                .put(
                    "handover",
                    JSONObject()
                        .put("keysReturnedAt", tr.handover.keysReturnedAt)
                        .put("receivedBy", tr.handover.receivedBy)
                        .put("tbk335Statement", tr.handover.tbk335Statement)
                )

            val reportObj = JSONObject()
                .put("id", latest.id)
                .put("kind", latest.kind.wireValue)
                .put("version", latest.version)
                .put("status", latest.status.wireValue)
                .put("manifest_sha256", manifest)
                .put("key_count", latest.keyCount)
                .put("fixtures", JSONArray(latest.fixtures))
                .put("tr_details", trJson)
            latest.basedOnReportId?.let { reportObj.put("based_on", it) }

            val syncBody = JSONObject()
                .put(
                    "property",
                    JSONObject()
                        .put("id", propId)
                        .put("label", latest.propertyLabel)
                        .put("address_text", latest.addressText)
                        .put("city", latest.city)
                        .put("floor_unit", latest.floorUnit)
                )
                .put("report", reportObj)
                .put("parties", partiesArr)
                .put("rooms", roomsArr)
                .put("meters", metersArr)

            postJson("$baseUrl/api/v1/reports/sync", syncBody.toString(), session.accessToken)

            // 3. Create 7-day counterparty invite link
            val shareBody = JSONObject()
                .put("report_id", latest.id)
                .put("manifest_sha256", manifest)
            latest.parties.firstOrNull { it.role != PartyRole.TENANT }?.id?.let {
                shareBody.put("party_id", it)
            }
            recipientEmail?.trim()?.takeIf { it.contains("@") && it.contains(".") }?.let {
                shareBody.put("recipient_email", it.lowercase())
            }
            val resp = JSONObject(postJson("$baseUrl/api/v1/reports/share", shareBody.toString(), session.accessToken))
            withContext(Dispatchers.Main) {
                repository.markReportSent(latest.id, resp.optString("manifest_sha256", manifest))
            }
            resp.getString("share_url")
        }
    }

    suspend fun refreshReportStatus(
        reportId: String,
        repository: ReportRepository
    ): Result<InspectionReport> = withContext(Dispatchers.IO) {
        val session = currentSession()
            ?: return@withContext Result.failure(IllegalStateException("Durumu yenilemek için Ayarlar'dan giriş yapın."))
        runCatching {
            val conn = (URL("$baseUrl/api/v1/reports/$reportId/status").openConnection() as HttpURLConnection).apply {
                requestMethod = "GET"
                connectTimeout = 15_000
                readTimeout = 30_000
                setRequestProperty("Authorization", "Bearer ${session.accessToken}")
            }
            val code = conn.responseCode
            val stream = if (code in 200..299) conn.inputStream else conn.errorStream
            val text = stream?.bufferedReader()?.use { it.readText() }.orEmpty()
            conn.disconnect()
            if (code == 401) {
                signOut()
                error("Oturum süreniz doldu; lütfen Ayarlar'dan tekrar giriş yapın.")
            }
            if (code !in 200..299) {
                val msg = runCatching { JSONObject(text).optString("error", text) }.getOrDefault(text)
                error("Sunucu hatası ($code): $msg")
            }
            val json = JSONObject(text)
            val statusWire = json.optString("status", "sent")
            val mappedStatus = ReportStatus.entries
                .firstOrNull { it.wireValue == statusWire }
                ?: ReportStatus.SENT
            val appArr = json.optJSONArray("approvals") ?: JSONArray()
            val approvals = buildList {
                for (i in 0 until appArr.length()) {
                    val o = appArr.getJSONObject(i)
                    add(
                        ApprovalRecord(
                            id = o.optString("id", UUID.randomUUID().toString()),
                            partyName = o.optString("verified_email", "Karşı Taraf"),
                            decision = o.optString("decision", "approved"),
                            note = o.optString("note", "").ifBlank { null },
                            verifiedEmail = o.optString("verified_email", ""),
                            ipPrefix = o.optString("ip_prefix", "unknown"),
                            manifestSha256 = o.optString("manifest_sha256", ""),
                            decidedAtIsoUtc = o.optString("decided_at", "")
                        )
                    )
                }
            }
            withContext(Dispatchers.Main) {
                repository.applyRemoteStatus(reportId, mappedStatus, approvals)
            } ?: error("Yerel tutanak bulunamadı.")
        }
    }

    fun buildWhatsAppShareText(report: InspectionReport, shareUrl: String): String {
        val shortHash = report.manifestSha256.take(12)
        return buildString {
            appendLine("KiraKanıt · ${report.kind.labelTr} (v${report.version})")
            appendLine("Mülk: ${report.propertyLabel} (${report.city})")
            appendLine("Parmak izi: #$shortHash")
            append("Uygulama indirmeden inceleyip onaylamak için: $shareUrl")
        }
    }

    private fun postJson(urlStr: String, body: String, bearerToken: String?): String {
        val conn = (URL(urlStr).openConnection() as HttpURLConnection).apply {
            requestMethod = "POST"
            doOutput = true
            connectTimeout = 15_000
            readTimeout = 30_000
            setRequestProperty("Content-Type", "application/json")
            if (!bearerToken.isNullOrBlank()) {
                setRequestProperty("Authorization", "Bearer $bearerToken")
            }
        }
        conn.outputStream.use { it.write(body.toByteArray(Charsets.UTF_8)) }
        val code = conn.responseCode
        val stream = if (code in 200..299) conn.inputStream else conn.errorStream
        val text = stream?.bufferedReader()?.use { it.readText() }.orEmpty()
        conn.disconnect()
        if (code == 401 && !bearerToken.isNullOrBlank()) {
            signOut()
            error("Oturum süreniz doldu; lütfen Ayarlar'dan tekrar giriş yapın.")
        }
        if (code !in 200..299) {
            val msg = runCatching { JSONObject(text).optString("error", text) }.getOrDefault(text)
            error("Sunucu hatası ($code): $msg")
        }
        return text
    }

    private fun ensureUuid(value: String): String =
        if (runCatching { UUID.fromString(value) }.isSuccess && value != "00000000-0000-0000-0000-000000000000") value
        else UUID.randomUUID().toString()

    companion object {
        const val DEFAULT_BASE_URL = "https://kirakanit.kutluhangil.dev"
    }
}
