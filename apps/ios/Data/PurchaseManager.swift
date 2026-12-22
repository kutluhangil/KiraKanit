import Foundation
import Observation
import StoreKit

public enum KiraKanitProductId {
    public static let reportPack = "dev.kutluhangil.kirakanit.report_pack"
    public static let agentMonthly = "dev.kutluhangil.kirakanit.agent_monthly"
    public static let all: [String] = [reportPack, agentMonthly]
}

@MainActor
@Observable
public final class PurchaseManager {
    public var unlockedReportPack: Bool = false
    public var activeAgentSubscription: Bool = false
    public var products: [Product] = []
    public var lastStatusMessage: String?

    public init() {}

    /// Free trial allows drafting a report and capturing up to 2 rooms (A10).
    /// PDF export and counterparty approval require a report pack or agent subscription.
    public func canExportOrShare(isDemoReport: Bool) -> Bool {
        isDemoReport || unlockedReportPack || activeAgentSubscription
    }

    public func isFreeRoomCaptureAllowed(currentCompletedRooms: Int) -> Bool {
        unlockedReportPack || activeAgentSubscription || currentCompletedRooms < 2
    }

    public func loadProducts() async {
        do {
            products = try await Product.products(for: KiraKanitProductId.all)
        } catch {
            lastStatusMessage = "Ürün bilgileri şu an yüklenemedi."
        }
    }

    public func purchase(_ product: Product) async {
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                if case .verified(let transaction) = verification {
                    applyEntitlement(productId: transaction.productID)
                    await transaction.finish()
                    lastStatusMessage = "Satın alma tamamlandı."
                }
            case .userCancelled:
                lastStatusMessage = "İşlem iptal edildi."
            case .pending:
                lastStatusMessage = "Onay bekleniyor."
            @unknown default:
                break
            }
        } catch {
            lastStatusMessage = "Satın alma tamamlanamadı."
        }
    }

    public func restorePurchases() async {
        do {
            try await AppStore.sync()
            for await result in Transaction.currentEntitlements {
                if case .verified(let tx) = result {
                    applyEntitlement(productId: tx.productID)
                }
            }
            lastStatusMessage = "Satın alımlar kontrol edildi."
        } catch {
            lastStatusMessage = "Geri yükleme başarısız oldu."
        }
    }

    public func applyEntitlement(productId: String) {
        if productId == KiraKanitProductId.reportPack {
            unlockedReportPack = true
        } else if productId == KiraKanitProductId.agentMonthly {
            activeAgentSubscription = true
        }
    }
}
