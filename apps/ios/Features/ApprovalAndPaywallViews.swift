import KiraKanitCore
import StoreKit
import SwiftUI

public struct ApprovalAndVersionSheet: View {
    @Bindable var store: KiraKanitStore
    let report: InspectionReport
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    @State private var partyName = ""
    @State private var partyEmail = ""
    @State private var disputeNote = ""
    @State private var lockBounce = 0
    @State private var shareURL: String?

    public init(store: KiraKanitStore, report: InspectionReport) {
        self.store = store
        self.report = report
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section("Bütünlük ve Durum") {
                    HStack(spacing: 10) {
                        Image(systemName: report.status == .locked ? "lock.fill" : "lock.open")
                            .foregroundStyle(
                                report.status == .locked
                                    ? KiraKanitTokens.Colors.primary(for: scheme)
                                    : KiraKanitTokens.Colors.pendingDot(for: scheme)
                            )
                            .symbolEffect(.bounce, value: lockBounce)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(report.kind.labelTR) · Sürüm \(report.version)")
                                .font(KiraKanitFont.body(15, weight: .semibold))
                            Text(report.status.labelTR)
                                .font(KiraKanitFont.body(12.5))
                                .foregroundStyle(.secondary)
                        }
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Manifest SHA-256")
                            .font(KiraKanitFont.body(12, weight: .semibold))
                            .foregroundStyle(.secondary)
                        Text(report.manifestSha256 ?? report.computeCurrentManifest())
                            .font(.system(size: 11, design: .monospaced))
                            .textSelection(.enabled)
                    }
                }

                Section("Karşı Tarafa Web Bağlantısı") {
                    let link = shareURL ?? "https://kirakanit.kutluhangil.dev/onay/\(report.id)"
                    ShareLink(item: URL(string: link) ?? URL(string: "https://kirakanit.kutluhangil.dev")!) {
                        Label("Onay bağlantısını paylaş", systemImage: "square.and.arrow.up")
                    }
                    Text("Karşı taraf uygulama indirmeden web üzerinden tek kullanımlık e-posta koduyla onaylar veya itiraz notu ekler.")
                        .font(KiraKanitFont.body(12.5))
                        .foregroundStyle(.secondary)
                }

                if report.status == .locked {
                    Section("Kilitli Sürüm") {
                        Text("Onaylanan sürüm değiştirilemez. Değişiklik yapmak için yeni bir sürüm (v\(report.version + 1)) açabilirsiniz; eski sürüm saklanır.")
                            .font(KiraKanitFont.body(13))
                        Button("Yeni sürüm aç (v\(report.version + 1))") {
                            store.createNewVersion(fromReportId: report.id)
                            dismiss()
                        }
                        .font(KiraKanitFont.body(15, weight: .semibold))
                    }
                } else {
                    Section("Yerinde Onay Kaydı (Çift Onay)") {
                        TextField("Karşı taraf adı soyadı", text: $partyName)
                        TextField("Doğrulanan e-posta", text: $partyEmail)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                        TextField("İtiraz varsa not (isteğe bağlı)", text: $disputeNote)

                        Button("Onaylıyorum ve Kilitle") {
                            store.recordApproval(
                                reportId: report.id,
                                partyName: partyName.isEmpty ? "Karşı Taraf" : partyName,
                                decision: "approved",
                                verifiedEmail: partyEmail.isEmpty ? "onay@ornek.tr" : partyEmail,
                                ipAddress: "127.0.0.1"
                            )
                            lockBounce += 1
                        }
                        .tint(KiraKanitTokens.Colors.primary(for: scheme))

                        Button("İtiraz Notu Ekle") {
                            store.recordApproval(
                                reportId: report.id,
                                partyName: partyName.isEmpty ? "Karşı Taraf" : partyName,
                                decision: "disputed",
                                note: disputeNote.isEmpty ? "Belirtilen hasar incelenecek" : disputeNote,
                                verifiedEmail: partyEmail.isEmpty ? "onay@ornek.tr" : partyEmail,
                                ipAddress: "127.0.0.1"
                            )
                        }
                        .tint(KiraKanitTokens.Colors.pendingText(for: scheme))
                    }
                }

                if !report.approvals.isEmpty {
                    Section("Onay Geçmişi") {
                        ForEach(report.approvals) { item in
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(item.partyName) · \(item.decision == "approved" ? "Onaylandı" : "İtiraz")")
                                    .font(KiraKanitFont.body(14, weight: .semibold))
                                Text("\(item.verifiedEmail) · IP \(item.ipPrefix)")
                                    .font(KiraKanitFont.body(12))
                                    .foregroundStyle(.secondary)
                                if let note = item.note {
                                    Text(note)
                                        .font(KiraKanitFont.body(12.5))
                                        .foregroundStyle(KiraKanitTokens.Colors.pendingText(for: scheme))
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Çift Onay ve Kilit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kapat") { dismiss() }
                }
            }
        }
    }
}

public struct PaywallSheet: View {
    @Bindable var purchaseManager: PurchaseManager
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    public init(purchaseManager: PurchaseManager) {
        self.purchaseManager = purchaseManager
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("KiraKanıt Tutanak Paketi")
                        .font(KiraKanitFont.serif(28, bold: true))
                        .foregroundStyle(KiraKanitTokens.Colors.ink(for: scheme))

                    Text("İlk taslak ve 2 oda çekimi ücretsizdir. Sınırsız oda, Türkçe PDF dışa aktarma, karşı taraf web onayı ve çıkış karşılaştırması için tek seferlik tutanak paketi açabilirsiniz.")
                        .font(KiraKanitFont.body(14))
                        .foregroundStyle(KiraKanitTokens.Colors.muted(for: scheme))

                    if purchaseManager.products.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Giriş + Çıkış Tutanak Paketi")
                                .font(KiraKanitFont.body(16, weight: .semibold))
                            Text("Tek seferlik · Abonelik gerektirmez · Reklamsız")
                                .font(KiraKanitFont.body(13))
                                .foregroundStyle(KiraKanitTokens.Colors.muted(for: scheme))
                            Text("App Store Connect ürünleri tanımlandığında yerel TL fiyatı burada otomatik görünür.")
                                .font(KiraKanitFont.body(12))
                                .foregroundStyle(KiraKanitTokens.Colors.muted(for: scheme))
                        }
                        .padding(18)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(KiraKanitTokens.Colors.surface(for: scheme), in: RoundedRectangle(cornerRadius: 20))
                    } else {
                        ForEach(purchaseManager.products, id: \.id) { product in
                            ProductView(id: product.id)
                                .productViewStyle(.compact)
                        }
                    }

                    Button {
                        Task { await purchaseManager.restorePurchases() }
                    } label: {
                        Text("Satın alımları geri yükle")
                            .font(KiraKanitFont.body(15, weight: .semibold))
                            .frame(maxWidth: .infinity, minHeight: 46)
                    }
                    .buttonStyle(.bordered)

                    if let msg = purchaseManager.lastStatusMessage {
                        Text(msg)
                            .font(KiraKanitFont.body(13))
                            .foregroundStyle(KiraKanitTokens.Colors.muted(for: scheme))
                    }
                }
                .padding(24)
            }
            .background(KiraKanitTokens.Colors.bg(for: scheme).ignoresSafeArea())
            .navigationTitle("Paketler")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Kapat") { dismiss() }
                }
            }
            .task {
                await purchaseManager.loadProducts()
            }
        }
    }
}
