import CryptoKit
import Foundation

public enum ReportKind: String, Codable, Sendable, CaseIterable {
    case moveIn = "move_in"
    case moveOut = "move_out"

    public var labelTR: String {
        switch self {
        case .moveIn: return "Giriş Tutanağı"
        case .moveOut: return "Çıkış Tutanağı"
        }
    }
}

public enum ReportStatus: String, Codable, Sendable, CaseIterable {
    case draft
    case sent
    case approved
    case disputed
    case locked

    public var labelTR: String {
        switch self {
        case .draft: return "Taslak"
        case .sent: return "Onay bekleniyor"
        case .approved: return "Onaylandı"
        case .disputed: return "İtiraz var"
        case .locked: return "Kilitli"
        }
    }
}

public enum PartyRole: String, Codable, Sendable, CaseIterable {
    case tenant
    case landlord
    case agent

    public var labelTR: String {
        switch self {
        case .tenant: return "Kiracı"
        case .landlord: return "Ev sahibi"
        case .agent: return "Emlakçı"
        }
    }
}

public enum DamageSeverity: String, Codable, Sendable, CaseIterable {
    case scratch
    case broken
    case stain
    case missing
    case notWorking = "not_working"

    public var labelTR: String {
        switch self {
        case .scratch: return "Çizik"
        case .broken: return "Kırık"
        case .stain: return "Leke"
        case .missing: return "Eksik"
        case .notWorking: return "Çalışmıyor"
        }
    }
}

public enum MeterKind: String, Codable, Sendable, CaseIterable {
    case electric
    case water
    case gas

    public var labelTR: String {
        switch self {
        case .electric: return "Elektrik"
        case .water: return "Su"
        case .gas: return "Doğalgaz"
        }
    }

    public var unit: String {
        switch self {
        case .electric: return "kWh"
        case .water: return "m³"
        case .gas: return "m³"
        }
    }
}

public struct CaptureStep: Identifiable, Hashable, Codable, Sendable {
    public let key: String
    public let titleTR: String
    public let guidanceTR: String

    public var id: String { key }

    public init(key: String, titleTR: String, guidanceTR: String) {
        self.key = key
        self.titleTR = titleTR
        self.guidanceTR = guidanceTR
    }

    public static let standardSteps: [CaptureStep] = [
        CaptureStep(key: "wide", titleTR: "Geniş açı", guidanceTR: "Kapı eşiğinden tüm odayı tek kareye alın."),
        CaptureStep(key: "walls", titleTR: "Duvarlar", guidanceTR: "Boya, sıva ve priz çevresini net çekin."),
        CaptureStep(key: "floor", titleTR: "Zemin", guidanceTR: "Parke, fayans ve süpürgelikleri gösterin."),
        CaptureStep(key: "ceiling", titleTR: "Tavan", guidanceTR: "Nem, boya kabarması ve aydınlatma noktaları."),
        CaptureStep(key: "doors_windows", titleTR: "Kapı / Pencere", guidanceTR: "Kilit, kol, cam ve fitil durumunu çekin."),
        CaptureStep(key: "appliances", titleTR: "Beyaz eşya / Demirbaş", guidanceTR: "Varsa kombi, klima, ankastre ve dolap içleri.")
    ]
}

public struct NormalizedCircle: Codable, Equatable, Sendable {
    public let centerX: Double
    public let centerY: Double
    public let radius: Double

    public init(centerX: Double, centerY: Double, radius: Double) {
        self.centerX = min(max(centerX, 0.0), 1.0)
        self.centerY = min(max(centerY, 0.0), 1.0)
        self.radius = min(max(radius, 0.02), 0.5)
    }

    public func project(width: Double, height: Double) -> (x: Double, y: Double, r: Double) {
        let minDim = min(width, height)
        return (centerX * width, centerY * height, radius * minDim)
    }
}

public struct ManifestEntry: Codable, Equatable, Sendable {
    public let mediaId: String
    public let roomId: String
    public let roomSort: Int
    public let stepKey: String
    public let sha256: String
    public let capturedAtIsoUtc: String

    public init(
        mediaId: String,
        roomId: String,
        roomSort: Int,
        stepKey: String,
        sha256: String,
        capturedAtIsoUtc: String
    ) {
        self.mediaId = mediaId
        self.roomId = roomId
        self.roomSort = roomSort
        self.stepKey = stepKey
        self.sha256 = sha256
        self.capturedAtIsoUtc = capturedAtIsoUtc
    }
}

public struct ClockDriftResult: Equatable, Sendable {
    public let absDriftSeconds: Int
    public let warning: Bool

    public init(absDriftSeconds: Int, warning: Bool) {
        self.absDriftSeconds = absDriftSeconds
        self.warning = warning
    }
}

public enum IntegrityEngine {
    public static let turkishLocale = Locale(identifier: "tr_TR")

    public static func sha256Hex(data: Data) -> String {
        let digest = SHA256.hash(data: data)
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    public static func buildCanonicalManifest(reportId: String, entries: [ManifestEntry]) -> String {
        let sorted = entries.sorted { a, b in
            if a.roomSort != b.roomSort { return a.roomSort < b.roomSort }
            if a.roomId != b.roomId { return a.roomId < b.roomId }
            if a.stepKey != b.stepKey { return a.stepKey < b.stepKey }
            return a.mediaId < b.mediaId
        }
        var lines = ["v1", reportId]
        lines.reserveCapacity(sorted.count + 2)
        for e in sorted {
            lines.append("\(e.roomSort)|\(e.roomId)|\(e.stepKey)|\(e.mediaId)|\(e.sha256.lowercased())|\(e.capturedAtIsoUtc)")
        }
        return lines.joined(separator: "\n")
    }

    public static func computeManifestSha256(reportId: String, entries: [ManifestEntry]) -> String {
        let canonical = buildCanonicalManifest(reportId: reportId, entries: entries)
        return sha256Hex(data: Data(canonical.utf8))
    }

    public static func evaluateClockDrift(
        deviceEpochSeconds: Int,
        serverEpochSeconds: Int,
        toleranceSeconds: Int = 300
    ) -> ClockDriftResult {
        let drift = abs(serverEpochSeconds - deviceEpochSeconds)
        return ClockDriftResult(absDriftSeconds: drift, warning: drift > toleranceSeconds)
    }

    public static func extractIpPrefix(_ ip: String) -> String {
        let trimmed = ip.trimmingCharacters(in: .whitespacesAndNewlines)
        let ipv4Parts = trimmed.split(separator: ".", omittingEmptySubsequences: false)
        if ipv4Parts.count == 4,
           ipv4Parts.allSatisfy({ part in
               guard let val = Int(part), val >= 0, val <= 255, String(val) == String(part) else { return false }
               return true
           }) {
            return "\(ipv4Parts[0]).\(ipv4Parts[1])"
        }
        if trimmed.contains(":") {
            let parts = trimmed.split(separator: ":", omittingEmptySubsequences: true)
            let hexSet = CharacterSet(charactersIn: "0123456789abcdefABCDEF")
            if parts.count >= 2,
               parts.allSatisfy({ $0.count <= 4 && $0.unicodeScalars.allSatisfy { hexSet.contains($0) } }) {
                return "\(parts[0].lowercased()):\(parts[1].lowercased())"
            }
        }
        return "unknown"
    }

    public static func turkishUppercased(_ text: String) -> String {
        text.uppercased(with: turkishLocale)
    }

    public static func turkishLowercased(_ text: String) -> String {
        text.lowercased(with: turkishLocale)
    }

    public static func buildPdfFilename(city: String, dateIso: String, kind: ReportKind, version: Int) -> String {
        let map: [Character: Character] = [
            "ç": "c", "Ç": "C", "ğ": "g", "Ğ": "G", "ı": "i", "İ": "I",
            "ö": "o", "Ö": "O", "ş": "s", "Ş": "S", "ü": "u", "Ü": "U",
            "â": "a", "Â": "A", "î": "i", "Î": "I", "û": "u", "Û": "U"
        ]
        let mapped = String(city.map { map[$0] ?? $0 })
        var slug = ""
        var prevDash = false
        for scalar in mapped.unicodeScalars {
            let isAlnum = (scalar.value >= 48 && scalar.value <= 57)
                || (scalar.value >= 65 && scalar.value <= 90)
                || (scalar.value >= 97 && scalar.value <= 122)
            if isAlnum {
                slug.unicodeScalars.append(scalar)
                prevDash = false
            } else if !prevDash && !slug.isEmpty {
                slug.append("-")
                prevDash = true
            }
        }
        while slug.last == "-" { slug.removeLast() }
        let safeCity = slug.isEmpty ? "Mulk" : slug
        let kindLabel = kind == .moveOut ? "cikis" : "giris"
        return "KiraKanit_\(safeCity)_\(dateIso)_\(kindLabel)_v\(version).pdf"
    }
}
