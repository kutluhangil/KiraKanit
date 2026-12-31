package dev.kutluhangil.kirakanit.data

import dev.kutluhangil.kirakanit.core.integrity.DamageSeverity
import dev.kutluhangil.kirakanit.core.integrity.IntegrityEngine
import dev.kutluhangil.kirakanit.core.integrity.MeterKind
import dev.kutluhangil.kirakanit.core.integrity.NormalizedCircle
import dev.kutluhangil.kirakanit.core.integrity.ReportKind
import dev.kutluhangil.kirakanit.core.integrity.ReportStatus
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json
import java.io.File
import java.time.Instant
import java.time.LocalDate
import java.time.format.DateTimeFormatter
import java.util.Locale
import java.util.UUID

class ReportRepository(
    initialReports: List<InspectionReport> = listOf(InspectionReport.demoReport()),
    private val storageFile: File? = null,
    private val mediaDir: File? = null
) {
    private val json = Json { ignoreUnknownKeys = true; prettyPrint = true }
    private val _reports: MutableList<InspectionReport> = loadInitial(initialReports)
    val reports: List<InspectionReport> get() = _reports.toList()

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
                return mutableListOf()
            }
        }
        return fallback.toMutableList()
    }

    private fun persist() {
        val file = storageFile ?: return
        file.parentFile?.mkdirs()
        val tmp = File(file.parentFile, "${file.name}.tmp")
        tmp.writeText(json.encodeToString(_reports), Charsets.UTF_8)
        if (!tmp.renameTo(file)) {
            file.writeText(tmp.readText(Charsets.UTF_8), Charsets.UTF_8)
            tmp.delete()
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

    fun markReportSent(reportId: String, manifestSha256: String): InspectionReport? {
        val rIdx = _reports.indexOfFirst { it.id == reportId }
        if (rIdx < 0 || _reports[rIdx].status == ReportStatus.LOCKED) return null
        val updated = _reports[rIdx].copy(status = ReportStatus.SENT, manifestSha256 = manifestSha256)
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
            turkeyDetails = turkeyDetails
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

        val mediaId = UUID.randomUUID().toString()
        val ext = if (kind == "video") "mp4" else "jpg"
        mediaDir?.let { dir ->
            dir.mkdirs()
            File(dir, "$mediaId.$ext").writeBytes(rawBytes)
        }

        val media = MediaRecord(
            id = mediaId,
            roomId = roomId,
            stepKey = stepKey,
            kind = kind,
            sha256 = IntegrityEngine.sha256Hex(rawBytes),
            capturedAtIsoUtc = capturedAtIsoUtc,
            uploaded = false
        )
        val updatedRooms = report.rooms.toMutableList()
        val room = updatedRooms[rmIdx]
        updatedRooms[rmIdx] = room.copy(media = room.media + media)
        val updatedBase = report.copy(rooms = updatedRooms)
        val updated = updatedBase.copy(manifestSha256 = updatedBase.computeManifestSha256())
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
        val base = report.copy(rooms = updatedRooms)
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
        subscriberNo: String? = null
    ): InspectionReport? {
        val rIdx = _reports.indexOfFirst { it.id == reportId }
        if (rIdx < 0 || _reports[rIdx].status == ReportStatus.LOCKED) return null
        val report = _reports[rIdx]
        val updatedMeters = report.meters.map {
            if (it.kind == kind) it.copy(
                value = value.trim(),
                subscriberNo = subscriberNo?.trim() ?: it.subscriberNo,
                ocrConfirmed = ocrConfirmed
            ) else it
        }
        val updated = report.copy(meters = updatedMeters)
        _reports[rIdx] = updated
        persist()
        return updated
    }

    fun applyRemoteStatus(
        reportId: String,
        status: ReportStatus,
        approvals: List<ApprovalRecord>
    ): InspectionReport? {
        val rIdx = _reports.indexOfFirst { it.id == reportId }
        if (rIdx < 0) return null
        val current = _reports[rIdx]
        val updated = current.copy(
            status = status,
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
        require(ipPrefix.isNotEmpty() && verifiedEmail.contains("@"))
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
            manifestSha256 = manifest,
            approvals = report.approvals + approval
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
                val newMediaId = UUID.randomUUID().toString()
                mediaIdMap[m.id] = newMediaId
                val srcFile = mediaFileFor(m)
                if (srcFile != null && mediaDir != null) {
                    val ext = if (m.kind == "video") "mp4" else "jpg"
                    runCatching { srcFile.copyTo(File(mediaDir, "$newMediaId.$ext"), overwrite = true) }
                }
                m.copy(id = newMediaId, uploaded = false, receivedAtServerIsoUtc = null)
            }
            val clonedDamages = srcRoom.damages.map { d ->
                d.copy(id = UUID.randomUUID().toString(), mediaId = mediaIdMap[d.mediaId] ?: d.mediaId)
            }
            srcRoom.copy(id = newRoomId, media = clonedMedia, damages = clonedDamages)
        }
        val nextBase = source.copy(
            id = UUID.randomUUID().toString(),
            version = source.version + 1,
            status = ReportStatus.DRAFT,
            dateDisplay = todayDisplayTR(),
            parties = clonedParties,
            rooms = clonedRooms,
            approvals = emptyList()
        )
        val next = nextBase.copy(manifestSha256 = nextBase.computeManifestSha256())
        _reports.add(0, next)
        persist()
        return next
    }

    fun createMoveOutReport(fromMoveInId: String): InspectionReport? {
        val moveIn = _reports.firstOrNull { it.id == fromMoveInId && it.kind == ReportKind.MOVE_IN } ?: return null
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
            id = UUID.randomUUID().toString(),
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
            turkeyDetails = moveIn.turkeyDetails
        )
        val moveOut = base.copy(manifestSha256 = base.computeManifestSha256())
        _reports.add(0, moveOut)
        persist()
        return moveOut
    }
}
