import AuthenticationServices
import KiraKanitCore
import SwiftUI

public struct OnboardingView: View {
    @Bindable var store: KiraKanitStore
    @Environment(\.colorScheme) private var scheme
    @State private var showPropertyForm = false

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

            VStack(spacing: 12) {
                Button {
                    showPropertyForm = true
                } label: {
                    Text("İlk giriş tutanağını oluştur")
                        .font(KiraKanitFont.body(16, weight: .semibold, relativeTo: .headline))
                        .foregroundStyle(KiraKanitTokens.Colors.onPrimary(for: scheme))
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background(KiraKanitTokens.Colors.primary(for: scheme), in: RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain)

                Button {
                    store.loadDemoReport()
                } label: {
                    Text("Örnek tutanakla incele")
                        .font(KiraKanitFont.body(15, weight: .semibold, relativeTo: .subheadline))
                        .foregroundStyle(KiraKanitTokens.Colors.primary(for: scheme))
                        .frame(maxWidth: .infinity, minHeight: 46)
                        .background(KiraKanitTokens.Colors.surface(for: scheme), in: RoundedRectangle(cornerRadius: 16))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(KiraKanitTokens.Colors.outline(for: scheme), lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(KiraKanitTokens.Spacing.xl)
        .background(KiraKanitTokens.Colors.bg(for: scheme).ignoresSafeArea())
        .sheet(isPresented: $showPropertyForm) {
            PropertyFormView(store: store)
        }
    }
}

public struct RoomsDirectoryView: View {
    @Bindable var store: KiraKanitStore
    var purchaseManager: PurchaseManager
    var authManager: CloudAuthManager
    var uploadQueue: UploadQueueManager
    @Environment(\.colorScheme) private var scheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var detailRoomTarget: RoomRecord?
    @State private var captureRoomTarget: RoomRecord?
    @State private var annotateTarget: (roomId: String, media: MediaRecord)?
    @State private var pendingAction: PendingRoomModal?
    @State private var showPaywall = false

    private enum PendingRoomModal {
        case capture(RoomRecord)
        case annotate(String, MediaRecord)
    }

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

    private func startCapture(for room: RoomRecord, in report: InspectionReport) {
        let isDemo = report.id == "demo-kadikoy-giris"
        if !isDemo && !room.isCompleted && !purchaseManager.isFreeRoomCaptureAllowed(currentCompletedRooms: report.completedRoomCount) {
            showPaywall = true
            return
        }
        captureRoomTarget = room
    }

    public var body: some View {
        List {
            if let report = store.activeReport {
                ForEach(report.rooms) { room in
                    Button {
                        store.selectedRoomId = room.id
                        if horizontalSizeClass != .regular {
                            if room.isCompleted {
                                detailRoomTarget = room
                            } else {
                                startCapture(for: room, in: report)
                            }
                        }
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(room.name)
                                    .font(KiraKanitFont.body(15, weight: .semibold))
                                    .foregroundStyle(KiraKanitTokens.Colors.ink(for: scheme))
                                Text(room.isCompleted ? "\(room.photoCount) medya · \(room.noteCount) not" : "Henüz çekilmedi")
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
                            if horizontalSizeClass != .regular {
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(KiraKanitTokens.Colors.muted(for: scheme))
                            }
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(
                        horizontalSizeClass == .regular && store.selectedRoomId == room.id
                            ? KiraKanitTokens.Colors.primaryContainer(for: scheme).opacity(0.4)
                            : Color.clear
                    )
                }
            } else {
                ContentUnavailableView(
                    "Oda bulunamadı",
                    systemImage: "house",
                    description: Text("Önce Tutanak sekmesinden bir mülk oluşturun.")
                )
            }
        }
        .navigationTitle("Odalar")
        .sheet(item: $detailRoomTarget, onDismiss: {
            guard let action = pendingAction, let report = store.activeReport else { return }
            pendingAction = nil
            switch action {
            case .capture(let rm): startCapture(for: rm, in: report)
            case .annotate(let rmId, let media): annotateTarget = (rmId, media)
            }
        }) { room in
            if let report = store.activeReport {
                RoomDetailView(
                    store: store,
                    reportId: report.id,
                    roomId: room.id,
                    uploadQueue: uploadQueue,
                    onStartCapture: { pendingAction = .capture(room) },
                    onAnnotateMedia: { media in pendingAction = .annotate(room.id, media) }
                )
            }
        }
        .fullScreenCover(item: $captureRoomTarget, onDismiss: {
            if case .annotate(let rmId, let media) = pendingAction {
                pendingAction = nil
                annotateTarget = (rmId, media)
            }
        }) { room in
            if let report = store.activeReport {
                GuidedCaptureView(
                    store: store,
                    reportId: report.id,
                    roomId: room.id,
                    uploadQueue: uploadQueue,
                    authManager: authManager,
                    onAnnotateLastPhoto: { media in
                        pendingAction = .annotate(room.id, media)
                        captureRoomTarget = nil
                    }
                )
            }
        }
        .sheet(isPresented: Binding(
            get: { annotateTarget != nil },
            set: { if !$0 { annotateTarget = nil } }
        )) {
            if let target = annotateTarget, let report = store.activeReport {
                DamageAnnotationView(
                    store: store,
                    reportId: report.id,
                    roomId: target.roomId,
                    media: target.media
                )
            }
        }
        .sheet(isPresented: $showPaywall) {
            PaywallSheet(purchaseManager: purchaseManager)
        }
    }
}

public struct ComparisonPaneView: View {
    @Bindable var store: KiraKanitStore
    var purchaseManager: PurchaseManager
    @Environment(\.colorScheme) private var scheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var selectedStepKey: String = CaptureStep.standardSteps.first?.key ?? "wide"
    @State private var splitRatio: CGFloat = 0.5
    @State private var quarterBucket: Int = 2
    @State private var showPaywall = false
    @State private var isCreatingMoveOut = false

    public init(store: KiraKanitStore, purchaseManager: PurchaseManager = PurchaseManager()) {
        self.store = store
        self.purchaseManager = purchaseManager
    }

    private var activeReport: InspectionReport? { store.activeReport }
    private var moveInReport: InspectionReport? { activeReport.flatMap { store.pairedMoveInReport(for: $0) } }
    private var moveOutReport: InspectionReport? { activeReport.flatMap { store.pairedMoveOutReport(for: $0) } }

    private var selectedRoomName: String {
        guard let report = activeReport else { return "Oda" }
        if let id = store.selectedRoomId, let found = report.rooms.first(where: { $0.id == id }) {
            return found.name
        }
        return report.rooms.first(where: { $0.name == "Mutfak" })?.name ?? report.rooms.first?.name ?? "Oda"
    }

    private var moveInRoom: RoomRecord? {
        moveInReport?.rooms.first(where: { $0.name == selectedRoomName })
    }

    private var moveOutRoom: RoomRecord? {
        moveOutReport?.rooms.first(where: { $0.name == selectedRoomName })
    }

    private var comparisonHeadline: String {
        if let note = moveOutRoom?.damages.first?.note, !note.isEmpty { return note }
        if let note = moveInRoom?.damages.first?.note, !note.isEmpty { return note }
        return "\(selectedRoomName) · Giriş / Çıkış"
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
                            guard !isCreatingMoveOut else { return }
                            let isDemo = moveIn.id == "demo-kadikoy-giris"
                            if !purchaseManager.canExportOrShare(isDemoReport: isDemo) {
                                showPaywall = true
                                return
                            }
                            isCreatingMoveOut = true
                            store.createMoveOutReport(fromMoveInId: moveIn.id)
                            isCreatingMoveOut = false
                        }
                        .font(KiraKanitFont.body(13, weight: .semibold))
                        .foregroundStyle(KiraKanitTokens.Colors.primary(for: scheme))
                        .disabled(isCreatingMoveOut)
                    }
                }

                Text(comparisonHeadline)
                    .font(KiraKanitFont.serif(26, bold: false, relativeTo: .title2))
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
                                    .padding(.vertical, 8)
                                    .background(
                                        selectedStepKey == step.key
                                            ? KiraKanitTokens.Colors.primary(for: scheme)
                                            : KiraKanitTokens.Colors.surfaceSubtle(for: scheme),
                                        in: Capsule()
                                    )
                                    .foregroundStyle(
                                        selectedStepKey == step.key
                                            ? KiraKanitTokens.Colors.onPrimary(for: scheme)
                                            : KiraKanitTokens.Colors.ink(for: scheme)
                                    )
                            }
                            .buttonStyle(.plain)
                            .frame(minHeight: 44)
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
                            caption: moveInMedia.map { "Giriş · #\(String($0.sha256.prefix(10)))" } ?? "Giriş · Yok",
                            media: moveInMedia,
                            circles: moveInCircles
                        )
                        photoSlot(
                            title: "Çıkış fotoğrafı",
                            caption: moveOutMedia.map { "Çıkış · #\(String($0.sha256.prefix(10)))" } ?? "Çıkış · Henüz çekilmedi",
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
                        .accessibilityElement()
                        .accessibilityLabel("Giriş ve çıkış fotoğrafı karşılaştırma sürgüsü")
                        .accessibilityValue("Giriş yüzde \(Int(splitRatio * 100)), Çıkış yüzde \(100 - Int(splitRatio * 100))")
                        .accessibilityAdjustableAction { direction in
                            switch direction {
                            case .increment: splitRatio = min(0.95, splitRatio + 0.15)
                            case .decrement: splitRatio = max(0.05, splitRatio - 0.15)
                            @unknown default: break
                            }
                        }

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
        .sheet(isPresented: $showPaywall) {
            PaywallSheet(purchaseManager: purchaseManager)
        }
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
        let fileURL = media.flatMap { store.mediaFileURL(filename: $0.localFilename) }
        GeometryReader { geo in
            ZStack {
                KiraKanitTokens.Colors.surfaceSubtle(for: scheme)
                if let fileURL {
                    AsyncMediaImageView(fileURL: fileURL, maxPixelSize: 900)
                } else {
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
    @State private var showSignOutConfirm = false
    @State private var deleteErrorMessage: String?
    @State private var authEmail = ""
    @State private var authOtp = ""
    @State private var otpRequested = false
    @State private var currentAppleNonce: String?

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
                    Toggle("Yalnızca Wi-Fi üzerinden yükle", isOn: Binding(
                        get: { uploadQueue.wifiOnly },
                        set: { uploadQueue.wifiOnly = $0 }
                    ))
                    Button("Oturumu kapat", role: .destructive) {
                        showSignOutConfirm = true
                    }
                } else {
                    TextField("E-posta adresiniz", text: $authEmail)
                        .keyboardType(.emailAddress)
                        .textContentType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .disabled(otpRequested)
                    if !otpRequested {
                        Button("Tek kullanımlık giriş kodu gönder") {
                            Task {
                                if await authManager.sendEmailOtp(email: authEmail) {
                                    otpRequested = true
                                }
                            }
                        }
                        .disabled(authManager.isBusy || !EmailValidation.isValid(authEmail))
                    } else {
                        TextField("6 haneli kod", text: $authOtp)
                            .keyboardType(.numberPad)
                            .textContentType(.oneTimeCode)
                        Button("Girişi doğrula") {
                            Task {
                                if await authManager.verifyEmailOtp(email: authEmail, code: authOtp) {
                                    otpRequested = false
                                    authOtp = ""
                                    await resumePendingUploadsIfSignedIn()
                                }
                            }
                        }
                        .disabled(authManager.isBusy || authOtp.trimmingCharacters(in: .whitespacesAndNewlines).count < 6)

                        HStack {
                            Button("Kodu tekrar gönder") {
                                Task { _ = await authManager.sendEmailOtp(email: authEmail) }
                            }
                            .disabled(authManager.isBusy)
                            Spacer()
                            Button("E-postayı değiştir") {
                                otpRequested = false
                                authOtp = ""
                                authManager.statusMessage = nil
                            }
                            .disabled(authManager.isBusy)
                        }
                        .font(KiraKanitFont.body(13))
                    }
                    SignInWithAppleButton(.signIn) { request in
                        let rawNonce = AppleNonceHelper.randomNonceString()
                        currentAppleNonce = rawNonce
                        request.requestedScopes = [.email]
                        request.nonce = AppleNonceHelper.sha256(rawNonce)
                    } onCompletion: { result in
                        switch result {
                        case .success(let auth):
                            if let credential = auth.credential as? ASAuthorizationAppleIDCredential,
                               let tokenData = credential.identityToken,
                               let idToken = String(data: tokenData, encoding: .utf8) {
                                let authCode = credential.authorizationCode.flatMap { String(data: $0, encoding: .utf8) }
                                let nonceToSend = currentAppleNonce
                                currentAppleNonce = nil
                                Task {
                                    if await authManager.signInWithApple(
                                        idToken: idToken,
                                        rawNonce: nonceToSend,
                                        authorizationCode: authCode
                                    ) {
                                        await resumePendingUploadsIfSignedIn()
                                    }
                                }
                            } else {
                                authManager.statusMessage = "Apple kimlik doğrulama yanıtı okunamadı."
                            }
                        case .failure(let error):
                            currentAppleNonce = nil
                            let nsErr = error as NSError
                            if nsErr.domain == ASAuthorizationError.errorDomain && nsErr.code == ASAuthorizationError.canceled.rawValue {
                                return
                            }
                            authManager.statusMessage = "Apple ile giriş başarısız oldu: \(error.localizedDescription)"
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
            Section("Depolama ve Sunucu") {
                LabeledContent("Depolama", value: "Önce cihaz (Yerel)")
                LabeledContent("Sunucu", value: KiraKanitServerConfig.current().baseURL.host ?? "kirakanit.kutluhangil.dev")
            }
            Section("Gizlilik, Destek ve Hukuki Sınır") {
                Text("KiraKanıt hukuki görüş, noter tasdiki veya 5070 sayılı e-imza/zaman damgası üretmez; HMK md. 199 kapsamında takdiri delil olarak değerlendirilebilecek, SHA-256 parmak izli tarihli durum kaydı tutar.")
                    .font(KiraKanitFont.body(13))
                if let privacyURL = URL(string: "\(KiraKanitServerConfig.current().baseURL.absoluteString)/gizlilik") {
                    Link("Gizlilik Politikası ve KVKK", destination: privacyURL)
                }
                if let supportURL = URL(string: "mailto:destek@kutluhangil.dev") {
                    Link("Destek ve KVKK Başvurusu (destek@kutluhangil.dev)", destination: supportURL)
                }
                Button(
                    authManager.isSignedIn ? "Hesabı ve tüm kayıtları kalıcı olarak sil" : "Cihazdaki yerel kayıtları sil",
                    role: .destructive
                ) {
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
        .alert("Oturumu kapat?", isPresented: $showSignOutConfirm) {
            Button("Vazgeç", role: .cancel) {}
            Button("Oturumu kapat ve cihazı temizle", role: .destructive) {
                Task {
                    await authManager.signOut()
                    uploadQueue.clearAll()
                    store.deleteAllLocalData()
                }
            }
        } message: {
            Text("Başka bir kullanıcıyla karışmaması için oturum sunucuda sonlandırılır, bekleyen yükleme kuyruğu ve bu cihazdaki yerel kayıtlar temizlenir.")
        }
        .alert(
            authManager.isSignedIn ? "Hesap ve tüm kayıtlar silinsin mi?" : "Yerel kayıtlar silinsin mi?",
            isPresented: $showDeleteConfirm
        ) {
            Button("Vazgeç", role: .cancel) {}
            Button("Kalıcı olarak sil", role: .destructive) {
                Task {
                    if authManager.isSignedIn {
                        let ok = await authManager.deleteCloudAccount()
                        if ok {
                            uploadQueue.clearAll()
                            store.deleteAllLocalData()
                        } else {
                            deleteErrorMessage = authManager.statusMessage
                                ?? "Sunucu hesabınız silinemedi. İnternet bağlantınızı kontrol edip tekrar deneyin."
                        }
                    } else {
                        uploadQueue.clearAll()
                        store.deleteAllLocalData()
                    }
                }
            }
        } message: {
            Text(
                authManager.isSignedIn
                    ? "Sunucudaki hesabınız, tüm fotoğraf/videolarınız ve cihazdaki yerel tutanaklar kalıcı olarak silinir. Bu işlem geri alınamaz."
                    : "Cihazdaki tüm yerel tutanaklar silinir. Daha önce bulut hesabıyla senkronizasyon yaptıysanız sunucu verilerini silmek için önce giriş yapın."
            )
        }
        .alert("Silme tamamlanamadı", isPresented: Binding(
            get: { deleteErrorMessage != nil },
            set: { if !$0 { deleteErrorMessage = nil } }
        )) {
            Button("Tamam", role: .cancel) { deleteErrorMessage = nil }
        } message: {
            Text(deleteErrorMessage ?? "")
        }
    }

    private func resumePendingUploadsIfSignedIn() async {
        guard let session = authManager.session, uploadQueue.pendingCount > 0 else { return }
        let transport = ServerMediaTransport(
            accessToken: session.accessToken,
            mediaDirectoryURL: store.mediaDirectoryURL,
            wifiOnly: uploadQueue.wifiOnly
        )
        await uploadQueue.processQueue(using: transport, currentUserId: session.userId) { job, serverDate in
            store.markMediaUploaded(reportId: job.reportId, mediaId: job.mediaId, serverReceivedAt: serverDate)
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
