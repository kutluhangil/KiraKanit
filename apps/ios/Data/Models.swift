import Foundation
import KiraKanitCore
import Observation

public struct PartyMember: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public var name: String
    public var role: PartyRole
    public var contactHint: String

    public init(id: String = UUID().uuidString, name: String, role: PartyRole, contactHint: String = "") {
        self.id = id
        self.name = name
        self.role = role
        self.contactHint = contactHint
    }
}

public struct DamageRecord: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let mediaId: String
    public var circle: NormalizedCircle
    public var note: String
    public var severity: DamageSeverity
    public var existedAtMoveIn: Bool

    public init(
        id: String = UUID().uuidString,
        mediaId: String,
        circle: NormalizedCircle = NormalizedCircle(centerX: 0.5, centerY: 0.5, radius: 0.14),
        note: String,
        severity: DamageSeverity,
        existedAtMoveIn: Bool = false
    ) {
        self.id = id
        self.mediaId = mediaId
        self.circle = circle
        self.note = note
        self.severity = severity
        self.existedAtMoveIn = existedAtMoveIn
    }
}

public struct MediaRecord: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let roomId: String
    public let stepKey: String
    public let kind: String // "photo" | "video"
    public let localFilename: String
    public let sha256: String
    public let capturedAtDevice: Date
    public var receivedAtServer: Date?
    public var width: Int
    public var height: Int
    public var uploaded: Bool

    public init(
        id: String = UUID().uuidString,
        roomId: String,
        stepKey: String,
        kind: String = "photo",
        localFilename: String = "",
        sha256: String,
        capturedAtDevice: Date = Date(),
        receivedAtServer: Date? = nil,
        width: Int = 1200,
        height: Int = 900,
        uploaded: Bool = false
    ) {
        self.id = id
        self.roomId = roomId
        self.stepKey = stepKey
        self.kind = kind
        self.localFilename = localFilename
        self.sha256 = sha256
        self.capturedAtDevice = capturedAtDevice
        self.receivedAtServer = receivedAtServer
        self.width = width
        self.height = height
        self.uploaded = uploaded
    }
}

public struct RoomRecord: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public var name: String
    public var sort: Int
    public var isMetersArea: Bool
    public var media: [MediaRecord]
    public var damages: [DamageRecord]

    public var isCompleted: Bool { !media.isEmpty }
    public var photoCount: Int { media.count }
    public var noteCount: Int { damages.count }

    public init(
        id: String = UUID().uuidString,
        name: String,
        sort: Int,
        isMetersArea: Bool = false,
        media: [MediaRecord] = [],
        damages: [DamageRecord] = []
    ) {
        self.id = id
        self.name = name
        self.sort = sort
        self.isMetersArea = isMetersArea
        self.media = media
        self.damages = damages
    }
}

public struct MeterReading: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public var kind: MeterKind
    public var value: String
    public var mediaId: String?
    public var ocrConfirmed: Bool

    public init(
        id: String = UUID().uuidString,
        kind: MeterKind,
        value: String = "",
        mediaId: String? = nil,
        ocrConfirmed: Bool = false
    ) {
        self.id = id
        self.kind = kind
        self.value = value
        self.mediaId = mediaId
        self.ocrConfirmed = ocrConfirmed
    }
}

public struct ApprovalRecord: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let partyName: String
    public let decision: String // "approved" | "disputed"
    public let note: String?
    public let verifiedEmail: String
    public let ipPrefix: String
    public let manifestSha256: String
    public let decidedAt: Date

    public init(
        id: String = UUID().uuidString,
        partyName: String,
        decision: String,
        note: String? = nil,
        verifiedEmail: String,
        ipPrefix: String,
        manifestSha256: String,
        decidedAt: Date = Date()
    ) {
        self.id = id
        self.partyName = partyName
        self.decision = decision
        self.note = note
        self.verifiedEmail = verifiedEmail
        self.ipPrefix = ipPrefix
        self.manifestSha256 = manifestSha256
        self.decidedAt = decidedAt
    }
}

public struct InspectionReport: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public var propertyId: String
    public var propertyLabel: String
    public var addressText: String
    public var city: String
    public var floorUnit: String
    public var kind: ReportKind
    public var basedOnReportId: String?
    public var version: Int
    public var status: ReportStatus
    public var manifestSha256: String?
    public var lockedAt: Date?
    public var createdAt: Date
    public var parties: [PartyMember]
    public var rooms: [RoomRecord]
    public var meters: [MeterReading]
    public var fixtures: [String]
    public var keyCount: Int
    public var approvals: [ApprovalRecord]

    public var completedRoomCount: Int {
        rooms.filter(\.isCompleted).count
    }

    public var totalRoomCount: Int {
        rooms.count
    }

    public var allDamages: [(roomName: String, damage: DamageRecord)] {
        rooms.flatMap { room in
            room.damages.map { (room.name, $0) }
        }
    }

    public func computeCurrentManifest() -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        let entries: [ManifestEntry] = rooms.flatMap { room in
            room.media.map { media in
                ManifestEntry(
                    mediaId: media.id,
                    roomId: room.id,
                    roomSort: room.sort,
                    stepKey: media.stepKey,
                    sha256: media.sha256,
                    capturedAtIsoUtc: formatter.string(from: media.capturedAtDevice)
                )
            }
        }
        return IntegrityEngine.computeManifestSha256(reportId: id, entries: entries)
    }

    public init(
        id: String = UUID().uuidString,
        propertyId: String = UUID().uuidString,
        propertyLabel: String,
        addressText: String,
        city: String = "İstanbul",
        floorUnit: String = "",
        kind: ReportKind = .moveIn,
        basedOnReportId: String? = nil,
        version: Int = 1,
        status: ReportStatus = .draft,
        manifestSha256: String? = nil,
        lockedAt: Date? = nil,
        createdAt: Date = Date(),
        parties: [PartyMember] = [],
        rooms: [RoomRecord] = InspectionReport.defaultRooms(),
        meters: [MeterReading] = MeterKind.allCases.map { MeterReading(kind: $0) },
        fixtures: [String] = [],
        keyCount: Int = 2,
        approvals: [ApprovalRecord] = []
    ) {
        self.id = id
        self.propertyId = propertyId
        self.propertyLabel = propertyLabel
        self.addressText = addressText
        self.city = city
        self.floorUnit = floorUnit
        self.kind = kind
        self.basedOnReportId = basedOnReportId
        self.version = version
        self.status = status
        self.manifestSha256 = manifestSha256
        self.lockedAt = lockedAt
        self.createdAt = createdAt
        self.parties = parties
        self.rooms = rooms
        self.meters = meters
        self.fixtures = fixtures
        self.keyCount = keyCount
        self.approvals = approvals
    }

    public static func defaultRooms() -> [RoomRecord] {
        let names = ["Salon", "Mutfak", "Banyo", "Yatak 1", "Yatak 2", "Balkon", "Antre", "WC", "Sayaçlar"]
        return names.enumerated().map { idx, name in
            RoomRecord(name: name, sort: idx + 1, isMetersArea: name == "Sayaçlar")
        }
    }
}

@MainActor
@Observable
public final class KiraKanitStore {
    public var reports: [InspectionReport]
    public var selectedReportId: String?
    public var selectedRoomId: String?
    public var hasCompletedOnboarding: Bool
    private let storageURL: URL?

    public var activeReport: InspectionReport? {
        if let id = selectedReportId, let found = reports.first(where: { $0.id == id }) {
            return found
        }
        return reports.first
    }

    public init(storageURL: URL? = nil, loadDemoIfEmpty: Bool = true) {
        self.storageURL = storageURL
        if let url = storageURL,
           let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode(PersistedState.self, from: data),
           !decoded.reports.isEmpty {
            self.reports = decoded.reports
            self.selectedReportId = decoded.selectedReportId ?? decoded.reports.first?.id
            self.selectedRoomId = decoded.reports.first?.rooms.first?.id
            self.hasCompletedOnboarding = decoded.hasCompletedOnboarding
        } else if loadDemoIfEmpty {
            let demo = KiraKanitStore.makeDemoReport()
            self.reports = [demo]
            self.selectedReportId = demo.id
            self.selectedRoomId = demo.rooms.first(where: { $0.name == "Mutfak" })?.id ?? demo.rooms.first?.id
            self.hasCompletedOnboarding = true
        } else {
            self.reports = []
            self.selectedReportId = nil
            self.selectedRoomId = nil
            self.hasCompletedOnboarding = false
        }
    }

    public static func defaultStorageURL() -> URL {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return dir.appendingPathComponent("kirakanit-store-v1.json")
    }

    public static func defaultUploadQueueURL() -> URL {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return dir.appendingPathComponent("kirakanit-upload-queue-v1.json")
    }

    public func markMediaUploaded(reportId: String, mediaId: String, serverReceivedAt: Date) {
        guard let rIdx = reports.firstIndex(where: { $0.id == reportId }) else { return }
        for rmIdx in reports[rIdx].rooms.indices {
            if let mIdx = reports[rIdx].rooms[rmIdx].media.firstIndex(where: { $0.id == mediaId }) {
                reports[rIdx].rooms[rmIdx].media[mIdx].uploaded = true
                reports[rIdx].rooms[rmIdx].media[mIdx].receivedAtServer = serverReceivedAt
                save()
                return
            }
        }
    }

    public func deleteAllLocalData() {
        reports = []
        selectedReportId = nil
        selectedRoomId = nil
        if let url = storageURL {
            try? FileManager.default.removeItem(at: url)
        }
        if let files = try? FileManager.default.contentsOfDirectory(at: mediaDirectoryURL, includingPropertiesForKeys: nil) {
            for f in files {
                try? FileManager.default.removeItem(at: f)
            }
        }
    }

    public var mediaDirectoryURL: URL {
        let base = storageURL?.deletingLastPathComponent()
            ?? FileManager.default.temporaryDirectory.appendingPathComponent("kirakanit-media")
        let dir = base.appendingPathComponent("media", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    @discardableResult
    public func createPropertyReport(
        label: String,
        addressText: String,
        city: String,
        floorUnit: String,
        keyCount: Int,
        parties: [PartyMember],
        fixtures: [String]
    ) -> InspectionReport {
        var report = InspectionReport(
            propertyLabel: label.trimmingCharacters(in: .whitespacesAndNewlines),
            addressText: addressText.trimmingCharacters(in: .whitespacesAndNewlines),
            city: city.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "İstanbul" : city,
            floorUnit: floorUnit.trimmingCharacters(in: .whitespacesAndNewlines),
            kind: .moveIn,
            version: 1,
            status: .draft,
            parties: parties,
            rooms: InspectionReport.defaultRooms(),
            fixtures: fixtures,
            keyCount: max(0, keyCount)
        )
        report.manifestSha256 = report.computeCurrentManifest()
        reports.insert(report, at: 0)
        selectedReportId = report.id
        selectedRoomId = report.rooms.first?.id
        hasCompletedOnboarding = true
        save()
        return report
    }

    @discardableResult
    public func addCustomRoom(reportId: String, name: String) -> RoomRecord? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let idx = reports.firstIndex(where: { $0.id == reportId }) else { return nil }
        guard reports[idx].status != .locked else { return nil }
        let nextSort = (reports[idx].rooms.map(\.sort).max() ?? 0) + 1
        let room = RoomRecord(name: trimmed, sort: nextSort)
        reports[idx].rooms.append(room)
        selectedRoomId = room.id
        save()
        return room
    }

    @discardableResult
    public func addCapturedMedia(
        reportId: String,
        roomId: String,
        stepKey: String,
        kind: String = "photo",
        rawBytes: Data,
        width: Int = 1200,
        height: Int = 900,
        capturedAt: Date = Date()
    ) -> MediaRecord? {
        guard let rIdx = reports.firstIndex(where: { $0.id == reportId }),
              reports[rIdx].status != .locked,
              let rmIdx = reports[rIdx].rooms.firstIndex(where: { $0.id == roomId })
        else { return nil }

        let sha256 = IntegrityEngine.sha256Hex(data: rawBytes)
        let ext = kind == "video" ? "mp4" : "jpg"
        let mediaId = UUID().uuidString
        let filename = "\(mediaId).\(ext)"
        let fileURL = mediaDirectoryURL.appendingPathComponent(filename)
        try? rawBytes.write(to: fileURL, options: .atomic)

        let record = MediaRecord(
            id: mediaId,
            roomId: roomId,
            stepKey: stepKey,
            kind: kind,
            localFilename: filename,
            sha256: sha256,
            capturedAtDevice: capturedAt,
            receivedAtServer: nil,
            width: width,
            height: height,
            uploaded: false
        )
        reports[rIdx].rooms[rmIdx].media.append(record)
        reports[rIdx].manifestSha256 = reports[rIdx].computeCurrentManifest()
        save()
        return record
    }

    public func loadMediaData(filename: String) -> Data? {
        guard !filename.isEmpty else { return nil }
        return try? Data(contentsOf: mediaDirectoryURL.appendingPathComponent(filename))
    }

    @discardableResult
    public func addDamage(
        reportId: String,
        roomId: String,
        mediaId: String,
        circle: NormalizedCircle,
        note: String,
        severity: DamageSeverity,
        existedAtMoveIn: Bool = false
    ) -> DamageRecord? {
        guard let rIdx = reports.firstIndex(where: { $0.id == reportId }),
              reports[rIdx].status != .locked,
              let rmIdx = reports[rIdx].rooms.firstIndex(where: { $0.id == roomId })
        else { return nil }
        let record = DamageRecord(
            mediaId: mediaId,
            circle: circle,
            note: note.trimmingCharacters(in: .whitespacesAndNewlines),
            severity: severity,
            existedAtMoveIn: existedAtMoveIn
        )
        reports[rIdx].rooms[rmIdx].damages.append(record)
        save()
        return record
    }

    public func updateMeter(
        reportId: String,
        kind: MeterKind,
        value: String,
        mediaId: String? = nil,
        ocrConfirmed: Bool = true
    ) {
        guard let rIdx = reports.firstIndex(where: { $0.id == reportId }),
              reports[rIdx].status != .locked
        else { return }
        if let mIdx = reports[rIdx].meters.firstIndex(where: { $0.kind == kind }) {
            reports[rIdx].meters[mIdx].value = value.trimmingCharacters(in: .whitespacesAndNewlines)
            if let mediaId { reports[rIdx].meters[mIdx].mediaId = mediaId }
            reports[rIdx].meters[mIdx].ocrConfirmed = ocrConfirmed
        } else {
            reports[rIdx].meters.append(MeterReading(kind: kind, value: value, mediaId: mediaId, ocrConfirmed: ocrConfirmed))
        }
        save()
    }

    @discardableResult
    public func recordApproval(
        reportId: String,
        partyName: String,
        decision: String,
        note: String? = nil,
        verifiedEmail: String,
        ipAddress: String
    ) -> ApprovalRecord? {
        guard let rIdx = reports.firstIndex(where: { $0.id == reportId }),
              reports[rIdx].status != .locked
        else { return nil }
        let manifest = reports[rIdx].computeCurrentManifest()
        reports[rIdx].manifestSha256 = manifest
        let approval = ApprovalRecord(
            partyName: partyName,
            decision: decision,
            note: note,
            verifiedEmail: verifiedEmail.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
            ipPrefix: IntegrityEngine.extractIpPrefix(ipAddress),
            manifestSha256: manifest
        )
        reports[rIdx].approvals.append(approval)
        if decision == "approved" {
            reports[rIdx].status = .locked
            reports[rIdx].lockedAt = Date()
        } else {
            reports[rIdx].status = .disputed
        }
        save()
        return approval
    }

    /// Creates a new editable version (v+1) from a locked/approved report while preserving the original locked version.
    @discardableResult
    public func createNewVersion(fromReportId: String) -> InspectionReport? {
        guard let source = reports.first(where: { $0.id == fromReportId }) else { return nil }
        var next = source
        next = InspectionReport(
            id: UUID().uuidString,
            propertyLabel: source.propertyLabel,
            addressText: source.addressText,
            city: source.city,
            floorUnit: source.floorUnit,
            kind: source.kind,
            basedOnReportId: source.basedOnReportId,
            version: source.version + 1,
            status: .draft,
            manifestSha256: nil,
            lockedAt: nil,
            createdAt: Date(),
            parties: source.parties,
            rooms: source.rooms,
            meters: source.meters,
            fixtures: source.fixtures,
            keyCount: source.keyCount,
            approvals: []
        )
        next.manifestSha256 = next.computeCurrentManifest()
        reports.insert(next, at: 0)
        selectedReportId = next.id
        save()
        return next
    }

    /// Creates a move-out report copying room structure from move-in and carrying over move-in damages with existedAtMoveIn = true.
    @discardableResult
    public func createMoveOutReport(fromMoveInId: String) -> InspectionReport? {
        guard let moveIn = reports.first(where: { $0.id == fromMoveInId && $0.kind == .moveIn }) else { return nil }
        let copiedRooms: [RoomRecord] = moveIn.rooms.map { srcRoom in
            let carriedDamages = srcRoom.damages.map { dmg in
                DamageRecord(
                    mediaId: dmg.mediaId,
                    circle: dmg.circle,
                    note: dmg.note,
                    severity: dmg.severity,
                    existedAtMoveIn: true
                )
            }
            return RoomRecord(
                name: srcRoom.name,
                sort: srcRoom.sort,
                isMetersArea: srcRoom.isMetersArea,
                media: [],
                damages: carriedDamages
            )
        }
        var moveOut = InspectionReport(
            propertyLabel: moveIn.propertyLabel,
            addressText: moveIn.addressText,
            city: moveIn.city,
            floorUnit: moveIn.floorUnit,
            kind: .moveOut,
            basedOnReportId: moveIn.id,
            version: 1,
            status: .draft,
            parties: moveIn.parties,
            rooms: copiedRooms,
            meters: MeterKind.allCases.map { MeterReading(kind: $0) },
            fixtures: moveIn.fixtures,
            keyCount: moveIn.keyCount
        )
        moveOut.manifestSha256 = moveOut.computeCurrentManifest()
        reports.insert(moveOut, at: 0)
        selectedReportId = moveOut.id
        selectedRoomId = moveOut.rooms.first?.id
        save()
        return moveOut
    }

    public func pairedMoveInReport(for report: InspectionReport) -> InspectionReport? {
        if report.kind == .moveOut, let baseId = report.basedOnReportId {
            return reports.first(where: { $0.id == baseId })
        }
        return report.kind == .moveIn ? report : nil
    }

    public func pairedMoveOutReport(for report: InspectionReport) -> InspectionReport? {
        if report.kind == .moveOut { return report }
        return reports.first(where: { $0.kind == .moveOut && $0.basedOnReportId == report.id })
    }

    public func save() {
        guard let url = storageURL else { return }
        let payload = PersistedState(
            reports: reports,
            selectedReportId: selectedReportId,
            hasCompletedOnboarding: hasCompletedOnboarding
        )
        if let encoded = try? JSONEncoder().encode(payload) {
            try? encoded.write(to: url, options: .atomic)
        }
    }

    private struct PersistedState: Codable {
        let reports: [InspectionReport]
        let selectedReportId: String?
        let hasCompletedOnboarding: Bool
    }

    public static func makeDemoReport() -> InspectionReport {
        let demoDate = ISO8601DateFormatter().date(from: "2026-03-03T07:42:00Z") ?? Date()
        let salonMedia = (0..<14).map { idx in
            let step = CaptureStep.standardSteps[idx % CaptureStep.standardSteps.count]
            let hash = IntegrityEngine.sha256Hex(data: Data("salon-\(idx)".utf8))
            return MediaRecord(id: "demo-salon-\(idx)", roomId: "r-salon", stepKey: step.key, sha256: hash, capturedAtDevice: demoDate, receivedAtServer: demoDate, uploaded: true)
        }
        let mutfakMedia = (0..<11).map { idx in
            let step = CaptureStep.standardSteps[idx % CaptureStep.standardSteps.count]
            let hash = IntegrityEngine.sha256Hex(data: Data("mutfak-\(idx)".utf8))
            return MediaRecord(id: "demo-mutfak-\(idx)", roomId: "r-mutfak", stepKey: step.key, sha256: hash, capturedAtDevice: demoDate, receivedAtServer: demoDate, uploaded: true)
        }
        func simpleMedia(roomId: String, count: Int) -> [MediaRecord] {
            (0..<count).map { idx in
                let step = CaptureStep.standardSteps[idx % CaptureStep.standardSteps.count]
                let hash = IntegrityEngine.sha256Hex(data: Data("\(roomId)-\(idx)".utf8))
                return MediaRecord(id: "demo-\(roomId)-\(idx)", roomId: roomId, stepKey: step.key, sha256: hash, capturedAtDevice: demoDate, receivedAtServer: demoDate, uploaded: true)
            }
        }

        let rooms: [RoomRecord] = [
            RoomRecord(
                id: "r-salon",
                name: "Salon",
                sort: 1,
                media: salonMedia,
                damages: [
                    DamageRecord(mediaId: "demo-salon-1", circle: NormalizedCircle(centerX: 0.34, centerY: 0.58, radius: 0.12), note: "Pencere yanı parkede yüzeysel çizik", severity: .scratch, existedAtMoveIn: true),
                    DamageRecord(mediaId: "demo-salon-2", circle: NormalizedCircle(centerX: 0.65, centerY: 0.42, radius: 0.10), note: "Klima alt duvarında boya lekesi", severity: .stain, existedAtMoveIn: true)
                ]
            ),
            RoomRecord(
                id: "r-mutfak",
                name: "Mutfak",
                sort: 2,
                media: mutfakMedia,
                damages: [
                    DamageRecord(mediaId: "demo-mutfak-0", circle: NormalizedCircle(centerX: 0.28, centerY: 0.48, radius: 0.14), note: "Tezgâh sol köşede ince çizik", severity: .scratch, existedAtMoveIn: true)
                ]
            ),
            RoomRecord(id: "r-banyo", name: "Banyo", sort: 3),
            RoomRecord(id: "r-yatak1", name: "Yatak 1", sort: 4, media: simpleMedia(roomId: "r-yatak1", count: 6)),
            RoomRecord(id: "r-yatak2", name: "Yatak 2", sort: 5, media: simpleMedia(roomId: "r-yatak2", count: 5)),
            RoomRecord(id: "r-balkon", name: "Balkon", sort: 6, media: simpleMedia(roomId: "r-balkon", count: 4)),
            RoomRecord(id: "r-antre", name: "Antre", sort: 7, media: simpleMedia(roomId: "r-antre", count: 4)),
            RoomRecord(id: "r-wc", name: "WC", sort: 8, media: simpleMedia(roomId: "r-wc", count: 3)),
            RoomRecord(id: "r-sayac", name: "Sayaçlar", sort: 9, isMetersArea: true)
        ]

        var report = InspectionReport(
            id: "demo-kadikoy-giris",
            propertyLabel: "Kadıköy daire",
            addressText: "Caferağa Mah. Moda Cad. No:14/6 Kadıköy",
            city: "İstanbul",
            floorUnit: "Kat 3 · Daire 6",
            kind: .moveIn,
            version: 1,
            status: .sent,
            createdAt: demoDate,
            parties: [
                PartyMember(name: "Ayşe Yılmaz", role: .tenant, contactHint: "ayse@ornek.tr"),
                PartyMember(name: "Mehmet Özdemir", role: .landlord, contactHint: "mehmet@ornek.tr")
            ],
            rooms: rooms,
            meters: [
                MeterReading(kind: .electric, value: "14820", ocrConfirmed: true),
                MeterReading(kind: .water, value: "", ocrConfirmed: false),
                MeterReading(kind: .gas, value: "", ocrConfirmed: false)
            ],
            fixtures: ["Kombi (çalışıyor)", "Ankastre ocak ve davlumbaz", "Salon perdeleri"],
            keyCount: 3
        )
        report.manifestSha256 = report.computeCurrentManifest()
        return report
    }
}
