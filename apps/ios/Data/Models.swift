import CryptoKit
import Foundation
import KiraKanitCore
import Observation

public enum ApartmentType: String, Codable, CaseIterable, Sendable {
    case studio = "1+0"
    case onePlusOne = "1+1"
    case twoPlusOne = "2+1"
    case threePlusOne = "3+1"
    case duplex = "Dubleks"

    public var labelTR: String { rawValue }

    public var defaultRoomNames: [String] {
        switch self {
        case .studio:
            return ["Salon / Yaşam", "Mutfak", "Banyo", "Antre", "Sayaçlar"]
        case .onePlusOne:
            return ["Salon", "Mutfak", "Banyo", "Yatak 1", "Balkon", "Antre", "Sayaçlar"]
        case .twoPlusOne:
            return ["Salon", "Mutfak", "Banyo", "Yatak 1", "Yatak 2", "Balkon", "Antre", "WC", "Sayaçlar"]
        case .threePlusOne:
            return ["Salon", "Mutfak", "Banyo", "Yatak 1", "Yatak 2", "Yatak 3", "Balkon", "Antre", "WC", "Sayaçlar"]
        case .duplex:
            return ["Salon", "Mutfak", "Banyo", "Üst Banyo", "Yatak 1", "Yatak 2", "Yatak 3", "Teras / Balkon", "Antre", "Sayaçlar"]
        }
    }
}

public enum PaintCondition: String, Codable, CaseIterable, Sendable {
    case freshlyPainted = "Yeni boyalı"
    case cleanMinorWear = "Temiz (hafif izli)"
    case unpainted = "Boyasız teslim"
    case tenantWillPaint = "Kiracı boyayacak"

    public var labelTR: String { rawValue }
}

public struct KeyInventory: Codable, Equatable, Sendable {
    public var doorKeys: Int
    public var lockChanged: Bool
    public var buildingTags: Int
    public var garageRemotes: Int
    public var mailboxKeys: Int
    public var siteCards: Int

    public var totalCount: Int {
        doorKeys + buildingTags + garageRemotes + mailboxKeys + siteCards
    }

    public init(
        doorKeys: Int = 2,
        lockChanged: Bool = false,
        buildingTags: Int = 2,
        garageRemotes: Int = 0,
        mailboxKeys: Int = 1,
        siteCards: Int = 0
    ) {
        self.doorKeys = doorKeys
        self.lockChanged = lockChanged
        self.buildingTags = buildingTags
        self.garageRemotes = garageRemotes
        self.mailboxKeys = mailboxKeys
        self.siteCards = siteCards
    }
}

public struct DepositInfo: Codable, Equatable, Sendable {
    public var amount: String
    public var currency: String // "TL" | "USD" | "EUR" | "Gram Altın"
    public var paymentMethod: String // "IBAN / Havale" | "Elden" | "Vadeli Hesap (TBK 342)"
    public var refundNote: String

    public init(
        amount: String = "",
        currency: String = "TL",
        paymentMethod: String = "IBAN / Havale",
        refundNote: String = ""
    ) {
        self.amount = amount
        self.currency = currency
        self.paymentMethod = paymentMethod
        self.refundNote = refundNote
    }
}

public struct SystemChecklist: Codable, Equatable, Sendable {
    public var combiStatus: String
    public var dampnessStatus: String
    public var windowsStatus: String
    public var plumbingStatus: String

    public init(
        combiStatus: String = "Çalışıyor",
        dampnessStatus: String = "Rutubet / küf yok",
        windowsStatus: String = "Pimapen ve kilitler sağlam",
        plumbingStatus: String = "Musluk / sifon kaçağı yok"
    ) {
        self.combiStatus = combiStatus
        self.dampnessStatus = dampnessStatus
        self.windowsStatus = windowsStatus
        self.plumbingStatus = plumbingStatus
    }
}

public struct MoveOutHandover: Codable, Equatable, Sendable {
    public var keysReturnedAt: String
    public var receivedBy: String
    public var tbk335Statement: String

    public init(keysReturnedAt: String = "", receivedBy: String = "", tbk335Statement: String = "") {
        self.keysReturnedAt = keysReturnedAt
        self.receivedBy = receivedBy
        self.tbk335Statement = tbk335Statement
    }
}

public struct TurkeyHandoverDetails: Codable, Equatable, Sendable {
    public var apartmentType: ApartmentType
    public var furnished: Bool
    public var paintCondition: PaintCondition
    public var paintNote: String
    public var keys: KeyInventory
    public var deposit: DepositInfo
    public var duesCleared: Bool
    public var duesNote: String
    public var systems: SystemChecklist
    public var handover: MoveOutHandover

    public init(
        apartmentType: ApartmentType = .twoPlusOne,
        furnished: Bool = false,
        paintCondition: PaintCondition = .cleanMinorWear,
        paintNote: String = "",
        keys: KeyInventory = KeyInventory(),
        deposit: DepositInfo = DepositInfo(),
        duesCleared: Bool = true,
        duesNote: String = "",
        systems: SystemChecklist = SystemChecklist(),
        handover: MoveOutHandover = MoveOutHandover()
    ) {
        self.apartmentType = apartmentType
        self.furnished = furnished
        self.paintCondition = paintCondition
        self.paintNote = paintNote
        self.keys = keys
        self.deposit = deposit
        self.duesCleared = duesCleared
        self.duesNote = duesNote
        self.systems = systems
        self.handover = handover
    }

    public func pdfSummaryLines() -> [String] {
        var lines: [String] = []
        let furn = furnished ? "Eşyalı" : "Boş"
        let paintTail = paintNote.isEmpty ? "" : " (\(paintNote))"
        lines.append("Daire: \(apartmentType.labelTR) · \(furn) · Boya: \(paintCondition.labelTR)\(paintTail)")
        let lockInfo = keys.lockChanged ? " (kilit değiştirildi)" : ""
        lines.append("Anahtar/Kart: Çelik kapı \(keys.doorKeys)\(lockInfo), Bina tag \(keys.buildingTags), Kumanda \(keys.garageRemotes), Posta/Depo \(keys.mailboxKeys), Site kartı \(keys.siteCards)")
        if !deposit.amount.trimmingCharacters(in: .whitespaces).isEmpty {
            let refundTail = deposit.refundNote.isEmpty ? "" : " · Not: \(deposit.refundNote)"
            lines.append("Depozito: \(deposit.amount) \(deposit.currency) (\(deposit.paymentMethod))\(refundTail)")
        }
        let duesText = duesCleared ? "Geçmiş dönem aidat/fatura borcu yoktur" : "Devredilen borç/not: \(duesNote.isEmpty ? "Belirtilmedi" : duesNote)"
        lines.append("Aidat/Fatura: \(duesText)")
        lines.append("Kontroller: Kombi: \(systems.combiStatus) · Nem: \(systems.dampnessStatus)")
        lines.append("Tesisat/Doğrama: \(systems.plumbingStatus) · \(systems.windowsStatus)")
        if !handover.tbk335Statement.isEmpty || !handover.receivedBy.isEmpty {
            let who = handover.receivedBy.isEmpty ? "" : "Teslim alan: \(handover.receivedBy) · "
            let when = handover.keysReturnedAt.isEmpty ? "" : "\(handover.keysReturnedAt) · "
            lines.append("TBK md. 335 Tahliye Şerhi: \(who)\(when)\(handover.tbk335Statement)")
        }
        return lines
    }

    public func toDictionary() -> [String: Any] {
        [
            "apartmentType": apartmentType.rawValue,
            "furnished": furnished,
            "paintCondition": paintCondition.rawValue,
            "paintNote": paintNote,
            "keys": [
                "doorKeys": keys.doorKeys,
                "lockChanged": keys.lockChanged,
                "buildingTags": keys.buildingTags,
                "garageRemotes": keys.garageRemotes,
                "mailboxKeys": keys.mailboxKeys,
                "siteCards": keys.siteCards
            ],
            "deposit": [
                "amount": deposit.amount,
                "currency": deposit.currency,
                "paymentMethod": deposit.paymentMethod,
                "refundNote": deposit.refundNote
            ],
            "duesCleared": duesCleared,
            "duesNote": duesNote,
            "systems": [
                "combiStatus": systems.combiStatus,
                "dampnessStatus": systems.dampnessStatus,
                "windowsStatus": systems.windowsStatus,
                "plumbingStatus": systems.plumbingStatus
            ],
            "handover": [
                "keysReturnedAt": handover.keysReturnedAt,
                "receivedBy": handover.receivedBy,
                "tbk335Statement": handover.tbk335Statement
            ]
        ]
    }
}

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
    public var subscriberNo: String
    public var mediaId: String?
    public var ocrConfirmed: Bool

    public init(
        id: String = UUID().uuidString,
        kind: MeterKind,
        value: String = "",
        subscriberNo: String = "",
        mediaId: String? = nil,
        ocrConfirmed: Bool = false
    ) {
        self.id = id
        self.kind = kind
        self.value = value
        self.subscriberNo = subscriberNo
        self.mediaId = mediaId
        self.ocrConfirmed = ocrConfirmed
    }

    private enum CodingKeys: String, CodingKey {
        case id, kind, value, subscriberNo, mediaId, ocrConfirmed
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        kind = try c.decode(MeterKind.self, forKey: .kind)
        value = try c.decodeIfPresent(String.self, forKey: .value) ?? ""
        subscriberNo = try c.decodeIfPresent(String.self, forKey: .subscriberNo) ?? ""
        mediaId = try c.decodeIfPresent(String.self, forKey: .mediaId)
        ocrConfirmed = try c.decodeIfPresent(Bool.self, forKey: .ocrConfirmed) ?? false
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
    public var turkeyDetails: TurkeyHandoverDetails
    /// Fingerprint of everything the other party could see when the link was sent.
    public var sentContent: String?

    public static let demoId = "demo-kadikoy-giris"
    public static let demoMoveOutId = "demo-kadikoy-cikis"

    /// Sample reports never reach the server and never ask for a purchase.
    public var isDemo: Bool { id.hasPrefix("demo-kadikoy-") }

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

    /// Covers notes, meters and handover details too; the manifest covers only photos and videos.
    public func contentFingerprint() -> String {
        var copy = self
        copy.status = .draft
        copy.manifestSha256 = nil
        copy.lockedAt = nil
        copy.approvals = []
        copy.sentContent = nil
        for room in copy.rooms.indices {
            for item in copy.rooms[room].media.indices {
                copy.rooms[room].media[item].uploaded = false
                copy.rooms[room].media[item].receivedAtServer = nil
            }
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        encoder.dateEncodingStrategy = .iso8601
        return IntegrityEngine.sha256Hex(data: (try? encoder.encode(copy)) ?? Data())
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
        approvals: [ApprovalRecord] = [],
        turkeyDetails: TurkeyHandoverDetails = TurkeyHandoverDetails()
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
        self.turkeyDetails = turkeyDetails
    }

    private enum CodingKeys: String, CodingKey {
        case id, propertyId, propertyLabel, addressText, city, floorUnit, kind, basedOnReportId
        case version, status, manifestSha256, lockedAt, createdAt, parties, rooms, meters
        case fixtures, keyCount, approvals, turkeyDetails, sentContent
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        propertyId = try c.decodeIfPresent(String.self, forKey: .propertyId) ?? UUID().uuidString
        propertyLabel = try c.decode(String.self, forKey: .propertyLabel)
        addressText = try c.decodeIfPresent(String.self, forKey: .addressText) ?? ""
        city = try c.decodeIfPresent(String.self, forKey: .city) ?? "İstanbul"
        floorUnit = try c.decodeIfPresent(String.self, forKey: .floorUnit) ?? ""
        kind = try c.decodeIfPresent(ReportKind.self, forKey: .kind) ?? .moveIn
        basedOnReportId = try c.decodeIfPresent(String.self, forKey: .basedOnReportId)
        version = try c.decodeIfPresent(Int.self, forKey: .version) ?? 1
        status = try c.decodeIfPresent(ReportStatus.self, forKey: .status) ?? .draft
        manifestSha256 = try c.decodeIfPresent(String.self, forKey: .manifestSha256)
        lockedAt = try c.decodeIfPresent(Date.self, forKey: .lockedAt)
        createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
        parties = try c.decodeIfPresent([PartyMember].self, forKey: .parties) ?? []
        rooms = try c.decodeIfPresent([RoomRecord].self, forKey: .rooms) ?? InspectionReport.defaultRooms()
        meters = try c.decodeIfPresent([MeterReading].self, forKey: .meters) ?? MeterKind.allCases.map { MeterReading(kind: $0) }
        fixtures = try c.decodeIfPresent([String].self, forKey: .fixtures) ?? []
        keyCount = try c.decodeIfPresent(Int.self, forKey: .keyCount) ?? 2
        approvals = try c.decodeIfPresent([ApprovalRecord].self, forKey: .approvals) ?? []
        turkeyDetails = try c.decodeIfPresent(TurkeyHandoverDetails.self, forKey: .turkeyDetails) ?? TurkeyHandoverDetails()
        sentContent = try c.decodeIfPresent(String.self, forKey: .sentContent)
    }

    public static func defaultRooms(for type: ApartmentType = .twoPlusOne) -> [RoomRecord] {
        type.defaultRoomNames.enumerated().map { idx, name in
            RoomRecord(name: name, sort: idx + 1, isMetersArea: name == "Sayaçlar")
        }
    }

    /// A fully built home for screens that only show the model.
    public static func sampleRooms() -> [RoomRecord] {
        defaultRooms().map { room in
            var built = room
            built.media = [MediaRecord(roomId: room.id, stepKey: "wide", sha256: "")]
            return built
        }
    }

    public static func defaultFixtures(furnished: Bool) -> [String] {
        if furnished {
            return [
                "Kombi (çalışıyor)",
                "Ankastre ocak ve davlumbaz",
                "Buzdolabı",
                "Çamaşır makinesi",
                "Bulaşık makinesi",
                "Koltuk takımı ve yemek masası",
                "Yatak ve gardırop",
                "Perdeler ve aydınlatmalar"
            ]
        }
        return ["Kombi (çalışıyor)", "Ankastre ocak ve davlumbaz", "Perdeler"]
    }
}

@MainActor
@Observable
public final class KiraKanitStore {
    public var reports: [InspectionReport]
    public var selectedReportId: String?
    public var selectedRoomId: String?
    public var hasCompletedOnboarding: Bool
    public var recoveryErrorMessage: String?
    private let storageURL: URL?

    public var activeReport: InspectionReport? {
        if let id = selectedReportId, let found = reports.first(where: { $0.id == id }) {
            return found
        }
        return reports.first
    }

    public init(storageURL: URL? = nil, loadDemoIfEmpty: Bool = true) {
        self.storageURL = storageURL
        if let url = storageURL, FileManager.default.fileExists(atPath: url.path) {
            if let data = try? Data(contentsOf: url),
               let decoded = try? JSONDecoder().decode(PersistedState.self, from: data) {
                self.reports = decoded.reports
                let resolvedReportId = decoded.selectedReportId ?? decoded.reports.first?.id
                self.selectedReportId = resolvedReportId
                self.selectedRoomId = decoded.reports.first(where: { $0.id == resolvedReportId })?.rooms.first?.id
                    ?? decoded.reports.first?.rooms.first?.id
                self.hasCompletedOnboarding = decoded.hasCompletedOnboarding
                return
            } else {
                // Never silently overwrite corrupt user data: back up the file and surface an alert.
                let backupName = "kirakanit-store-corrupt-\(Int(Date().timeIntervalSince1970)).json"
                let backupURL = url.deletingLastPathComponent().appendingPathComponent(backupName)
                try? FileManager.default.copyItem(at: url, to: backupURL)
                self.reports = []
                self.selectedReportId = nil
                self.selectedRoomId = nil
                self.hasCompletedOnboarding = true
                self.recoveryErrorMessage = L.errorStoreRecovered(backupName)
                return
            }
        }
        if loadDemoIfEmpty {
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

    public func loadDemoReport() {
        let demo = KiraKanitStore.makeDemoReport()
        reports.removeAll { $0.id == demo.id }
        reports.insert(demo, at: 0)
        selectedReportId = demo.id
        selectedRoomId = demo.rooms.first(where: { $0.name == "Mutfak" })?.id ?? demo.rooms.first?.id
        hasCompletedOnboarding = true
        save()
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

    public func selectReport(id: String) {
        guard let target = reports.first(where: { $0.id == id }) else { return }
        selectedReportId = target.id
        selectedRoomId = target.rooms.first?.id
        save()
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

    public func markMediaNotUploaded(reportId: String, mediaIds: Set<String>) {
        guard let rIdx = reports.firstIndex(where: { $0.id == reportId }) else { return }
        for room in reports[rIdx].rooms.indices {
            for item in reports[rIdx].rooms[room].media.indices where mediaIds.contains(reports[rIdx].rooms[room].media[item].id) {
                reports[rIdx].rooms[room].media[item].uploaded = false
            }
        }
        save()
    }

    public func deleteAllLocalData() {
        reports = []
        selectedReportId = nil
        selectedRoomId = nil
        recoveryErrorMessage = nil
        MediaThumbnailCache.shared.removeAll()
        if let files = try? FileManager.default.contentsOfDirectory(at: mediaDirectoryURL, includingPropertiesForKeys: nil) {
            for f in files {
                try? FileManager.default.removeItem(at: f)
            }
        }
        // Persist an empty initialized state so relaunch does NOT resurrect the fake demo report.
        hasCompletedOnboarding = true
        save()
    }

    public func deleteReport(id: String) {
        guard let idx = reports.firstIndex(where: { $0.id == id }) else { return }
        let removed = reports.remove(at: idx)
        let remainingFilenames = Set(reports.flatMap { $0.rooms.flatMap { $0.media.map(\.localFilename) } })
        for room in removed.rooms {
            for media in room.media where !media.localFilename.isEmpty && !remainingFilenames.contains(media.localFilename) {
                try? FileManager.default.removeItem(at: mediaDirectoryURL.appendingPathComponent(media.localFilename))
            }
        }
        MediaThumbnailCache.shared.removeAll()
        if selectedReportId == id {
            selectedReportId = reports.first?.id
            selectedRoomId = reports.first?.rooms.first?.id
        }
        save()
    }

    public func markReportSent(reportId: String, manifestSha256: String, sentContent: String) {
        guard let rIdx = reports.firstIndex(where: { $0.id == reportId }),
              reports[rIdx].status != .locked
        else { return }
        reports[rIdx].status = .sent
        reports[rIdx].manifestSha256 = manifestSha256
        reports[rIdx].sentContent = sentContent
        save()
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
        fixtures: [String],
        turkeyDetails: TurkeyHandoverDetails = TurkeyHandoverDetails()
    ) -> InspectionReport {
        var resolvedDetails = turkeyDetails
        if resolvedDetails.keys.totalCount == 0 && keyCount > 0 {
            resolvedDetails.keys.doorKeys = keyCount
        }
        var report = InspectionReport(
            propertyLabel: label.trimmingCharacters(in: .whitespacesAndNewlines),
            addressText: addressText.trimmingCharacters(in: .whitespacesAndNewlines),
            city: city.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "İstanbul" : city,
            floorUnit: floorUnit.trimmingCharacters(in: .whitespacesAndNewlines),
            kind: .moveIn,
            version: 1,
            status: .draft,
            parties: parties,
            rooms: InspectionReport.defaultRooms(for: resolvedDetails.apartmentType),
            fixtures: fixtures,
            keyCount: max(0, max(keyCount, resolvedDetails.keys.totalCount)),
            turkeyDetails: resolvedDetails
        )
        report.manifestSha256 = report.computeCurrentManifest()
        reports.insert(report, at: 0)
        selectedReportId = report.id
        selectedRoomId = report.rooms.first?.id
        hasCompletedOnboarding = true
        save()
        return report
    }

    public func updateTurkeyDetails(reportId: String, details: TurkeyHandoverDetails) {
        guard let rIdx = reports.firstIndex(where: { $0.id == reportId }),
              reports[rIdx].status != .locked
        else { return }
        reports[rIdx].turkeyDetails = details
        reports[rIdx].keyCount = max(0, details.keys.totalCount)
        save()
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
        do {
            try rawBytes.write(to: fileURL, options: [.atomic, .completeFileProtectionUnlessOpen])
        } catch {
            // Without the file there is no evidence, so no record is created either.
            return nil
        }

        let dims: (width: Int, height: Int)
        if kind == "photo" && width == 1200 && height == 900 {
            dims = MediaThumbnailCache.extractImageDimensions(from: rawBytes)
        } else {
            dims = (width, height)
        }

        let record = MediaRecord(
            id: mediaId,
            roomId: roomId,
            stepKey: stepKey,
            kind: kind,
            localFilename: filename,
            sha256: sha256,
            capturedAtDevice: capturedAt,
            receivedAtServer: nil,
            width: dims.width,
            height: dims.height,
            uploaded: false
        )
        reports[rIdx].rooms[rmIdx].media.append(record)
        reports[rIdx].manifestSha256 = reports[rIdx].computeCurrentManifest()
        save()
        return record
    }

    /// Streams video directly from disk and hashes in 256 KB chunks so 60s videos never buffer 50 MB in RAM.
    @discardableResult
    public func addCapturedVideoFile(
        reportId: String,
        roomId: String,
        stepKey: String,
        sourceURL: URL,
        capturedAt: Date = Date()
    ) -> MediaRecord? {
        guard let rIdx = reports.firstIndex(where: { $0.id == reportId }),
              reports[rIdx].status != .locked,
              let rmIdx = reports[rIdx].rooms.firstIndex(where: { $0.id == roomId }),
              FileManager.default.fileExists(atPath: sourceURL.path)
        else { return nil }

        let mediaId = UUID().uuidString
        let filename = "\(mediaId).mp4"
        let dstURL = mediaDirectoryURL.appendingPathComponent(filename)
        do {
            try FileManager.default.copyItem(at: sourceURL, to: dstURL)
            try? FileManager.default.setAttributes(
                [.protectionKey: FileProtectionType.completeUnlessOpen],
                ofItemAtPath: dstURL.path
            )
            let handle = try FileHandle(forReadingFrom: dstURL)
            defer { try? handle.close() }
            var hasher = SHA256()
            while true {
                let chunk = try handle.read(upToCount: 256 * 1024) ?? Data()
                if chunk.isEmpty { break }
                hasher.update(data: chunk)
            }
            let sha256 = hasher.finalize().map { String(format: "%02x", $0) }.joined()
            let record = MediaRecord(
                id: mediaId,
                roomId: roomId,
                stepKey: stepKey,
                kind: "video",
                localFilename: filename,
                sha256: sha256,
                capturedAtDevice: capturedAt,
                receivedAtServer: nil,
                width: 1280,
                height: 720,
                uploaded: false
            )
            reports[rIdx].rooms[rmIdx].media.append(record)
            reports[rIdx].manifestSha256 = reports[rIdx].computeCurrentManifest()
            save()
            return record
        } catch {
            try? FileManager.default.removeItem(at: dstURL)
            return nil
        }
    }

    public func deleteMedia(reportId: String, roomId: String, mediaId: String) {
        guard let rIdx = reports.firstIndex(where: { $0.id == reportId }),
              reports[rIdx].status != .locked,
              let rmIdx = reports[rIdx].rooms.firstIndex(where: { $0.id == roomId })
        else { return }
        let removedFilename = reports[rIdx].rooms[rmIdx].media.first(where: { $0.id == mediaId })?.localFilename ?? ""
        reports[rIdx].rooms[rmIdx].media.removeAll { $0.id == mediaId }
        reports[rIdx].rooms[rmIdx].damages.removeAll { $0.mediaId == mediaId }
        for mIdx in reports[rIdx].meters.indices where reports[rIdx].meters[mIdx].mediaId == mediaId {
            reports[rIdx].meters[mIdx].mediaId = nil
        }
        if !removedFilename.isEmpty {
            let stillReferenced = reports.contains { rep in
                rep.rooms.contains { rm in
                    rm.media.contains { $0.localFilename == removedFilename }
                }
            }
            if !stillReferenced {
                try? FileManager.default.removeItem(at: mediaDirectoryURL.appendingPathComponent(removedFilename))
            }
        }
        reports[rIdx].manifestSha256 = reports[rIdx].computeCurrentManifest()
        save()
    }

    public func mediaFileURL(filename: String) -> URL? {
        guard !filename.isEmpty else { return nil }
        let url = mediaDirectoryURL.appendingPathComponent(filename)
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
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

    public func updateDamage(
        reportId: String,
        roomId: String,
        damageId: String,
        note: String,
        severity: DamageSeverity,
        existedAtMoveIn: Bool
    ) {
        guard let rIdx = reports.firstIndex(where: { $0.id == reportId }),
              reports[rIdx].status != .locked,
              let rmIdx = reports[rIdx].rooms.firstIndex(where: { $0.id == roomId }),
              let dIdx = reports[rIdx].rooms[rmIdx].damages.firstIndex(where: { $0.id == damageId })
        else { return }
        reports[rIdx].rooms[rmIdx].damages[dIdx].note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        reports[rIdx].rooms[rmIdx].damages[dIdx].severity = severity
        reports[rIdx].rooms[rmIdx].damages[dIdx].existedAtMoveIn = existedAtMoveIn
        save()
    }

    public func deleteDamage(reportId: String, roomId: String, damageId: String) {
        guard let rIdx = reports.firstIndex(where: { $0.id == reportId }),
              reports[rIdx].status != .locked,
              let rmIdx = reports[rIdx].rooms.firstIndex(where: { $0.id == roomId })
        else { return }
        reports[rIdx].rooms[rmIdx].damages.removeAll { $0.id == damageId }
        save()
    }

    public func updateMeter(
        reportId: String,
        kind: MeterKind,
        value: String,
        subscriberNo: String? = nil,
        mediaId: String? = nil,
        ocrConfirmed: Bool = true
    ) {
        guard let rIdx = reports.firstIndex(where: { $0.id == reportId }),
              reports[rIdx].status != .locked
        else { return }
        if let mIdx = reports[rIdx].meters.firstIndex(where: { $0.kind == kind }) {
            reports[rIdx].meters[mIdx].value = value.trimmingCharacters(in: .whitespacesAndNewlines)
            if let subscriberNo {
                reports[rIdx].meters[mIdx].subscriberNo = subscriberNo.trimmingCharacters(in: .whitespacesAndNewlines)
            }
            if let mediaId { reports[rIdx].meters[mIdx].mediaId = mediaId }
            reports[rIdx].meters[mIdx].ocrConfirmed = ocrConfirmed
        } else {
            reports[rIdx].meters.append(
                MeterReading(
                    kind: kind,
                    value: value,
                    subscriberNo: subscriberNo ?? "",
                    mediaId: mediaId,
                    ocrConfirmed: ocrConfirmed
                )
            )
        }
        save()
    }

    /// Returns false when the approval belongs to content that has changed on this device since it was sent.
    @discardableResult
    public func applyRemoteStatus(
        reportId: String,
        status: ReportStatus,
        lockedAt: Date?,
        approvals: [ApprovalRecord]
    ) -> Bool {
        guard let rIdx = reports.firstIndex(where: { $0.id == reportId }) else { return true }
        // A report locked here, face to face, never opens again.
        if reports[rIdx].status == .locked { return true }
        if status == .locked, let sent = reports[rIdx].sentContent, sent != reports[rIdx].contentFingerprint() { return false }
        reports[rIdx].status = status
        if let lockedAt { reports[rIdx].lockedAt = lockedAt }
        if !approvals.isEmpty {
            reports[rIdx].approvals = approvals
        }
        save()
        return true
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

    /// Both sides approve the same content in one sitting, so nothing can change between the two decisions.
    @discardableResult
    public func recordJointApproval(reportId: String, partyNames: [String]) -> Bool {
        let names = partyNames.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        guard names.count >= 2,
              let index = reports.firstIndex(where: { $0.id == reportId }),
              reports[index].status != .locked
        else { return false }
        let manifest = reports[index].computeCurrentManifest()
        reports[index].manifestSha256 = manifest
        for name in names {
            reports[index].approvals.append(
                ApprovalRecord(
                    partyName: name,
                    decision: "approved",
                    note: nil,
                    verifiedEmail: "yüz yüze, e-posta doğrulanmadı",
                    ipPrefix: IntegrityEngine.extractIpPrefix("local-device"),
                    manifestSha256: manifest
                )
            )
        }
        reports[index].status = .locked
        reports[index].lockedAt = Date()
        save()
        return true
    }

    @discardableResult
    public func createNewVersion(fromReportId: String) -> InspectionReport? {
        guard let source = reports.first(where: { $0.id == fromReportId }) else { return nil }
        var mediaIdMap: [String: String] = [:]

        let clonedParties = source.parties.map {
            PartyMember(id: UUID().uuidString, name: $0.name, role: $0.role, contactHint: $0.contactHint)
        }
        let clonedRooms: [RoomRecord] = source.rooms.map { srcRoom in
            let newRoomId = UUID().uuidString
            let clonedMedia: [MediaRecord] = srcRoom.media.map { srcMedia in
                let newMediaId = UUID().uuidString
                mediaIdMap[srcMedia.id] = newMediaId
                var newFilename = ""
                if !srcMedia.localFilename.isEmpty {
                    let ext = (srcMedia.localFilename as NSString).pathExtension
                    let candidate = "\(newMediaId).\(ext.isEmpty ? "jpg" : ext)"
                    let srcURL = mediaDirectoryURL.appendingPathComponent(srcMedia.localFilename)
                    let dstURL = mediaDirectoryURL.appendingPathComponent(candidate)
                    if FileManager.default.fileExists(atPath: srcURL.path),
                       (try? FileManager.default.copyItem(at: srcURL, to: dstURL)) != nil {
                        newFilename = candidate
                    }
                }
                return MediaRecord(
                    id: newMediaId,
                    roomId: newRoomId,
                    stepKey: srcMedia.stepKey,
                    kind: srcMedia.kind,
                    localFilename: newFilename,
                    sha256: srcMedia.sha256,
                    capturedAtDevice: srcMedia.capturedAtDevice,
                    receivedAtServer: nil,
                    width: srcMedia.width,
                    height: srcMedia.height,
                    uploaded: false
                )
            }
            let clonedDamages: [DamageRecord] = srcRoom.damages.map { srcDmg in
                DamageRecord(
                    id: UUID().uuidString,
                    mediaId: mediaIdMap[srcDmg.mediaId] ?? srcDmg.mediaId,
                    circle: srcDmg.circle,
                    note: srcDmg.note,
                    severity: srcDmg.severity,
                    existedAtMoveIn: srcDmg.existedAtMoveIn
                )
            }
            return RoomRecord(
                id: newRoomId,
                name: srcRoom.name,
                sort: srcRoom.sort,
                isMetersArea: srcRoom.isMetersArea,
                media: clonedMedia,
                damages: clonedDamages
            )
        }
        let clonedMeters = source.meters.map {
            MeterReading(
                id: UUID().uuidString,
                kind: $0.kind,
                value: $0.value,
                subscriberNo: $0.subscriberNo,
                mediaId: $0.mediaId.flatMap { mediaIdMap[$0] },
                ocrConfirmed: $0.ocrConfirmed
            )
        }

        var next = InspectionReport(
            id: source.isDemo ? "\(source.id)-\(UUID().uuidString)" : UUID().uuidString,
            propertyId: source.propertyId,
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
            parties: clonedParties,
            rooms: clonedRooms,
            meters: clonedMeters,
            fixtures: source.fixtures,
            keyCount: source.keyCount,
            approvals: [],
            turkeyDetails: source.turkeyDetails
        )
        next.manifestSha256 = next.computeCurrentManifest()
        reports.insert(next, at: 0)
        selectedReportId = next.id
        selectedRoomId = next.rooms.first?.id
        save()
        return next
    }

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
        let carriedMeters = moveIn.meters.map {
            MeterReading(kind: $0.kind, value: "", subscriberNo: $0.subscriberNo, ocrConfirmed: false)
        }
        var moveOut = InspectionReport(
            id: moveIn.isDemo ? InspectionReport.demoMoveOutId : UUID().uuidString,
            propertyId: moveIn.propertyId,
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
            meters: carriedMeters,
            fixtures: moveIn.fixtures,
            keyCount: moveIn.keyCount,
            turkeyDetails: moveIn.turkeyDetails
        )
        if moveOut.isDemo {
            reports.removeAll { $0.id == InspectionReport.demoMoveOutId }
            Self.fillDemoMoveOut(&moveOut)
        }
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

    /// Returns move-in photo bytes for the same room & stepKey so move-out capture can render a 30% ghost overlay.
    public func ghostOverlayData(forMoveOutReportId reportId: String, roomName: String, stepKey: String) -> Data? {
        guard let report = reports.first(where: { $0.id == reportId }),
              report.kind == .moveOut,
              let moveIn = pairedMoveInReport(for: report),
              let srcRoom = moveIn.rooms.first(where: { $0.name == roomName }),
              let srcMedia = srcRoom.media.first(where: { $0.stepKey == stepKey })
        else { return nil }
        return loadMediaData(filename: srcMedia.localFilename)
    }

    public func save() {
        guard let url = storageURL else { return }
        let payload = PersistedState(
            reports: reports,
            selectedReportId: selectedReportId,
            hasCompletedOnboarding: hasCompletedOnboarding
        )
        do {
            let encoded = try JSONEncoder().encode(payload)
            try encoded.write(to: url, options: [.atomic, .completeFileProtectionUnlessOpen])
        } catch {
            recoveryErrorMessage = L.errorStoreNotSaved
        }
    }

    private struct PersistedState: Codable {
        let reports: [InspectionReport]
        let selectedReportId: String?
        let hasCompletedOnboarding: Bool
    }

    /// Gives the sample move-out one photographed room with a new crack, so the comparison has something to show.
    private static func fillDemoMoveOut(_ report: inout InspectionReport) {
        guard let index = report.rooms.firstIndex(where: { $0.name == "Salon" }) else { return }
        let roomId = report.rooms[index].id
        report.rooms[index].media = CaptureStep.standardSteps.map { step in
            MediaRecord(
                id: "demo-cikis-\(step.key)",
                roomId: roomId,
                stepKey: step.key,
                sha256: IntegrityEngine.sha256Hex(data: Data("cikis-\(step.key)".utf8)),
                capturedAtDevice: report.createdAt
            )
        }
        report.rooms[index].damages.append(
            DamageRecord(
                mediaId: "demo-cikis-walls",
                circle: NormalizedCircle(centerX: 0.62, centerY: 0.38, radius: 0.13),
                note: "Duvarda çatlak",
                severity: .broken
            )
        )
    }

    /// Move-out reports old enough for the retention question (move-out date + chosen years).
    public func reportsPastRetention(years: Int, now: Date = Date()) -> [InspectionReport] {
        guard years > 0 else { return [] }
        return reports.filter { report in
            guard report.kind == .moveOut, !report.isDemo else { return false }
            let start = report.lockedAt ?? report.createdAt
            guard let due = Calendar.current.date(byAdding: .year, value: years, to: start) else { return false }
            return due <= now
        }
    }

    /// Deletes a move-out report together with the move-in report it was based on.
    public func deleteReportPair(moveOutId: String) {
        let baseId = reports.first { $0.id == moveOutId }?.basedOnReportId
        deleteReport(id: moveOutId)
        if let baseId { deleteReport(id: baseId) }
    }

    /// Copies every report and media file into one zip the person can keep.
    public func exportArchive() throws -> URL {
        let files = FileManager.default
        let root = files.temporaryDirectory.appendingPathComponent("KiraKanit-\(UUID().uuidString)", isDirectory: true)
        let folder = root.appendingPathComponent("KiraKanit", isDirectory: true)
        try files.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? files.removeItem(at: folder) }

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        try encoder.encode(reports).write(to: folder.appendingPathComponent("tutanaklar.json"))
        try files.copyItem(at: mediaDirectoryURL, to: folder.appendingPathComponent("media", isDirectory: true))

        let archive = root.appendingPathComponent("KiraKanit.zip")
        var coordinatorError: NSError?
        var copyError: Error?
        NSFileCoordinator().coordinate(readingItemAt: folder, options: .forUploading, error: &coordinatorError) { zipped in
            do { try files.copyItem(at: zipped, to: archive) } catch { copyError = error }
        }
        if let error = coordinatorError ?? copyError { throw error }
        return archive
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
            id: InspectionReport.demoId,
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
                MeterReading(kind: .electric, value: "14820", subscriberNo: "CK-4019283", ocrConfirmed: true),
                MeterReading(kind: .water, value: "", subscriberNo: "ISKI-881204", ocrConfirmed: false),
                MeterReading(kind: .gas, value: "", subscriberNo: "IGDAS-552019", ocrConfirmed: false)
            ],
            fixtures: ["Kombi (çalışıyor)", "Ankastre ocak ve davlumbaz", "Salon perdeleri"],
            keyCount: 7,
            turkeyDetails: TurkeyHandoverDetails(
                apartmentType: .twoPlusOne,
                furnished: false,
                paintCondition: .freshlyPainted,
                paintNote: "İç cephe silinebilir beyaz",
                keys: KeyInventory(doorKeys: 3, lockChanged: false, buildingTags: 2, garageRemotes: 1, mailboxKeys: 1, siteCards: 0),
                deposit: DepositInfo(amount: "40.000", currency: "TL", paymentMethod: "IBAN / Havale", refundNote: ""),
                duesCleared: true,
                duesNote: "",
                systems: SystemChecklist()
            )
        )
        report.manifestSha256 = report.computeCurrentManifest()
        return report
    }
}
