package dev.kutluhangil.kirakanit.data

import dev.kutluhangil.kirakanit.R
import dev.kutluhangil.kirakanit.core.integrity.CaptureStep
import dev.kutluhangil.kirakanit.core.integrity.DamageSeverity
import dev.kutluhangil.kirakanit.core.integrity.IntegrityEngine
import dev.kutluhangil.kirakanit.core.integrity.MeterKind
import dev.kutluhangil.kirakanit.core.integrity.NormalizedCircle
import dev.kutluhangil.kirakanit.core.integrity.ReportKind
import dev.kutluhangil.kirakanit.core.integrity.ReportStatus
import java.io.File
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneOffset
import java.time.format.DateTimeFormatter
import java.util.Locale
import java.util.UUID
import java.util.zip.ZipEntry
import java.util.zip.ZipOutputStream
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json


class ReportRepository(
    initialReports: List<InspectionReport> = listOf(InspectionReport.demoReport()),
    private val storageFile: File? = null,
    private val mediaDir: File? = null,
    private val text: (Int) -> String = { "" }
) {
    private var recoveredBackupName: String? = null
    private val json = Json { ignoreUnknownKeys = true; prettyPrint = true }
    private val _reports: MutableList<InspectionReport> = loadInitial(initialReports)
    val reports: List<InspectionReport> get() = _reports.toList()

    private val _state = MutableStateFlow(_reports.toList())
    /** What the screens observe. */
    val state: StateFlow<List<InspectionReport>> = _state.asStateFlow()

    private val _problem = MutableStateFlow<StoreProblem?>(null)
    val problem: StateFlow<StoreProblem?> = _problem.asStateFlow()
    fun dismissProblem() { _problem.value = null }

    private fun loadInitial(fallback: List<InspectionReport>): MutableList<InspectionReport> {
        val file = storageFile
        if (file != null && file.exists()) {
            val loaded = runCatching {
                json.decodeFromString<List<InspectionReport>>(file.readText(Charsets.UTF_8))
            }
            if (loaded.isSuccess) {
                return loaded.getOrThrow().toMutableList()
            } else {
                val backup = File(file.parentFile, "kirakanit-store-corrupt-${System.currentTimeMillis()}.json")
                runCatching { file.copyTo(backup, overwrite = true) }
                recoveredBackupName = backup.name
                return mutableListOf()
            }
        }
        return fallback.toMutableList()
    }

    init {
        recoveredBackupName?.let { _problem.value = StoreProblem.Recovered(it) }
    }

    private fun persist() {
        _state.value = _reports.toList()
        val file = storageFile ?: return
        runCatching {
            file.parentFile?.mkdirs()
            val tmp = File(file.parentFile, "${file.name}.tmp")
            tmp.writeText(json.encodeToString(_reports), Charsets.UTF_8)
            check(tmp.renameTo(file)) { "rename failed" }
        }.onFailure { _problem.value = StoreProblem.NotSaved }
    }

    fun loadDemo() {
        if (_reports.none { it.id == InspectionReport.DEMO_ID }) _reports.add(InspectionReport.demoReport(text))
        persist()
    }

    fun pairedMoveIn(report: InspectionReport): InspectionReport? =
        if (report.kind == ReportKind.MOVE_IN) report else _reports.firstOrNull { it.id == report.basedOnReportId }

    fun pairedMoveOut(report: InspectionReport): InspectionReport? =
        if (report.kind == ReportKind.MOVE_OUT) report
        else _reports.filter { it.kind == ReportKind.MOVE_OUT && it.basedOnReportId == report.id }.maxByOrNull { it.version }

    fun deleteReport(id: String) {
        val report = _reports.firstOrNull { it.id == id } ?: return
        report.rooms.flatMap { it.media }.forEach { mediaFileFor(it)?.delete() }
        _reports.remove(report)
        persist()
    }

    fun deleteReportPair(moveOutId: String) {
        val baseId = _reports.firstOrNull { it.id == moveOutId }?.basedOnReportId
        deleteReport(moveOutId)
        baseId?.let(::deleteReport)
    }

    /** Move-out reports whose chosen keeping time is over. The app asks before it deletes them. */
    fun reportsPastRetention(years: Int, now: Instant = Instant.now()): List<InspectionReport> {
        if (years <= 0) return emptyList()
        return _reports.filter { report ->
            if (report.kind != ReportKind.MOVE_OUT || report.isDemo) return@filter false
            val start = report.lockedAtIsoUtc?.let { runCatching { Instant.parse(it) }.getOrNull() } ?: report.createdAt ?: return@filter false
            !start.atZone(ZoneOffset.UTC).plusYears(years.toLong()).toInstant().isAfter(now)
        }
    }

    /** Writes every report and photo into one zip file. */
    fun exportArchive(target: File) {
        target.parentFile?.mkdirs()
        ZipOutputStream(target.outputStream().buffered()).use { zip ->
            zip.putNextEntry(ZipEntry("KiraKanit/tutanaklar.json"))
            zip.write(exportJsonBackup().toByteArray(Charsets.UTF_8))
            zip.closeEntry()
            mediaDir?.listFiles()?.filter { it.isFile }?.forEach { file ->
                zip.putNextEntry(ZipEntry("KiraKanit/media/${file.name}"))
                file.inputStream().use { it.copyTo(zip) }
                zip.closeEntry()
            }
        }
    }

    fun exportJsonBackup(): String = json.encodeToString(_reports)

    fun deleteAllLocalData() {
        _reports.clear()
        mediaDir?.listFiles()?.forEach { it.delete() }
        persist()
    }

    private fun todayDisplayTR(): String {
        val fmt = DateTimeFormatter.ofPattern("d MMMM yyyy", Locale.forLanguageTag("tr-TR"))
        return LocalDate.now().format(fmt)
    }

    fun mediaFileFor(media: MediaRecord): File? {
        val dir = mediaDir ?: return null
        val ext = if (media.kind == "video") "mp4" else "jpg"
        return File(dir, "${media.id}.$ext").takeIf { it.exists() }
    }

    fun ghostOverlayFile(moveOutReportId: String, roomName: String, stepKey: String): File? {
        val report = _reports.firstOrNull { it.id == moveOutReportId } ?: return null
        if (report.kind != ReportKind.MOVE_OUT) return null
        val baseId = report.basedOnReportId ?: return null
        val moveIn = _reports.firstOrNull { it.id == baseId } ?: return null
        val srcRoom = moveIn.rooms.firstOrNull { it.name == roomName } ?: return null
        val srcMedia = srcRoom.media.firstOrNull { it.stepKey == stepKey } ?: return null
        return mediaFileFor(srcMedia)
    }

    fun markMediaUploaded(reportId: String, mediaId: String, serverReceivedAtIsoUtc: String): InspectionReport? {
        val rIdx = _reports.indexOfFirst { it.id == reportId }
        if (rIdx < 0) return null
        val report = _reports[rIdx]
        val updatedRooms = report.rooms.map { rm ->
            rm.copy(
                media = rm.media.map { m ->
                    if (m.id == mediaId) m.copy(uploaded = true, receivedAtServerIsoUtc = serverReceivedAtIsoUtc)
                    else m
                }
            )
        }
        val updated = report.copy(rooms = updatedRooms)
        _reports[rIdx] = updated
        persist()
        return updated
    }

    fun markMediaNotUploaded(reportId: String, mediaIds: Set<String>): InspectionReport? {
        val rIdx = _reports.indexOfFirst { it.id == reportId }
        if (rIdx < 0) return null
        val updated = _reports[rIdx].copy(
            rooms = _reports[rIdx].rooms.map { room ->
                room.copy(media = room.media.map { if (it.id in mediaIds) it.copy(uploaded = false) else it })
            }
        )
        _reports[rIdx] = updated
        persist()
        return updated
    }

    fun markReportSent(reportId: String, manifestSha256: String, sentContent: String): InspectionReport? {
        val rIdx = _reports.indexOfFirst { it.id == reportId }
        if (rIdx < 0 || _reports[rIdx].status == ReportStatus.LOCKED) return null
        val updated = _reports[rIdx].copy(status = ReportStatus.SENT, manifestSha256 = manifestSha256, sentContent = sentContent)
        _reports[rIdx] = updated
        persist()
        return updated
    }

    fun createPropertyReport(
        label: String,
        addressText: String,
        city: String = "İstanbul",
        floorUnit: String = "",
        keyCount: Int = 2,
        parties: List<PartyMember> = emptyList(),
        fixtures: List<String> = emptyList(),
        turkeyDetails: TurkeyHandoverDetails = TurkeyHandoverDetails()
    ): InspectionReport {
        val rooms = turkeyDetails.apartmentType.defaultRooms.mapIndexed { idx, name ->
            RoomRecord(
                id = UUID.randomUUID().toString(),
                name = name,
                sort = idx + 1,
                isMetersArea = name == "Sayaçlar"
            )
        }
        val base = InspectionReport(
            id = UUID.randomUUID().toString(),
            propertyId = UUID.randomUUID().toString(),
            propertyLabel = label.trim(),
            addressText = addressText.trim(),
            city = city.trim().ifEmpty { "İstanbul" },
            floorUnit = floorUnit.trim(),
            kind = ReportKind.MOVE_IN,
            version = 1,
            status = ReportStatus.DRAFT,
            dateDisplay = todayDisplayTR(),
            parties = parties,
            rooms = rooms,
            fixtures = fixtures.ifEmpty { InspectionReport.defaultFixtures(turkeyDetails.furnished) },
            keyCount = maxOf(keyCount, turkeyDetails.keys.totalCount).coerceAtLeast(0),
            turkeyDetails = turkeyDetails,
            createdAtIsoUtc = Instant.now().toString()
        )
        val withHash = base.copy(manifestSha256 = base.computeManifestSha256())
        _reports.add(0, withHash)
        persist()
        return withHash
    }

    fun updateTurkeyDetails(reportId: String, details: TurkeyHandoverDetails): InspectionReport? {
        val rIdx = _reports.indexOfFirst { it.id == reportId }
        if (rIdx < 0 || _reports[rIdx].status == ReportStatus.LOCKED) return null
        val updated = _reports[rIdx].copy(
            turkeyDetails = details,
            keyCount = details.keys.totalCount.coerceAtLeast(0)
        )
        _reports[rIdx] = updated
        persist()
        return updated
    }

    fun addCustomRoom(reportId: String, name: String): InspectionReport? {
        val trimmed = name.trim()
        if (trimmed.isEmpty()) return null
        val idx = _reports.indexOfFirst { it.id == reportId }
        if (idx < 0 || _reports[idx].status == ReportStatus.LOCKED) return null
        val report = _reports[idx]
        val nextSort = (report.rooms.maxOfOrNull { it.sort } ?: 0) + 1
        val updated = report.copy(
            rooms = report.rooms + RoomRecord(
                id = UUID.randomUUID().toString(),
                name = trimmed,
                sort = nextSort
            )
        )
        _reports[idx] = updated
        persist()
        return updated
    }

    fun addCapturedMedia(
        reportId: String,
        roomId: String,
        stepKey: String,
        rawBytes: ByteArray,
        kind: String = "photo",
        capturedAtIsoUtc: String = Instant.now().toString()
    ): Pair<InspectionReport, MediaRecord>? {
        val rIdx = _reports.indexOfFirst { it.id == reportId }
        if (rIdx < 0 || _reports[rIdx].status == ReportStatus.LOCKED) return null
        val report = _reports[rIdx]
        val rmIdx = report.rooms.indexOfFirst { it.id == roomId }
        if (rmIdx < 0) return null

        val media = MediaRecord(
            id = UUID.randomUUID().toString(),
            roomId = roomId,
            stepKey = stepKey,
            kind = kind,
            sha256 = IntegrityEngine.sha256Hex(rawBytes),
            capturedAtIsoUtc = capturedAtIsoUtc,
            uploaded = false
        )
        val isWritten = mediaTarget(media)?.let { target ->
            runCatching { target.writeBytes(rawBytes) }.onFailure { target.delete() }.isSuccess
        } ?: true
        return if (isWritten) append(media, rIdx, rmIdx) else null
    }

    /** Moves a recorded video into the report. [sha256] is computed by the caller away from the main thread. */
    fun addCapturedVideoFile(reportId: String, roomId: String, stepKey: String, source: File, sha256: String): Pair<InspectionReport, MediaRecord>? {
        val rIdx = _reports.indexOfFirst { it.id == reportId }
        if (rIdx < 0 || _reports[rIdx].isLocked) return null
        val rmIdx = _reports[rIdx].rooms.indexOfFirst { it.id == roomId }
        if (rmIdx < 0) return null
        val media = MediaRecord(
            id = UUID.randomUUID().toString(),
            roomId = roomId,
            stepKey = stepKey,
            kind = "video",
            sha256 = sha256,
            capturedAtIsoUtc = Instant.now().toString()
        )
        val target = mediaTarget(media) ?: return null
        return if (source.renameTo(target)) append(media, rIdx, rmIdx) else null
    }

    private fun mediaTarget(media: MediaRecord): File? = mediaDir?.let { dir ->
        dir.mkdirs()
        File(dir, "${media.id}.${if (media.kind == "video") "mp4" else "jpg"}")
    }

    private fun append(media: MediaRecord, rIdx: Int, rmIdx: Int): Pair<InspectionReport, MediaRecord> {
        val report = _reports[rIdx]
        val rooms = report.rooms.toMutableList()
        rooms[rmIdx] = rooms[rmIdx].copy(media = rooms[rmIdx].media + media)
        val base = report.copy(rooms = rooms)
        val updated = base.copy(manifestSha256 = base.computeManifestSha256())
        _reports[rIdx] = updated
        persist()
        return updated to media
    }

    fun deleteMedia(reportId: String, roomId: String, mediaId: String): InspectionReport? {
        val rIdx = _reports.indexOfFirst { it.id == reportId }
        if (rIdx < 0 || _reports[rIdx].status == ReportStatus.LOCKED) return null
        val report = _reports[rIdx]
        val rmIdx = report.rooms.indexOfFirst { it.id == roomId }
        if (rmIdx < 0) return null

        val room = report.rooms[rmIdx]
        room.media.firstOrNull { it.id == mediaId }?.let { mediaFileFor(it)?.delete() }
        val updatedRooms = report.rooms.toMutableList()
        updatedRooms[rmIdx] = room.copy(
            media = room.media.filterNot { it.id == mediaId },
            damages = room.damages.filterNot { it.mediaId == mediaId }
        )
        val base = report.copy(
            rooms = updatedRooms,
            meters = report.meters.map { if (it.mediaId == mediaId) it.copy(mediaId = null) else it }
        )
        val updated = base.copy(manifestSha256 = base.computeManifestSha256())
        _reports[rIdx] = updated
        persist()
        return updated
    }

    fun addDamage(
        reportId: String,
        roomId: String,
        mediaId: String,
        circle: NormalizedCircle,
        note: String,
        severity: DamageSeverity,
        existedAtMoveIn: Boolean = false
    ): InspectionReport? {
        val rIdx = _reports.indexOfFirst { it.id == reportId }
        if (rIdx < 0 || _reports[rIdx].status == ReportStatus.LOCKED) return null
        val report = _reports[rIdx]
        val rmIdx = report.rooms.indexOfFirst { it.id == roomId }
        if (rmIdx < 0) return null

        val damage = DamageRecord(
            id = UUID.randomUUID().toString(),
            mediaId = mediaId,
            circle = circle,
            note = note.trim(),
            severity = severity,
            existedAtMoveIn = existedAtMoveIn
        )
        val updatedRooms = report.rooms.toMutableList()
        val room = updatedRooms[rmIdx]
        updatedRooms[rmIdx] = room.copy(damages = room.damages + damage)
        val updated = report.copy(rooms = updatedRooms)
        _reports[rIdx] = updated
        persist()
        return updated
    }

    fun updateDamage(
        reportId: String,
        roomId: String,
        damageId: String,
        note: String,
        severity: DamageSeverity,
        existedAtMoveIn: Boolean
    ): InspectionReport? {
        val rIdx = _reports.indexOfFirst { it.id == reportId }
        if (rIdx < 0 || _reports[rIdx].isLocked) return null
        val updated = _reports[rIdx].copy(
            rooms = _reports[rIdx].rooms.map { room ->
                if (room.id != roomId) room
                else room.copy(
                    damages = room.damages.map {
                        if (it.id == damageId) it.copy(note = note.trim(), severity = severity, existedAtMoveIn = existedAtMoveIn) else it
                    }
                )
            }
        )
        _reports[rIdx] = updated
        persist()
        return updated
    }

    fun deleteDamage(reportId: String, roomId: String, damageId: String): InspectionReport? {
        val rIdx = _reports.indexOfFirst { it.id == reportId }
        if (rIdx < 0 || _reports[rIdx].status == ReportStatus.LOCKED) return null
        val report = _reports[rIdx]
        val rmIdx = report.rooms.indexOfFirst { it.id == roomId }
        if (rmIdx < 0) return null

        val updatedRooms = report.rooms.toMutableList()
        val room = updatedRooms[rmIdx]
        updatedRooms[rmIdx] = room.copy(damages = room.damages.filterNot { it.id == damageId })
        val updated = report.copy(rooms = updatedRooms)
        _reports[rIdx] = updated
        persist()
        return updated
    }

    fun updateMeter(
        reportId: String,
        kind: MeterKind,
        value: String,
        ocrConfirmed: Boolean = true,
        subscriberNo: String? = null,
        mediaId: String? = null
    ): InspectionReport? {
        val rIdx = _reports.indexOfFirst { it.id == reportId }
        if (rIdx < 0 || _reports[rIdx].status == ReportStatus.LOCKED) return null
        val report = _reports[rIdx]
        val updatedMeters = report.meters.map {
            if (it.kind == kind) it.copy(
                value = value.trim(),
                subscriberNo = subscriberNo?.trim() ?: it.subscriberNo,
                ocrConfirmed = ocrConfirmed,
                mediaId = mediaId ?: it.mediaId
            ) else it
        }
        val updated = report.copy(meters = updatedMeters)
        _reports[rIdx] = updated
        persist()
        return updated
    }

    /** True while the content on this device is the one the other party was asked about. */
    fun isAsSent(reportId: String): Boolean {
        val report = _reports.firstOrNull { it.id == reportId } ?: return false
        return report.sentContent == null || report.sentContent == report.contentFingerprint()
    }

    fun applyRemoteStatus(
        reportId: String,
        status: ReportStatus,
        approvals: List<ApprovalRecord>
    ): InspectionReport? {
        val rIdx = _reports.indexOfFirst { it.id == reportId }
        if (rIdx < 0) return null
        val current = _reports[rIdx]
        // A report locked here, face to face, never opens again.
        if (current.isLocked || (status == ReportStatus.LOCKED && !isAsSent(reportId))) return current
        val updated = current.copy(
            status = status,
            lockedAtIsoUtc = if (status == ReportStatus.LOCKED) current.lockedAtIsoUtc ?: Instant.now().toString() else current.lockedAtIsoUtc,
            approvals = if (approvals.isNotEmpty()) approvals else current.approvals
        )
        _reports[rIdx] = updated
        persist()
        return updated
    }

    fun recordApproval(
        reportId: String,
        partyName: String,
        decision: String,
        note: String? = null,
        verifiedEmail: String,
        ipAddress: String
    ): InspectionReport? {
        val rIdx = _reports.indexOfFirst { it.id == reportId }
        if (rIdx < 0 || _reports[rIdx].status == ReportStatus.LOCKED) return null
        val report = _reports[rIdx]
        val manifest = report.computeManifestSha256()
        val ipPrefix = IntegrityEngine.extractIpPrefix(ipAddress)
        val approval = ApprovalRecord(
            id = UUID.randomUUID().toString(),
            partyName = partyName.trim(),
            decision = decision,
            note = note?.trim()?.ifBlank { null },
            verifiedEmail = verifiedEmail.trim().lowercase(),
            ipPrefix = ipPrefix,
            manifestSha256 = manifest,
            decidedAtIsoUtc = Instant.now().toString()
        )
        val nextStatus = if (decision == "approved") ReportStatus.LOCKED else ReportStatus.DISPUTED
        val updated = report.copy(
            status = nextStatus,
            lockedAtIsoUtc = if (nextStatus == ReportStatus.LOCKED) Instant.now().toString() else null,
            manifestSha256 = manifest,
            approvals = report.approvals + approval
        )
        _reports[rIdx] = updated
        persist()
        return updated
    }

    /** Both sides approve the same content in one sitting, so nothing can change between the two decisions. */
    fun recordJointApproval(reportId: String, partyNames: List<String>): InspectionReport? {
        val names = partyNames.map { it.trim() }.filter { it.isNotEmpty() }
        val rIdx = _reports.indexOfFirst { it.id == reportId }
        if (names.size < 2 || rIdx < 0 || _reports[rIdx].isLocked) return null
        val report = _reports[rIdx]
        val manifest = report.computeManifestSha256()
        val now = Instant.now().toString()
        val updated = report.copy(
            status = ReportStatus.LOCKED,
            lockedAtIsoUtc = now,
            manifestSha256 = manifest,
            approvals = report.approvals + names.map {
                ApprovalRecord(
                    id = UUID.randomUUID().toString(),
                    partyName = it,
                    decision = "approved",
                    verifiedEmail = FACE_TO_FACE,
                    ipPrefix = LOCAL_IP,
                    manifestSha256 = manifest,
                    decidedAtIsoUtc = now
                )
            }
        )
        _reports[rIdx] = updated
        persist()
        return updated
    }

    fun createNewVersion(fromReportId: String): InspectionReport? {
        val source = _reports.firstOrNull { it.id == fromReportId } ?: return null
        val mediaIdMap = mutableMapOf<String, String>()
        val clonedParties = source.parties.map { it.copy(id = UUID.randomUUID().toString()) }
        val clonedRooms = source.rooms.map { srcRoom ->
            val newRoomId = UUID.randomUUID().toString()
            val clonedMedia = srcRoom.media.map { m ->
                val prefix = when {
                    m.id.startsWith(DEMO_MOVE_OUT_MEDIA) -> DEMO_MOVE_OUT_MEDIA
                    m.id.startsWith("demo-") -> "demo-"
                    else -> ""
                }
                val newMediaId = "$prefix${UUID.randomUUID()}"
                mediaIdMap[m.id] = newMediaId
                val srcFile = mediaFileFor(m)
                if (srcFile != null && mediaDir != null) {
                    val ext = if (m.kind == "video") "mp4" else "jpg"
                    runCatching { srcFile.copyTo(File(mediaDir, "$newMediaId.$ext"), overwrite = true) }
                        .onFailure { _problem.value = StoreProblem.NotSaved }
                }
                m.copy(id = newMediaId, uploaded = false, receivedAtServerIsoUtc = null)
            }
            val clonedDamages = srcRoom.damages.map { d ->
                d.copy(id = UUID.randomUUID().toString(), mediaId = mediaIdMap[d.mediaId] ?: d.mediaId)
            }
            srcRoom.copy(id = newRoomId, media = clonedMedia, damages = clonedDamages)
        }
        val nextBase = source.copy(
            id = if (source.isDemo) "${InspectionReport.DEMO_PREFIX}${UUID.randomUUID()}" else UUID.randomUUID().toString(),
            version = source.version + 1,
            status = ReportStatus.DRAFT,
            dateDisplay = todayDisplayTR(),
            parties = clonedParties,
            rooms = clonedRooms,
            meters = source.meters.map { it.copy(mediaId = it.mediaId?.let(mediaIdMap::get)) },
            approvals = emptyList(),
            createdAtIsoUtc = Instant.now().toString(),
            lockedAtIsoUtc = null
        )
        val next = nextBase.copy(manifestSha256 = nextBase.computeManifestSha256())
        _reports.add(0, next)
        persist()
        return next
    }

    fun createMoveOutReport(fromMoveInId: String): InspectionReport? {
        val moveIn = _reports.firstOrNull { it.id == fromMoveInId && it.kind == ReportKind.MOVE_IN } ?: return null
        pairedMoveOut(moveIn)?.let { return it }
        val copiedRooms = moveIn.rooms.map { src ->
            RoomRecord(
                id = UUID.randomUUID().toString(),
                name = src.name,
                sort = src.sort,
                isMetersArea = src.isMetersArea,
                media = emptyList(),
                damages = src.damages.map { dmg ->
                    dmg.copy(id = UUID.randomUUID().toString(), existedAtMoveIn = true)
                }
            )
        }
        val carriedMeters = moveIn.meters.map {
            MeterReading(kind = it.kind, value = "", subscriberNo = it.subscriberNo, ocrConfirmed = false)
        }
        val base = InspectionReport(
            id = if (moveIn.isDemo) InspectionReport.DEMO_MOVE_OUT_ID else UUID.randomUUID().toString(),
            propertyId = moveIn.propertyId,
            propertyLabel = moveIn.propertyLabel,
            addressText = moveIn.addressText,
            city = moveIn.city,
            floorUnit = moveIn.floorUnit,
            kind = ReportKind.MOVE_OUT,
            basedOnReportId = moveIn.id,
            version = 1,
            status = ReportStatus.DRAFT,
            dateDisplay = todayDisplayTR(),
            parties = moveIn.parties,
            rooms = copiedRooms,
            meters = carriedMeters,
            fixtures = moveIn.fixtures,
            keyCount = moveIn.keyCount,
            turkeyDetails = moveIn.turkeyDetails,
            createdAtIsoUtc = Instant.now().toString()
        ).let { if (it.isDemo) fillDemoMoveOut(it) else it }
        val moveOut = base.copy(manifestSha256 = base.computeManifestSha256())
        _reports.add(0, moveOut)
        persist()
        return moveOut
    }

    /** The sample move-out already shows one new crack, so the comparison has something to tell. */
    private fun fillDemoMoveOut(report: InspectionReport): InspectionReport = report.copy(
        rooms = report.rooms.map { room ->
            if (room.name != "Salon") return@map room
            room.copy(
                media = CaptureStep.standardSteps.map { step ->
                    MediaRecord(
                        id = "$DEMO_MOVE_OUT_MEDIA${step.key}",
                        roomId = room.id,
                        stepKey = step.key,
                        sha256 = IntegrityEngine.sha256Hex("cikis-${step.key}".toByteArray(Charsets.UTF_8)),
                        capturedAtIsoUtc = report.createdAtIsoUtc
                    )
                },
                damages = room.damages + DamageRecord(
                    id = UUID.randomUUID().toString(),
                    mediaId = "${DEMO_MOVE_OUT_MEDIA}walls",
                    circle = NormalizedCircle(0.62, 0.38, 0.13),
                    note = text(R.string.demo_note_crack),
                    severity = DamageSeverity.BROKEN
                )
            )
        }
    )

    companion object {
        const val FACE_TO_FACE = "yüz yüze, e-posta doğrulanmadı"
        const val LOCAL_IP = "unknown"
        const val DEMO_MOVE_OUT_MEDIA = "demo-cikis-"
    }
}

/** Something about saving that the person has to know. */
sealed interface StoreProblem {
    data class Recovered(val backupName: String) : StoreProblem
    data object NotSaved : StoreProblem
}
