package dev.kutluhangil.kirakanit.data

import dev.kutluhangil.kirakanit.core.integrity.CaptureStep
import dev.kutluhangil.kirakanit.core.integrity.DamageSeverity
import dev.kutluhangil.kirakanit.core.integrity.IntegrityEngine
import dev.kutluhangil.kirakanit.core.integrity.MeterKind
import dev.kutluhangil.kirakanit.core.integrity.NormalizedCircle
import dev.kutluhangil.kirakanit.core.integrity.PartyRole
import dev.kutluhangil.kirakanit.core.integrity.ReportKind
import dev.kutluhangil.kirakanit.core.integrity.ReportStatus
import java.time.Instant
import java.util.UUID

class ReportRepository(initialReports: List<InspectionReport> = listOf(InspectionReport.demoReport())) {
    private val _reports = initialReports.toMutableList()
    val reports: List<InspectionReport> get() = _reports.toList()

    fun createPropertyReport(
        label: String,
        addressText: String,
        city: String = "İstanbul",
        floorUnit: String = "",
        keyCount: Int = 2,
        parties: List<PartyMember> = emptyList(),
        fixtures: List<String> = emptyList()
    ): InspectionReport {
        val defaultRoomNames = listOf("Salon", "Mutfak", "Banyo", "Yatak 1", "Yatak 2", "Balkon", "Antre", "WC", "Sayaçlar")
        val rooms = defaultRoomNames.mapIndexed { idx, name ->
            RoomRecord(
                id = UUID.randomUUID().toString(),
                name = name,
                sort = idx + 1,
                isMetersArea = name == "Sayaçlar"
            )
        }
        val base = InspectionReport(
            id = UUID.randomUUID().toString(),
            propertyLabel = label.trim(),
            addressText = addressText.trim(),
            city = city.trim().ifEmpty { "İstanbul" },
            floorUnit = floorUnit.trim(),
            kind = ReportKind.MOVE_IN,
            version = 1,
            status = ReportStatus.DRAFT,
            parties = parties,
            rooms = rooms,
            fixtures = fixtures,
            keyCount = keyCount.coerceAtLeast(0)
        )
        val withHash = base.copy(manifestSha256 = base.computeManifestSha256())
        _reports.add(0, withHash)
        return withHash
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
        val updatedRooms = report.rooms.toMutableList()
        val room = updatedRooms[rmIdx]
        updatedRooms[rmIdx] = room.copy(media = room.media + media)
        val updatedBase = report.copy(rooms = updatedRooms)
        val updated = updatedBase.copy(manifestSha256 = updatedBase.computeManifestSha256())
        _reports[rIdx] = updated
        return updated to media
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
        return updated
    }

    fun updateMeter(
        reportId: String,
        kind: MeterKind,
        value: String,
        ocrConfirmed: Boolean = true
    ): InspectionReport? {
        val rIdx = _reports.indexOfFirst { it.id == reportId }
        if (rIdx < 0 || _reports[rIdx].status == ReportStatus.LOCKED) return null
        val report = _reports[rIdx]
        val updatedMeters = report.meters.map {
            if (it.kind == kind) it.copy(value = value.trim(), ocrConfirmed = ocrConfirmed) else it
        }
        val updated = report.copy(meters = updatedMeters)
        _reports[rIdx] = updated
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
        val nextStatus = if (decision == "approved") ReportStatus.LOCKED else ReportStatus.DISPUTED
        val updated = report.copy(
            status = nextStatus,
            manifestSha256 = manifest
        )
        _reports[rIdx] = updated
        // ipPrefix & verifiedEmail are persisted in approval record on server / local log
        require(ipPrefix.isNotEmpty() && verifiedEmail.contains("@"))
        return updated
    }

    fun createNewVersion(fromReportId: String): InspectionReport? {
        val source = _reports.firstOrNull { it.id == fromReportId } ?: return null
        val nextBase = source.copy(
            id = UUID.randomUUID().toString(),
            version = source.version + 1,
            status = ReportStatus.DRAFT
        )
        val next = nextBase.copy(manifestSha256 = nextBase.computeManifestSha256())
        _reports.add(0, next)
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
        val base = InspectionReport(
            id = UUID.randomUUID().toString(),
            propertyLabel = moveIn.propertyLabel,
            addressText = moveIn.addressText,
            city = moveIn.city,
            floorUnit = moveIn.floorUnit,
            kind = ReportKind.MOVE_OUT,
            basedOnReportId = moveIn.id,
            version = 1,
            status = ReportStatus.DRAFT,
            parties = moveIn.parties,
            rooms = copiedRooms,
            meters = MeterKind.entries.map { MeterReading(it) },
            fixtures = moveIn.fixtures,
            keyCount = moveIn.keyCount
        )
        val moveOut = base.copy(manifestSha256 = base.computeManifestSha256())
        _reports.add(0, moveOut)
        return moveOut
    }
}
