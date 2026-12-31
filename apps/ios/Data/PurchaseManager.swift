import Foundation
import Observation
import StoreKit

public enum KiraKanitProductId {
    public static let reportPack = "dev.kutluhangil.kirakanit.report_pack"
    /// Reserved for v1.1; not sold in v1.0 paywall.
    public static let agentMonthly = "dev.kutluhangil.kirakanit.agent_monthly"
    public static let v1Active: [String] = [reportPack]
}

@MainActor
@Observable
public final class PurchaseManager {
    public var unlockedReportPack: Bool = false
    public var activeAgentSubscription: Bool = false
    public var products: [Product] = []
    public var isLoadingProducts: Bool = false
    public var isPurchasing: Bool = false
    public var lastStatusMessage: String?

    @ObservationIgnored private var updatesTask: Task<Void, Never>?

    public init(startListening: Bool = true) {
        if startListening {
            updatesTask = Task { [weak self] in
                await self?.refreshEntitlements()
                for await update in Transaction.updates {
                    guard let self else { break }
                    await self.handleTransactionUpdate(update)
                }
            }
        }
    }

    deinit {
        updatesTask?.cancel()
    }

    /// Free trial allows drafting a report and capturing up to 2 rooms (A10).
    /// PDF export, counterparty approval, and move-out comparison require a report pack.
    public func canExportOrShare(isDemoReport: Bool) -> Bool {
        isDemoReport || unlockedReportPack || activeAgentSubscription
    }

    public func isFreeRoomCaptureAllowed(currentCompletedRooms: Int) -> Bool {
        unlockedReportPack || activeAgentSubscription || currentCompletedRooms < 2
    }

    public func loadProducts() async {
        guard !isLoadingProducts else { return }
        isLoadingProducts = true
        defer { isLoadingProducts = false }
        do {
            let loaded = try await Product.products(for: KiraKanitProductId.v1Active)
            products = loaded.sorted(by: { $0.price < $1.price })
            if products.isEmpty {
                lastStatusMessage = "Ürün bilgisi şu an App Store'dan alınamadı. İnternet bağlantınızı kontrol edip tekrar deneyin."
            } else {
                lastStatusMessage = nil
            }
        } catch {
            lastStatusMessage = "Ürün bilgileri yüklenemedi. Lütfen tekrar deneyin."
        }
    }

    public func purchase(_ product: Product) async {
        guard !isPurchasing else { return }
        isPurchasing = true
        defer { isPurchasing = false }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                switch verification {
                case .verified(let transaction):
                    await transaction.finish()
                    await refreshEntitlements()
                    lastStatusMessage = "Satın alma tamamlandı; tüm özellikler açıldı."
                case .unverified:
                    lastStatusMessage = "Satın alma doğrulaması başarısız oldu. Lütfen tekrar deneyin."
                }
            case .userCancelled:
                lastStatusMessage = "Satın alma işlemi iptal edildi."
            case .pending:
                lastStatusMessage = "Satın alma onay bekliyor (Aile Onayı / ödeme işlemi)."
            @unknown default:
                lastStatusMessage = "Satın alma durumu belirlenemedi."
            }
        } catch {
            lastStatusMessage = "Satın alma tamamlanamadı. Lütfen tekrar deneyin."
        }
    }

    public func refreshEntitlements() async {
        var hasReportPack = false
        var hasAgentSub = false
        let now = Date()

        for await result in Transaction.currentEntitlements {
            guard case .verified(let tx) = result else { continue }
            if tx.revocationDate != nil { continue }
            if let exp = tx.expirationDate, exp < now { continue }
            if tx.productID == KiraKanitProductId.reportPack {
                hasReportPack = true
            } else if tx.productID == KiraKanitProductId.agentMonthly {
                hasAgentSub = true
            }
        }

        unlockedReportPack = hasReportPack
        activeAgentSubscription = hasAgentSub
    }

    public func restorePurchases() async {
        isPurchasing = true
        defer { isPurchasing = false }
        do {
            try await AppStore.sync()
            await refreshEntitlements()
            if unlockedReportPack || activeAgentSubscription {
                lastStatusMessage = "Satın alımlarınız geri yüklendi."
            } else {
                lastStatusMessage = "Bu Apple Kimliği ile aktif satın alım bulunamadı."
            }
        } catch {
            lastStatusMessage = "Satın alımlar geri yüklenemedi. İnternet bağlantınızı kontrol edin."
        }
    }

    public func applyEntitlement(productId: String) {
        if productId == KiraKanitProductId.reportPack {
            unlockedReportPack = true
        } else if productId == KiraKanitProductId.agentMonthly {
            activeAgentSubscription = true
        }
    }

    private func handleTransactionUpdate(_ result: VerificationResult<Transaction>) async {
        guard case .verified(let tx) = result else { return }
        await tx.finish()
        await refreshEntitlements()
    }
}
