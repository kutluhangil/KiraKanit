import Foundation
import KiraKanitCore

/// What the person reads for values that are stored in Turkish inside the report.
/// The PDF keeps the Turkish originals (`labelTR`), because the document is used in Türkiye.
extension ReportKind {
    var label: String { self == .moveIn ? L.reportKindMoveIn : L.reportKindMoveOut }
    var shortLabel: String { self == .moveIn ? L.chipMoveIn : L.chipMoveOut }
}

extension ReportStatus {
    var label: String {
        switch self {
        case .draft: L.statusDraft
        case .sent: L.statusSent
        case .approved: L.statusApproved
        case .disputed: L.statusDisputed
        case .locked: L.statusLocked
        }
    }
}

extension PartyRole {
    var label: String {
        switch self {
        case .tenant: L.roleTenant
        case .landlord: L.roleLandlord
        case .agent: L.roleAgent
        }
    }
}

extension DamageSeverity {
    var label: String {
        switch self {
        case .scratch: L.severityScratch
        case .broken: L.severityBroken
        case .stain: L.severityStain
        case .missing: L.severityMissing
        case .notWorking: L.severityNotWorking
        }
    }
}

extension MeterKind {
    var label: String {
        switch self {
        case .electric: L.meterElectric
        case .water: L.meterWater
        case .gas: L.meterGas
        }
    }

    var systemImage: String {
        switch self {
        case .electric: "bolt.fill"
        case .water: "drop.fill"
        case .gas: "flame.fill"
        }
    }
}

extension CaptureStep {
    var title: String { Self.title(for: key) }

    var guidance: String {
        switch key {
        case "wide": L.stepWideHint
        case "walls": L.stepWallsHint
        case "floor": L.stepFloorHint
        case "ceiling": L.stepCeilingHint
        case "doors_windows": L.stepDoorsHint
        default: L.stepAppliancesHint
        }
    }

    static func title(for key: String) -> String {
        switch key {
        case "wide": L.stepWide
        case "walls": L.stepWalls
        case "floor": L.stepFloor
        case "ceiling": L.stepCeiling
        case "doors_windows": L.stepDoors
        case "appliances": L.stepAppliances
        default: key
        }
    }
}

enum RoomLabel {
    static func text(_ stored: String) -> String {
        switch stored {
        case "Salon": L.roomLiving
        case "Salon / Yaşam": L.roomLivingStudio
        case "Mutfak": L.roomKitchen
        case "Banyo": L.roomBath
        case "Üst Banyo": L.roomBathUpper
        case "Balkon": L.roomBalcony
        case "Teras / Balkon": L.roomTerrace
        case "Antre": L.roomHall
        case "WC": L.roomWc
        case "Sayaçlar": L.roomMeters
        case "Yatak 1": L.roomBed(1)
        case "Yatak 2": L.roomBed(2)
        case "Yatak 3": L.roomBed(3)
        default: stored
        }
    }
}

/// Fixed choices that are saved as Turkish text in the report.
enum ChoiceLabel {
    static let currencies = ["TL", "USD", "EUR", "Gram Altın"]
    static let paymentMethods = ["IBAN / Havale", "Vadeli Hesap (TBK 342)", "Elden"]
    static let systemStatuses = ["Çalışıyor", "Sorunlu / Bakım Gerekli", "Yok"]

    static func text(_ stored: String) -> String {
        switch stored {
        case "Yeni boyalı": L.paintFresh
        case "Temiz (hafif izli)": L.paintClean
        case "Boyasız teslim": L.paintNone
        case "Kiracı boyayacak": L.paintTenant
        case "Dubleks": L.homeDuplex
        case "Gram Altın": L.currencyGold
        case "IBAN / Havale": L.payTransfer
        case "Vadeli Hesap (TBK 342)": L.payDeposit
        case "Elden": L.payCash
        case "Çalışıyor": L.systemWorks
        case "Sorunlu / Bakım Gerekli": L.systemFaulty
        case "Yok": L.systemAbsent
        default: stored
        }
    }
}
