import Foundation
import Observation
import StoreKit

public enum KiraKanitProductId {
    public static let reportPack = "dev.kutluhangil.kirakanit.report_pack"
    public static let v1Active: [String] = [reportPack]
}

@MainActor
@Observable
public final class PurchaseManager {
    public var unlockedReportPack: Bool = false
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
        isDemoReport || unlockedReportPack
    }

    public func isFreeRoomCaptureAllowed(currentCompletedRooms: Int) -> Bool {
        unlockedReportPack || currentCompletedRooms < 2
    }

    public func loadProducts() async {
        guard !isLoadingProducts else { return }
        isLoadingProducts = true
        defer { isLoadingProducts = false }
        do {
            let loaded = try await Product.products(for: KiraKanitProductId.v1Active)
            products = loaded.sorted(by: { $0.price < $1.price })
            if products.isEmpty {
                lastStatusMessage = L.purchaseUnavailable
            } else {
                lastStatusMessage = nil
            }
        } catch {
            lastStatusMessage = L.purchaseUnavailable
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
                    lastStatusMessage = L.purchaseDone
                case .unverified:
                    lastStatusMessage = L.purchaseFailed
                }
            case .userCancelled:
                lastStatusMessage = nil
            case .pending:
                lastStatusMessage = L.purchasePending
            @unknown default:
                lastStatusMessage = L.purchaseFailed
            }
        } catch {
            lastStatusMessage = L.purchaseFailed
        }
    }

    public func refreshEntitlements() async {
        var hasReportPack = false
        let now = Date()

        for await result in Transaction.currentEntitlements {
            guard case .verified(let tx) = result else { continue }
            if tx.revocationDate != nil { continue }
            if let exp = tx.expirationDate, exp < now { continue }
            if tx.productID == KiraKanitProductId.reportPack {
                hasReportPack = true
            }
        }

        unlockedReportPack = hasReportPack
    }

    public func restorePurchases() async {
        isPurchasing = true
        defer { isPurchasing = false }
        do {
            try await AppStore.sync()
            await refreshEntitlements()
            if unlockedReportPack {
                lastStatusMessage = L.purchaseRestored
            } else {
                lastStatusMessage = L.purchaseNoneFound
            }
        } catch {
            lastStatusMessage = L.purchaseRestoreFailed
        }
    }

    public func applyEntitlement(productId: String) {
        if productId == KiraKanitProductId.reportPack {
            unlockedReportPack = true
        }
    }

    private func handleTransactionUpdate(_ result: VerificationResult<Transaction>) async {
        guard case .verified(let tx) = result else { return }
        await tx.finish()
        await refreshEntitlements()
    }
}
