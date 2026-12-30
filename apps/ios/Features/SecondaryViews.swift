import AuthenticationServices
import KiraKanitCore
import SwiftUI

public struct OnboardingView: View {
    @Bindable var store: KiraKanitStore
    @Environment(\.colorScheme) private var scheme

    public init(store: KiraKanitStore) {
        self.store = store
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: KiraKanitTokens.Spacing.xl) {
            Spacer()
            Text("KiraKanıt")
                .font(KiraKanitFont.serif(40, bold: true, relativeTo: .largeTitle))
                .foregroundStyle(KiraKanitTokens.Colors.primary(for: scheme))

            Text("Eve girerken taşınmazın durumunu kaydet, çıkışta düzenli ve tarihli durum kaydın hazır olsun.")
                .font(KiraKanitFont.serif(26, bold: false, relativeTo: .title2))
                .foregroundStyle(KiraKanitTokens.Colors.ink(for: scheme))

            Text("KiraKanıt noter tasdiki veya 5070 sayılı e-imza üretmez; HMK md. 199 kapsamında takdiri delil olarak değerlendirilebilecek, SHA-256 parmak izli tarihli durum kaydı tutar.")
                .font(KiraKanitFont.body(14, weight: .regular, relativeTo: .body))
                .foregroundStyle(KiraKanitTokens.Colors.muted(for: scheme))

            Spacer()

            Button {
                store.hasCompletedOnboarding = true
                store.save()
            } label: {
                Text("Giriş tutanağı başlat")
                    .font(KiraKanitFont.body(16, weight: .semibold, relativeTo: .headline))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(KiraKanitTokens.Colors.primary(for: scheme), in: RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)
        }
        .padding(KiraKanitTokens.Spacing.xl)
        .background(KiraKanitTokens.Colors.bg(for: scheme).ignoresSafeArea())
    }
}

public struct RoomsDirectoryView: View {
    @Bindable var store: KiraKanitStore
    @Environment(\.colorScheme) private var scheme

    public init(store: KiraKanitStore) {
        self.store = store
    }

    public var body: some View {
        List {
            if let report = store.activeReport {
                ForEach(report.rooms) { room in
                    Button {
                        store.selectedRoomId = room.id
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(room.name)
                                    .font(KiraKanitFont.body(15, weight: .semibold))
                                    .foregroundStyle(KiraKanitTokens.Colors.ink(for: scheme))
                                Text(room.isCompleted ? "\(room.photoCount) fotoğraf · \(room.noteCount) not" : "Henüz çekilmedi")
                                    .font(KiraKanitFont.body(12.5))
                                    .foregroundStyle(KiraKanitTokens.Colors.muted(for: scheme))
                            }
                            Spacer()
                            Text(room.isCompleted ? (room.noteCount > 0 ? "\(room.noteCount) not" : "Tamam") : "Eksik")
                                .font(KiraKanitFont.body(14, weight: .semibold))
                                .foregroundStyle(
                                    room.isCompleted && room.noteCount == 0
                                        ? KiraKanitTokens.Colors.ink(for: scheme)
                                        : KiraKanitTokens.Colors.pendingText(for: scheme)
                                )
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .navigationTitle("Odalar")
    }
}

public struct ComparisonPaneView: View {
    @Bindable var store: KiraKanitStore
    @Environment(\.colorScheme) private var scheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var selectedStepKey: String = CaptureStep.standardSteps.first?.key ?? "wide"
    @State private var splitRatio: CGFloat = 0.5
    @State private var quarterBucket: Int = 2

    public init(store: KiraKanitStore) {
        self.store = store
    }

    private var activeReport: InspectionReport? { store.activeReport }
    private var moveInReport: InspectionReport? { activeReport.flatMap { store.pairedMoveInReport(for: $0) } }
    private var moveOutReport: InspectionReport? { activeReport.flatMap { store.pairedMoveOutReport(for: $0) } }

    private var selectedRoomName: String {
        guard let report = activeReport else { return "Mutfak" }
        if let id = store.selectedRoomId, let found = report.rooms.first(where: { $0.id == id }) {
            return found.name
        }
        return report.rooms.first(where: { $0.name == "Mutfak" })?.name ?? report.rooms.first?.name ?? "Mutfak"
    }

    private var moveInRoom: RoomRecord? {
        moveInReport?.rooms.first(where: { $0.name == selectedRoomName })
    }

    private var moveOutRoom: RoomRecord? {
        moveOutReport?.rooms.first(where: { $0.name == selectedRoomName })
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: KiraKanitTokens.Spacing.md) {
                HStack {
                    Text("KARŞILAŞTIR · \(IntegrityEngine.turkishUppercased(selectedRoomName))")
                        .font(KiraKanitFont.body(13, weight: .semibold, relativeTo: .caption))
                        .tracking(0.4)
                        .foregroundStyle(KiraKanitTokens.Colors.muted(for: scheme))
                    Spacer()
                    if let moveIn = moveInReport, moveOutReport == nil {
                        Button("Çıkış tutanağı başlat") {
                            store.createMoveOutReport(fromMoveInId: moveIn.id)
                        }
                        .font(KiraKanitFont.body(13, weight: .semibold))
                        .foregroundStyle(KiraKanitTokens.Colors.primary(for: scheme))
                    }
                }

                Text(moveOutRoom?.damages.first?.note ?? moveInRoom?.damages.first?.note ?? "Tezgâh, sol köşe")
                    .font(KiraKanitFont.serif(28, bold: false, relativeTo: .title2))
                    .foregroundStyle(KiraKanitTokens.Colors.ink(for: scheme))

                // Step selector chips
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(CaptureStep.standardSteps) { step in
                            Button {
                                selectedStepKey = step.key
                            } label: {
                                Text(step.titleTR)
                                    .font(KiraKanitFont.body(12.5, weight: .semibold))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(
                                        selectedStepKey == step.key
                                            ? KiraKanitTokens.Colors.primary(for: scheme)
                                            : KiraKanitTokens.Colors.surfaceSubtle(for: scheme),
                                        in: Capsule()
                                    )
                                    .foregroundStyle(
                                        selectedStepKey == step.key ? .white : KiraKanitTokens.Colors.ink(for: scheme)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                let moveInMedia = moveInRoom?.media.first(where: { $0.stepKey == selectedStepKey })
                let moveOutMedia = moveOutRoom?.media.first(where: { $0.stepKey == selectedStepKey })
                let moveInCircles = moveInMedia.map { m in (moveInRoom?.damages ?? []).filter { $0.mediaId == m.id }.map(\.circle) } ?? []
                let moveOutCircles = moveOutMedia.map { m in (moveOutRoom?.damages ?? []).filter { $0.mediaId == m.id }.map(\.circle) } ?? []

                if horizontalSizeClass == .regular {
                    // iPhone Duo / Fold unfolded: side-by-side with center crease clearance
                    HStack(spacing: 28) {
                        photoSlot(
                            title: "Giriş fotoğrafı",
                            caption: moveInMedia != nil ? "Giriş · #\(String(moveInMedia!.sha256.prefix(10)))" : "Giriş · Yok",
                            media: moveInMedia,
                            circles: moveInCircles
                        )
                        photoSlot(
                            title: "Çıkış fotoğrafı",
                            caption: moveOutMedia != nil ? "Çıkış · #\(String(moveOutMedia!.sha256.prefix(10)))" : "Çıkış · Henüz çekilmedi",
                            media: moveOutMedia,
                            circles: moveOutCircles
                        )
                    }
                } else {
                    // Compact iPhone: interactive overlay slider with 25% haptic detents (A9)
                    VStack(spacing: 8) {
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                photoBox(title: "Çıkış fotoğrafı", media: moveOutMedia, circles: moveOutCircles)
                                photoBox(title: "Giriş fotoğrafı", media: moveInMedia, circles: moveInCircles)
                                    .mask(
                                        HStack(spacing: 0) {
                                            Rectangle().frame(width: geo.size.width * splitRatio)
                                            Spacer(minLength: 0)
                                        }
                                    )
                                Rectangle()
                                    .fill(Color.white)
                                    .frame(width: 3)
                                    .shadow(radius: 2)
                                    .offset(x: geo.size.width * splitRatio - 1.5)
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                            .gesture(
                                DragGesture(minimumDistance: 0)
                                    .onChanged { value in
                                        let clamped = min(max(value.location.x / max(geo.size.width, 1), 0.05), 0.95)
                                        splitRatio = clamped
                                        let bucket = Int((clamped * 4.0).rounded())
                                        if bucket != quarterBucket {
                                            quarterBucket = bucket
                                        }
                                    }
                                    .onEnded { _ in
                                        if splitRatio < 0.14 {
                                            withAnimation(kiraAnimation(reduceMotion)) { splitRatio = 0.08 }
                                        } else if splitRatio > 0.86 {
                                            withAnimation(kiraAnimation(reduceMotion)) { splitRatio = 0.92 }
                                        }
                                    }
                            )
                        }
                        .aspectRatio(4.0 / 3.0, contentMode: .fit)
                        .sensoryFeedback(.selection, trigger: quarterBucket)

                        HStack {
                            Text("Giriş: %\(Int(splitRatio * 100))")
                            Spacer()
                            Text("Çıkış: %\(100 - Int(splitRatio * 100))")
                        }
                        .font(KiraKanitFont.body(12))
                        .foregroundStyle(KiraKanitTokens.Colors.muted(for: scheme))
                    }
                }

                // Damages list with "Girişte vardı" badge
                let combinedDamages = (moveOutRoom?.damages ?? moveInRoom?.damages ?? [])
                if !combinedDamages.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Oda hasar notları")
                            .font(KiraKanitFont.body(14, weight: .semibold))
                        ForEach(combinedDamages) { dmg in
                            HStack(alignment: .top, spacing: 8) {
                                Text("• \(dmg.note)")
                                    .font(KiraKanitFont.body(13))
                                    .foregroundStyle(KiraKanitTokens.Colors.ink(for: scheme))
                                Spacer()
                                if dmg.existedAtMoveIn {
                                    Text("Girişte vardı")
                                        .font(KiraKanitFont.body(11, weight: .semibold))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(KiraKanitTokens.Colors.primaryContainer(for: scheme), in: Capsule())
                                        .foregroundStyle(KiraKanitTokens.Colors.onPrimaryContainer(for: scheme))
                                } else {
                                    Text("Yeni")
                                        .font(KiraKanitFont.body(11, weight: .semibold))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(KiraKanitTokens.Colors.pendingDot(for: scheme).opacity(0.18), in: Capsule())
                                        .foregroundStyle(KiraKanitTokens.Colors.pendingText(for: scheme))
                                }
                            }
                        }
                    }
                }

                Text("Her fotoğrafın parmak izi (SHA-256) ve sunucu saati tutanağa yazılır. İki tarafın onayı PDF'in son sayfasında.")
                    .font(KiraKanitFont.body(13, relativeTo: .footnote))
                    .foregroundStyle(KiraKanitTokens.Colors.muted(for: scheme))
                    .padding(KiraKanitTokens.Spacing.sm)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(KiraKanitTokens.Colors.bg(for: scheme), in: RoundedRectangle(cornerRadius: 16))
            }
            .padding(KiraKanitTokens.Spacing.xl)
            .background(KiraKanitTokens.Colors.surface(for: scheme), in: RoundedRectangle(cornerRadius: KiraKanitTokens.Radius.heroAndroid))
            .padding(KiraKanitTokens.Spacing.md)
        }
        .background(KiraKanitTokens.Colors.bg(for: scheme).ignoresSafeArea())
        .navigationTitle("Karşılaştır")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func photoSlot(title: String, caption: String, media: MediaRecord?, circles: [NormalizedCircle] = []) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            photoBox(title: title, media: media, circles: circles)
                .aspectRatio(3.0 / 4.0, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 18))
            Text(caption)
                .font(KiraKanitFont.body(12))
                .foregroundStyle(KiraKanitTokens.Colors.muted(for: scheme))
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private func photoBox(title: String, media: MediaRecord?, circles: [NormalizedCircle] = []) -> some View {
        GeometryReader { geo in
            ZStack {
                if let media, let data = store.loadMediaData(filename: media.localFilename), let img = UIImage(data: data) {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                } else {
                    KiraKanitTokens.Colors.surfaceSubtle(for: scheme)
                    VStack(spacing: 4) {
                        Text(title)
                            .font(KiraKanitFont.body(13, weight: .semibold))
                            .foregroundStyle(KiraKanitTokens.Colors.muted(for: scheme))
                        if let media {
                            Text("#\(String(media.sha256.prefix(10)))")
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundStyle(KiraKanitTokens.Colors.muted(for: scheme))
                        }
                    }
                }
                ForEach(Array(circles.enumerated()), id: \.offset) { _, c in
                    let p = c.project(width: geo.size.width, height: geo.size.height)
                    Circle()
                        .stroke(KiraKanitTokens.Colors.pendingDot(for: scheme), lineWidth: 2.5)
                        .fill(KiraKanitTokens.Colors.pendingDot(for: scheme).opacity(0.18))
                        .frame(width: p.r * 2, height: p.r * 2)
                        .position(x: p.x, y: p.y)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
        }
    }
}

public struct SettingsView: View {
    @Bindable var store: KiraKanitStore
    var purchaseManager: PurchaseManager
    var authManager: CloudAuthManager
    var uploadQueue: UploadQueueManager
    @State private var showPdfPreview = false
    @State private var showPaywall = false
    @State private var showDeleteConfirm = false
    @State private var authEmail = ""
    @State private var authOtp = ""
    @State private var otpRequested = false

    public init(
        store: KiraKanitStore,
        purchaseManager: PurchaseManager = PurchaseManager(),
        authManager: CloudAuthManager = CloudAuthManager(),
        uploadQueue: UploadQueueManager = UploadQueueManager()
    ) {
        self.store = store
        self.purchaseManager = purchaseManager
        self.authManager = authManager
        self.uploadQueue = uploadQueue
    }

    public var body: some View {
        Form {
            Section("Tutanak ve Satın Alma") {
                if let report = store.activeReport {
                    Button {
                        let isDemo = report.id == "demo-kadikoy-giris"
                        if purchaseManager.canExportOrShare(isDemoReport: isDemo) {
                            showPdfPreview = true
                        } else {
                            showPaywall = true
                        }
                    } label: {
                        Label("PDF tutanak önizle ve dışa aktar", systemImage: "doc.richtext")
                    }
                    .accessibilityHint("Türkçe karakterli ve SHA-256 parmak izli PDF tutanak oluşturur.")
                }
                Button {
                    showPaywall = true
                } label: {
                    Label("Tutanak paketini incele", systemImage: "bag")
                }
                Button {
                    Task { await purchaseManager.restorePurchases() }
                } label: {
                    Label("Satın alımları geri yükle", systemImage: "arrow.clockwise")
                }
                if let msg = purchaseManager.lastStatusMessage {
                    Text(msg)
                        .font(KiraKanitFont.body(12.5))
                        .foregroundStyle(.secondary)
                }
            }
            Section("Bulut Hesabı (Yedekleme ve Web Onayı)") {
                if let session = authManager.session {
                    LabeledContent("Hesap", value: session.email)
                    LabeledContent("Bekleyen yükleme", value: "\(uploadQueue.pendingCount)")
                    Button("Oturumu kapat", role: .destructive) {
                        authManager.signOut()
                    }
                } else {
                    TextField("E-posta adresiniz", text: $authEmail)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                    if !otpRequested {
                        Button("Tek kullanımlık giriş kodu gönder") {
                            Task {
                                await authManager.sendEmailOtp(email: authEmail)
                                if authManager.statusMessage?.contains("gönderildi") == true {
                                    otpRequested = true
                                }
                            }
                        }
                        .disabled(authManager.isBusy || !authEmail.contains("@"))
                    } else {
                        TextField("6 haneli kod", text: $authOtp)
                            .keyboardType(.numberPad)
                        Button("Girişi doğrula") {
                            Task {
                                await authManager.verifyEmailOtp(email: authEmail, code: authOtp)
                                if authManager.isSignedIn {
                                    otpRequested = false
                                    authOtp = ""
                                }
                            }
                        }
                        .disabled(authManager.isBusy || authOtp.count < 6)
                    }
                    SignInWithAppleButton(.signIn) { request in
                        request.requestedScopes = [.email, .fullName]
                    } onCompletion: { result in
                        if case .success(let auth) = result,
                           let credential = auth.credential as? ASAuthorizationAppleIDCredential,
                           let tokenData = credential.identityToken,
                           let idToken = String(data: tokenData, encoding: .utf8) {
                            Task {
                                await authManager.signInWithApple(idToken: idToken)
                            }
                        }
                    }
                    .frame(height: 44)
                }
                if let status = authManager.statusMessage {
                    Text(status)
                        .font(KiraKanitFont.body(12.5))
                        .foregroundStyle(.secondary)
                }
            }
            Section("Hesap ve Yedekleme") {
                LabeledContent("Depolama", value: "Önce cihaz (Yerel)")
                LabeledContent("Sunucu konumu", value: "Türkiye (kirakanit.kutluhangil.dev)")
                LabeledContent("Veri saklama", value: "Çıkıştan 3 yıl sonra sor")
            }
            Section("Gizlilik ve Hukuki Sınır") {
                Text("KiraKanıt hukuki görüş, noter tasdiki veya 5070 sayılı e-imza/zaman damgası üretmez; HMK md. 199 kapsamında takdiri delil olarak değerlendirilebilecek, SHA-256 parmak izli tarihli durum kaydı tutar.")
                    .font(KiraKanitFont.body(13))
                Link("Gizlilik Politikası ve KVKK", destination: URL(string: "https://kirakanit.kutluhangil.dev/gizlilik")!)
                Button("Hesabı ve yerel kayıtları sil", role: .destructive) {
                    showDeleteConfirm = true
                }
            }
        }
        .navigationTitle("Ayarlar")
        .sheet(isPresented: $showPdfPreview) {
            if let report = store.activeReport {
                PdfPreviewSheet(store: store, report: report)
            }
        }
        .sheet(isPresented: $showPaywall) {
            PaywallSheet(purchaseManager: purchaseManager)
        }
        .alert("Tüm kayıtlar silinsin mi?", isPresented: $showDeleteConfirm) {
            Button("Vazgeç", role: .cancel) {}
            Button("Sil", role: .destructive) {
                Task {
                    _ = await authManager.deleteCloudAccount()
                    store.deleteAllLocalData()
                    uploadQueue.clearAll()
                }
            }
        } message: {
            Text("Cihazdaki tüm tutanaklar silinir. Bulut hesabınız açıksa sunucu kayıtları da kalıcı olarak kaldırılır.")
        }
    }
}

public struct PrivacyLegalSummaryPane: View {
    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("KVKK ve Bütünlük")
                .font(KiraKanitFont.serif(24, bold: true))
            Text("Verileriniz siz paylaşmadıkça yalnızca cihazınızda saklanır. Web onay görünümü yalnız davet ettiğiniz karşı taraf için imzalı geçici bağlantıyla açılır.")
                .font(KiraKanitFont.body(14))
            Spacer()
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
