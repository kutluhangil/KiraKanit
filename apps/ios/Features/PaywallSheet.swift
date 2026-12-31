import StoreKit
import SwiftUI

struct PaywallSheet: View {
    let purchaseManager: PurchaseManager

    @Environment(\.dismiss) private var dismiss
    @State private var turn = HomeModelView.defaultTurn
    private let rooms = InspectionReport.sampleRooms()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: KiraKanitTokens.Spacing.md) {
                    HomeModelView(rooms: rooms, turn: $turn).frame(height: 220)
                    ScreenHeading(title: L.paywallTitle, subtitle: L.paywallSubtitle)
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach([L.paywallRooms, L.paywallPdf, L.paywallApproval, L.paywallCompare], id: \.self) { line in
                            Label(line, systemImage: "checkmark")
                                .font(KiraFont.headline)
                        }
                    }
                    .maketCard()
                    offer
                    if let message = purchaseManager.lastStatusMessage {
                        Text(message).font(KiraFont.callout).foregroundStyle(KK.onBgMuted)
                    }
                    Button(L.actionRestore) { Task { await purchaseManager.restorePurchases() } }
                        .buttonStyle(.maket(.quiet))
                        .disabled(purchaseManager.isPurchasing)
                    LegalLinks()
                }
                .padding(KiraKanitTokens.Spacing.lg)
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
            }
            .maketScreen()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L.actionClose) { dismiss() } }
            }
            .task {
                await purchaseManager.refreshEntitlements()
                await purchaseManager.loadProducts()
            }
        }
    }

    @ViewBuilder
    private var offer: some View {
        if purchaseManager.unlockedReportPack {
            Label(L.paywallActive, systemImage: "checkmark.seal.fill").font(KiraFont.headline).maketCard()
        } else if let product = purchaseManager.products.first {
            Button {
                Task {
                    await purchaseManager.purchase(product)
                    if purchaseManager.unlockedReportPack { dismiss() }
                }
            } label: {
                HStack(spacing: 10) {
                    if purchaseManager.isPurchasing { ProgressView().tint(KK.onAction) }
                    Text(L.actionBuy(product.displayPrice))
                }
            }
            .buttonStyle(.maket())
            .disabled(purchaseManager.isPurchasing)
        } else if purchaseManager.isLoadingProducts {
            ProgressView().frame(maxWidth: .infinity, minHeight: 54)
        } else {
            Button(L.actionRetryProducts) { Task { await purchaseManager.loadProducts() } }.buttonStyle(.maket())
        }
    }
}

struct LegalLinks: View {
    var body: some View {
        let base = KiraKanitServerConfig.current().baseURL
        HStack(spacing: KiraKanitTokens.Spacing.lg) {
            Link(L.linkPrivacy, destination: base.appending(path: "gizlilik"))
            Link(L.linkTerms, destination: base.appending(path: "kosullar"))
        }
        .font(KiraFont.caption)
        .foregroundStyle(KK.ink)
        .underline()
        .frame(minHeight: 44)
    }
}
