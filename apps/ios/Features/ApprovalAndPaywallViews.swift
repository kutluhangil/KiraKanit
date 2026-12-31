import KiraKanitCore
import StoreKit
import SwiftUI

public struct ApprovalAndVersionSheet: View {
    @Bindable var store: KiraKanitStore
    let report: InspectionReport
    var purchaseManager: PurchaseManager
    var authManager: CloudAuthManager
    var uploadQueue: UploadQueueManager
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    @State private var partyName = ""
    @State private var partyEmail = ""
    @State private var disputeNote = ""
    @State private var lockBounce = 0
    @State private var shareURL: String?
    @State private var shareStatusMessage: String?
    @State private var isSyncingLink = false
    @State private var isRefreshingStatus = false
    @State private var isSubmittingLocalApproval = false
    @State private var showPaywall = false
    @State private var keysReturnedAt = ""
    @State private var keysReceivedBy = ""
    @State private var tbk335Statement = ""

    public init(
        store: KiraKanitStore,
        report: InspectionReport,
        purchaseManager: PurchaseManager = PurchaseManager(),
        authManager: CloudAuthManager = CloudAuthManager(),
        uploadQueue: UploadQueueManager = UploadQueueManager()
    ) {
        self.store = store
        self.report = report
        self.purchaseManager = purchaseManager
        self.authManager = authManager
        self.uploadQueue = uploadQueue
    }

    private var isDemoReport: Bool {
        report.id == "demo-kadikoy-giris"
    }

    private var canRecordLocalApproval: Bool {
        !partyName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isSubmittingLocalApproval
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
                    if isDemoReport {
                        if let demoURL = URL(string: "\(KiraKanitServerConfig.current().baseURL.absoluteString)/onay/demo") {
                            ShareLink(item: demoURL) {
                                Label("Örnek web onay bağlantısını paylaş", systemImage: "square.and.arrow.up")
                            }
                        }
                        Text("Örnek tutanak için demo önizleme bağlantısı paylaşılır. Kendi mülkünüzde güvenli tek kullanımlık davet bağlantısı üretilir.")
                            .font(KiraKanitFont.body(12.5))
                            .foregroundStyle(.secondary)
                    } else {
                        Button {
                            if !purchaseManager.canExportOrShare(isDemoReport: false) {
                                showPaywall = true
                                return
                            }
                            Task { await generateCloudShareLink() }
                        } label: {
                            HStack {
                                Label(
                                    isSyncingLink ? "Buluta yükleniyor..." : "Güvenli onay bağlantısı oluştur",
                                    systemImage: "link.badge.plus"
                                )
                                if isSyncingLink {
                                    Spacer()
                                    ProgressView()
                                }
                            }
                        }
                        .disabled(isSyncingLink)

                        if let link = shareURL, let url = URL(string: link) {
                            ShareLink(item: url) {
                                Label("Bağlantıyı paylaş", systemImage: "square.and.arrow.up")
                            }
                            ShareLink(item: CloudSyncService.buildWhatsAppShareText(report: report, shareURL: link)) {
                                Label("WhatsApp / Mesaj özeti gönder", systemImage: "message")
                            }
                            Text(link)
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundStyle(.secondary)
                                .textSelection(.enabled)
                        }

                        Button {
                            Task { await refreshStatusFromServer() }
                        } label: {
                            HStack {
                                Label(
                                    isRefreshingStatus ? "Durum kontrol ediliyor..." : "Sunucudan onay durumunu yenile",
                                    systemImage: "arrow.triangle.2.circlepath"
                                )
                                if isRefreshingStatus {
                                    Spacer()
                                    ProgressView()
                                }
                            }
                        }
                        .disabled(isRefreshingStatus)

                        if let msg = shareStatusMessage {
                            Text(msg)
                                .font(KiraKanitFont.body(12.5))
                                .foregroundStyle(KiraKanitTokens.Colors.pendingText(for: scheme))
                        }

                        Text("Karşı taraf uygulama indirmeden web üzerinden tek kullanımlık e-posta koduyla onaylar veya itiraz notu ekler.")
                            .font(KiraKanitFont.body(12.5))
                            .foregroundStyle(.secondary)
                    }
                }

                if report.kind == .moveOut && report.status != .locked {
                    Section("Anahtar Teslim ve TBK md. 335 Şerhi") {
                        TextField("Anahtar teslim tarih / saati", text: $keysReturnedAt)
                        TextField("Teslim alan kişi (Ev sahibi / yetkili)", text: $keysReceivedBy)
                        TextField(
                            "TBK md. 335 yazılı bildirim şerhi",
                            text: $tbk335Statement,
                            axis: .vertical
                        )
                        .lineLimit(2...4)
                        Button("Tahliye şerhini tutanağa kaydet") {
                            var updated = report.turkeyDetails
                            updated.handover = MoveOutHandover(
                                keysReturnedAt: keysReturnedAt,
                                receivedBy: keysReceivedBy,
                                tbk335Statement: tbk335Statement.isEmpty
                                    ? "Taşınmaz bu tarih itibarıyla tahliye edilip anahtarlar teslim alınmıştır; TBK md. 335 uyarınca bildirilen eksikler yukarıdaki hasar listesiyle sınırlıdır."
                                    : tbk335Statement
                            )
                            store.updateTurkeyDetails(reportId: report.id, details: updated)
                            shareStatusMessage = "Anahtar teslim ve TBK md. 335 şerhi kaydedildi."
                        }
                    }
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
                    Section("Yüz Yüze Yerel Kilit (Çevrimdışı)") {
                        TextField("Karşı taraf adı soyadı (zorunlu)", text: $partyName)
                        TextField("Karşı taraf e-postası (isteğe bağlı)", text: $partyEmail)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                        TextField("İtiraz varsa not (itiraz için zorunlu)", text: $disputeNote)

                        Button("Yüz yüze onayla ve yerel kilitle") {
                            isSubmittingLocalApproval = true
                            let trimmedName = partyName.trimmingCharacters(in: .whitespacesAndNewlines)
                            let trimmedEmail = partyEmail.trimmingCharacters(in: .whitespacesAndNewlines)
                            let contactLabel = EmailValidation.isValid(trimmedEmail)
                                ? trimmedEmail.lowercased()
                                : "Yüz yüze cihaz onayı (e-posta OTP yok)"
                            store.recordApproval(
                                reportId: report.id,
                                partyName: trimmedName,
                                decision: "approved",
                                verifiedEmail: contactLabel,
                                ipAddress: "local-device"
                            )
                            lockBounce += 1
                            isSubmittingLocalApproval = false
                        }
                        .tint(KiraKanitTokens.Colors.primary(for: scheme))
                        .disabled(!canRecordLocalApproval)

                        Button("İtiraz Notu Ekle") {
                            let trimmedNote = disputeNote.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard trimmedNote.count >= 3 else {
                                shareStatusMessage = "İtiraz notu en az 3 karakter olmalıdır."
                                return
                            }
                            isSubmittingLocalApproval = true
                            let trimmedName = partyName.trimmingCharacters(in: .whitespacesAndNewlines)
                            let trimmedEmail = partyEmail.trimmingCharacters(in: .whitespacesAndNewlines)
                            let contactLabel = EmailValidation.isValid(trimmedEmail)
                                ? trimmedEmail.lowercased()
                                : "Yüz yüze cihaz kaydı"
                            store.recordApproval(
                                reportId: report.id,
                                partyName: trimmedName,
                                decision: "disputed",
                                note: trimmedNote,
                                verifiedEmail: contactLabel,
                                ipAddress: "local-device"
                            )
                            disputeNote = ""
                            isSubmittingLocalApproval = false
                        }
                        .tint(KiraKanitTokens.Colors.pendingText(for: scheme))
                        .disabled(!canRecordLocalApproval || disputeNote.trimmingCharacters(in: .whitespacesAndNewlines).count < 3)

                        Text("E-posta doğrulamalı ve sunucu zaman damgalı onay için yukarıdaki web bağlantısını kullanın.")
                            .font(KiraKanitFont.body(12))
                            .foregroundStyle(.secondary)
                    }
                }

                if !report.approvals.isEmpty {
                    Section("Onay Geçmişi") {
                        ForEach(report.approvals) { item in
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(item.partyName) · \(item.decision == "approved" ? "Onaylandı" : "İtiraz")")
                                    .font(KiraKanitFont.body(14, weight: .semibold))
                                Text("\(item.verifiedEmail) · \(item.ipPrefix == "unknown" ? "Yerel cihaz" : "IP \(item.ipPrefix)")")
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
            .sheet(isPresented: $showPaywall) {
                PaywallSheet(purchaseManager: purchaseManager)
            }
            .onAppear {
                keysReturnedAt = report.turkeyDetails.handover.keysReturnedAt
                keysReceivedBy = report.turkeyDetails.handover.receivedBy
                tbk335Statement = report.turkeyDetails.handover.tbk335Statement
            }
        }
    }

    private func refreshStatusFromServer() async {
        guard let session = authManager.session else {
            shareStatusMessage = ServerClientError.notSignedIn.localizedDescription
            return
        }
        isRefreshingStatus = true
        defer { isRefreshingStatus = false }
        do {
            let res = try await CloudSyncService.refreshReportStatus(
                reportId: report.id,
                store: store,
                authManager: authManager,
                session: session
            )
            shareStatusMessage = "Sunucu durumu senkronize edildi: \(res.status) (\(res.approvals.count) onay kaydı)."
            if res.status == "locked" { lockBounce += 1 }
        } catch {
            shareStatusMessage = error.localizedDescription
        }
    }

    private func generateCloudShareLink() async {
        guard let session = authManager.session else {
            shareStatusMessage = ServerClientError.notSignedIn.localizedDescription
            return
        }
        isSyncingLink = true
        shareStatusMessage = nil
        defer { isSyncingLink = false }
        do {
            let response = try await CloudSyncService.syncAndCreateShareLink(
                report: report,
                store: store,
                uploadQueue: uploadQueue,
                authManager: authManager,
                session: session,
                recipientEmail: partyEmail
            )
            shareURL = response.share_url
            shareStatusMessage = "Davet bağlantısı oluşturuldu (7 gün geçerli)."
        } catch {
            shareStatusMessage = error.localizedDescription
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

                    Text("İlk taslak ve 2 oda çekimi ücretsizdir. Sınırsız oda, Türkçe PDF dışa aktarma, karşı taraf web onayı ve çıkış karşılaştırması için tek seferlik tutanak paketini açabilirsiniz.")
                        .font(KiraKanitFont.body(14))
                        .foregroundStyle(KiraKanitTokens.Colors.muted(for: scheme))

                    if purchaseManager.unlockedReportPack {
                        Label("Tutanak paketi aktif — tüm özellikler açık.", systemImage: "checkmark.seal.fill")
                            .font(KiraKanitFont.body(15, weight: .semibold))
                            .foregroundStyle(KiraKanitTokens.Colors.primary(for: scheme))
                            .padding(16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(KiraKanitTokens.Colors.primaryContainer(for: scheme), in: RoundedRectangle(cornerRadius: 16))
                    } else if purchaseManager.isLoadingProducts {
                        HStack(spacing: 12) {
                            ProgressView()
                            Text("App Store ürün bilgisi yükleniyor...")
                                .font(KiraKanitFont.body(14))
                                .foregroundStyle(KiraKanitTokens.Colors.muted(for: scheme))
                        }
                        .padding(18)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(KiraKanitTokens.Colors.surface(for: scheme), in: RoundedRectangle(cornerRadius: 20))
                    } else if purchaseManager.products.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Giriş + Çıkış Tutanak Paketi")
                                .font(KiraKanitFont.body(16, weight: .semibold))
                            Text("Tek seferlik satın alım · Abonelik gerektirmez · Reklamsız")
                                .font(KiraKanitFont.body(13))
                                .foregroundStyle(KiraKanitTokens.Colors.muted(for: scheme))
                            Button {
                                Task { await purchaseManager.loadProducts() }
                            } label: {
                                Label("Ürün bilgisini tekrar yükle", systemImage: "arrow.clockwise")
                                    .font(KiraKanitFont.body(14, weight: .semibold))
                                    .frame(maxWidth: .infinity, minHeight: 44)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(KiraKanitTokens.Colors.primary(for: scheme))
                            .foregroundStyle(KiraKanitTokens.Colors.onPrimary(for: scheme))
                        }
                        .padding(18)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(KiraKanitTokens.Colors.surface(for: scheme), in: RoundedRectangle(cornerRadius: 20))
                    } else {
                        ForEach(purchaseManager.products, id: \.id) { product in
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(product.displayName)
                                            .font(KiraKanitFont.body(16, weight: .semibold))
                                            .foregroundStyle(KiraKanitTokens.Colors.ink(for: scheme))
                                        Text(product.description)
                                            .font(KiraKanitFont.body(13))
                                            .foregroundStyle(KiraKanitTokens.Colors.muted(for: scheme))
                                    }
                                    Spacer()
                                    Text(product.displayPrice)
                                        .font(KiraKanitFont.body(18, weight: .bold))
                                        .foregroundStyle(KiraKanitTokens.Colors.primary(for: scheme))
                                }

                                Button {
                                    Task {
                                        await purchaseManager.purchase(product)
                                        if purchaseManager.unlockedReportPack {
                                            dismiss()
                                        }
                                    }
                                } label: {
                                    HStack {
                                        if purchaseManager.isPurchasing {
                                            ProgressView()
                                                .tint(KiraKanitTokens.Colors.onPrimary(for: scheme))
                                        }
                                        Text("Satın Al · \(product.displayPrice)")
                                            .font(KiraKanitFont.body(15, weight: .semibold))
                                    }
                                    .foregroundStyle(KiraKanitTokens.Colors.onPrimary(for: scheme))
                                    .frame(maxWidth: .infinity, minHeight: 48)
                                    .background(KiraKanitTokens.Colors.primary(for: scheme), in: RoundedRectangle(cornerRadius: 14))
                                }
                                .buttonStyle(.plain)
                                .disabled(purchaseManager.isPurchasing)
                            }
                            .padding(18)
                            .background(KiraKanitTokens.Colors.surface(for: scheme), in: RoundedRectangle(cornerRadius: 20))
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
                    .disabled(purchaseManager.isPurchasing)

                    if let msg = purchaseManager.lastStatusMessage {
                        Text(msg)
                            .font(KiraKanitFont.body(13))
                            .foregroundStyle(KiraKanitTokens.Colors.muted(for: scheme))
                    }

                    HStack(spacing: 16) {
                        if let privacyURL = URL(string: "\(KiraKanitServerConfig.current().baseURL.absoluteString)/gizlilik") {
                            Link("Gizlilik ve KVKK", destination: privacyURL)
                                .font(KiraKanitFont.body(12.5))
                        }
                        if let supportURL = URL(string: "mailto:destek@kutluhangil.dev") {
                            Link("Destek", destination: supportURL)
                                .font(KiraKanitFont.body(12.5))
                        }
                    }
                    .padding(.top, 4)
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
                await purchaseManager.refreshEntitlements()
                await purchaseManager.loadProducts()
            }
        }
    }
}
