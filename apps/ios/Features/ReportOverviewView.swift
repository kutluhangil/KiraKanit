import KiraKanitCore
import SwiftUI

public struct ReportOverviewView: View {
    @Bindable var store: KiraKanitStore
    var purchaseManager: PurchaseManager
    var authManager: CloudAuthManager
    var uploadQueue: UploadQueueManager
    var onSelectRoom: (RoomRecord) -> Void
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showPropertyForm = false
    @State private var captureRoomTarget: RoomRecord?
    @State private var detailRoomTarget: RoomRecord?
    @State private var annotateTarget: (roomId: String, media: MediaRecord)?
    @State private var pendingAfterDismiss: PendingTransition?
    @State private var showDamagesAndMeters = false
    @State private var showTurkeyDetails = false
    @State private var showApprovalSheet = false
    @State private var showPaywall = false
    @State private var showAddRoomPrompt = false
    @State private var showDeleteReportConfirm = false
    @State private var customRoomName = ""

    private enum PendingTransition {
        case capture(RoomRecord)
        case annotate(String, MediaRecord)
    }

    public init(
        store: KiraKanitStore,
        purchaseManager: PurchaseManager = PurchaseManager(),
        authManager: CloudAuthManager = CloudAuthManager(),
        uploadQueue: UploadQueueManager = UploadQueueManager(),
        onSelectRoom: @escaping (RoomRecord) -> Void = { _ in }
    ) {
        self.store = store
        self.purchaseManager = purchaseManager
        self.authManager = authManager
        self.uploadQueue = uploadQueue
        self.onSelectRoom = onSelectRoom
    }

    private func openCapture(for room: RoomRecord, in report: InspectionReport) {
        let isDemo = report.id == "demo-kadikoy-giris"
        if !isDemo && !room.isCompleted && !purchaseManager.isFreeRoomCaptureAllowed(currentCompletedRooms: report.completedRoomCount) {
            showPaywall = true
            return
        }
        onSelectRoom(room)
        captureRoomTarget = room
    }

    private func openRoom(for room: RoomRecord, in report: InspectionReport) {
        onSelectRoom(room)
        if room.isCompleted {
            detailRoomTarget = room
        } else {
            openCapture(for: room, in: report)
        }
    }

    public var body: some View {
        ZStack(alignment: .bottomTrailing) {
            KiraKanitTokens.Colors.bg(for: scheme)
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: KiraKanitTokens.Spacing.md) {
                    if let report = store.activeReport {
                        headerRow(report: report)
                        heroCard(report: report)
                        roomsSection(report: report)
                    } else {
                        VStack(spacing: 16) {
                            ContentUnavailableView(
                                "Henüz tutanak yok",
                                systemImage: "doc.text",
                                description: Text("Yeni giriş tutanağı oluşturarak ilk mülkünüzü kaydedin.")
                            )
                            Button {
                                showPropertyForm = true
                            } label: {
                                Text("Yeni giriş tutanağı oluştur")
                                    .font(KiraKanitFont.body(15, weight: .semibold))
                                    .foregroundStyle(KiraKanitTokens.Colors.onPrimary(for: scheme))
                                    .padding(.horizontal, 20)
                                    .frame(minHeight: 48)
                                    .background(KiraKanitTokens.Colors.primary(for: scheme), in: RoundedRectangle(cornerRadius: 14))
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.top, 48)
                    }
                }
                .padding(.horizontal, KiraKanitTokens.Spacing.lg)
                .padding(.top, KiraKanitTokens.Spacing.sm)
                .padding(.bottom, 96)
            }

            if let report = store.activeReport, report.status != .locked {
                Button {
                    if let target = report.rooms.first(where: { !$0.isCompleted }) ?? report.rooms.first {
                        openCapture(for: target, in: report)
                    }
                } label: {
                    Image(systemName: "camera")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(KiraKanitTokens.Colors.onPrimary(for: scheme))
                        .frame(width: 64, height: 64)
                }
                .kiraGlassCircle(tint: KiraKanitTokens.Colors.primary(for: scheme))
                .accessibilityLabel("Oda çek")
                .padding(.trailing, KiraKanitTokens.Spacing.lg)
                .padding(.bottom, KiraKanitTokens.Spacing.md)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPropertyForm) {
            PropertyFormView(store: store)
        }
        .sheet(item: $detailRoomTarget, onDismiss: {
            guard let transition = pendingAfterDismiss, let report = store.activeReport else { return }
            pendingAfterDismiss = nil
            switch transition {
            case .capture(let rm):
                openCapture(for: rm, in: report)
            case .annotate(let rmId, let media):
                annotateTarget = (rmId, media)
            }
        }) { room in
            if let report = store.activeReport {
                RoomDetailView(
                    store: store,
                    reportId: report.id,
                    roomId: room.id,
                    uploadQueue: uploadQueue,
                    onStartCapture: { pendingAfterDismiss = .capture(room) },
                    onAnnotateMedia: { media in pendingAfterDismiss = .annotate(room.id, media) }
                )
            }
        }
        .fullScreenCover(item: $captureRoomTarget, onDismiss: {
            if case .annotate(let rmId, let media) = pendingAfterDismiss {
                pendingAfterDismiss = nil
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
                        pendingAfterDismiss = .annotate(room.id, media)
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
        .sheet(isPresented: $showDamagesAndMeters) {
            NavigationStack {
                DamagesAndMetersView(store: store)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Kapat") { showDamagesAndMeters = false }
                        }
                    }
            }
        }
        .sheet(isPresented: $showApprovalSheet) {
            if let report = store.activeReport {
                ApprovalAndVersionSheet(
                    store: store,
                    report: report,
                    purchaseManager: purchaseManager,
                    authManager: authManager,
                    uploadQueue: uploadQueue
                )
            }
        }
        .sheet(isPresented: $showTurkeyDetails) {
            if let report = store.activeReport {
                TurkeyDetailsEditorSheet(store: store, report: report)
            }
        }
        .sheet(isPresented: $showPaywall) {
            PaywallSheet(purchaseManager: purchaseManager)
        }
        .alert("Özel oda ekle", isPresented: $showAddRoomPrompt) {
            TextField("Oda adı (ör. Kiler)", text: $customRoomName)
            Button("Vazgeç", role: .cancel) { customRoomName = "" }
            Button("Ekle") {
                if let report = store.activeReport {
                    store.addCustomRoom(reportId: report.id, name: customRoomName)
                }
                customRoomName = ""
            }
        }
        .alert("Bu tutanak silinsin mi?", isPresented: $showDeleteReportConfirm) {
            Button("Vazgeç", role: .cancel) {}
            Button("Sil", role: .destructive) {
                if let report = store.activeReport {
                    uploadQueue.removeJobs(forReportId: report.id)
                    store.deleteReport(id: report.id)
                }
            }
        } message: {
            Text("Seçili tutanak ve yalnızca bu tutanağa bağlı cihaz içi fotoğraf/videolar silinir.")
        }
    }

    private func headerRow(report: InspectionReport) -> some View {
        HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text("TUTANAKLARIM")
                    .font(KiraKanitFont.body(13, weight: .semibold, relativeTo: .caption))
                    .tracking(0.4)
                    .foregroundStyle(KiraKanitTokens.Colors.muted(for: scheme))
                Menu {
                    ForEach(store.reports) { item in
                        Button {
                            store.selectReport(id: item.id)
                        } label: {
                            Label(
                                "\(item.propertyLabel) · \(item.kind.labelTR) v\(item.version)",
                                systemImage: item.id == report.id ? "checkmark" : "doc.text"
                            )
                        }
                    }
                    Divider()
                    Button(role: .destructive) {
                        showDeleteReportConfirm = true
                    } label: {
                        Label("Seçili tutanağı sil", systemImage: "trash")
                    }
                } label: {
                    HStack(spacing: 6) {
                        Text(report.propertyLabel)
                            .font(KiraKanitFont.serif(KiraKanitTokens.Typography.pageTitleSize, bold: true, relativeTo: .largeTitle))
                            .foregroundStyle(KiraKanitTokens.Colors.ink(for: scheme))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                        Image(systemName: "chevron.down.circle.fill")
                            .font(.title3)
                            .foregroundStyle(KiraKanitTokens.Colors.primary(for: scheme))
                    }
                }
                .accessibilityLabel("Tutanak seç veya sil")
            }
            Spacer()
            Button {
                showPropertyForm = true
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(KiraKanitTokens.Colors.ink(for: scheme))
                    .frame(width: 44, height: 44)
            }
            .kiraGlassCircle()
            .accessibilityLabel("Yeni mülk ekle")

            Button {
                showApprovalSheet = true
            } label: {
                Image(systemName: "person.2")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(KiraKanitTokens.Colors.ink(for: scheme))
                    .frame(width: 44, height: 44)
            }
            .kiraGlassCircle()
            .accessibilityLabel("Karşı tarafa gönder")
        }
    }

    private func heroCard(report: InspectionReport) -> some View {
        VStack(alignment: .leading, spacing: KiraKanitTokens.Spacing.sm) {
            Text("\(IntegrityEngine.turkishUppercased(report.propertyLabel)) · \(IntegrityEngine.turkishUppercased(report.kind.labelTR))")
                .font(KiraKanitFont.body(12.5, weight: .semibold, relativeTo: .caption))
                .tracking(0.4)
                .foregroundStyle(KiraKanitTokens.Colors.muted(for: scheme))

            Text("\(report.completedRoomCount)/\(report.totalRoomCount) alan çekildi")
                .font(KiraKanitFont.serif(KiraKanitTokens.Typography.heroTitleSize, bold: false, relativeTo: .title))
                .foregroundStyle(KiraKanitTokens.Colors.ink(for: scheme))
                .contentTransition(.numericText())

            FlowPillLayout(spacing: 6) {
                ForEach(report.rooms) { room in
                    Button {
                        openRoom(for: room, in: report)
                    } label: {
                        Text(room.name)
                            .font(KiraKanitFont.body(KiraKanitTokens.Typography.chipSize, weight: .semibold, relativeTo: .footnote))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .foregroundStyle(
                                room.isCompleted
                                    ? KiraKanitTokens.Colors.onPrimary(for: scheme)
                                    : KiraKanitTokens.Colors.primary(for: scheme)
                            )
                            .background(
                                room.isCompleted
                                    ? KiraKanitTokens.Colors.primary(for: scheme)
                                    : Color.clear,
                                in: RoundedRectangle(cornerRadius: KiraKanitTokens.Radius.pill)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: KiraKanitTokens.Radius.pill)
                                    .stroke(KiraKanitTokens.Colors.primary(for: scheme), lineWidth: 1.5)
                            )
                    }
                    .buttonStyle(.plain)
                    .frame(minHeight: 44)
                    .accessibilityLabel(room.name)
                    .accessibilityValue(room.isCompleted ? "Tamamlandı, \(room.photoCount) medya" : "Henüz çekilmedi")
                }
            }

            HStack(spacing: 8) {
                Circle()
                    .fill(statusDotColor(for: report.status))
                    .frame(width: 8, height: 8)
                Text(statusLineText(for: report.status))
                    .font(KiraKanitFont.body(13, weight: .medium, relativeTo: .footnote))
                    .foregroundStyle(statusTextColor(for: report.status))
            }
            .padding(.top, 2)
        }
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            KiraKanitTokens.Colors.surface(for: scheme),
            in: RoundedRectangle(cornerRadius: KiraKanitTokens.Radius.hero)
        )
        .shadow(color: KiraKanitTokens.Colors.ink(for: scheme).opacity(0.06), radius: 14, y: 8)
        .animation(kiraAnimation(reduceMotion), value: report.completedRoomCount)
    }

    private func roomsSection(report: InspectionReport) -> some View {
        VStack(alignment: .leading, spacing: KiraKanitTokens.Spacing.sm) {
            ViewThatFits(in: .horizontal) {
                HStack {
                    Text("Odalar")
                        .font(KiraKanitFont.body(KiraKanitTokens.Typography.sectionTitleSize, weight: .bold, relativeTo: .title3))
                        .foregroundStyle(KiraKanitTokens.Colors.ink(for: scheme))
                    Spacer()
                    roomsActionButtons(report: report)
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text("Odalar")
                        .font(KiraKanitFont.body(KiraKanitTokens.Typography.sectionTitleSize, weight: .bold, relativeTo: .title3))
                        .foregroundStyle(KiraKanitTokens.Colors.ink(for: scheme))
                    roomsActionButtons(report: report)
                }
            }

            VStack(spacing: 0) {
                ForEach(Array(report.rooms.enumerated()), id: \.element.id) { idx, room in
                    Button {
                        openRoom(for: room, in: report)
                    } label: {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(room.name)
                                    .font(KiraKanitFont.body(KiraKanitTokens.Typography.cardTitleSize, weight: .semibold, relativeTo: .body))
                                    .foregroundStyle(KiraKanitTokens.Colors.ink(for: scheme))
                                Text(roomSubtitle(room))
                                    .font(KiraKanitFont.body(KiraKanitTokens.Typography.captionSize, weight: .regular, relativeTo: .caption))
                                    .foregroundStyle(KiraKanitTokens.Colors.muted(for: scheme))
                            }
                            Spacer()
                            Text(roomStatusBadge(room))
                                .font(KiraKanitFont.body(15, weight: .semibold, relativeTo: .callout))
                                .foregroundStyle(
                                    room.isCompleted && room.noteCount == 0
                                        ? KiraKanitTokens.Colors.ink(for: scheme)
                                        : KiraKanitTokens.Colors.pendingText(for: scheme)
                                )
                        }
                        .padding(.vertical, 12)
                        .frame(minHeight: 60)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    if idx < report.rooms.count - 1 {
                        Divider()
                            .overlay(KiraKanitTokens.Colors.divider(for: scheme))
                    }
                }
            }
            .padding(.horizontal, KiraKanitTokens.Spacing.md)
            .background(
                KiraKanitTokens.Colors.surface(for: scheme),
                in: RoundedRectangle(cornerRadius: KiraKanitTokens.Radius.card)
            )
        }
    }

    private func roomsActionButtons(report: InspectionReport) -> some View {
        HStack(spacing: 12) {
            Button {
                showTurkeyDetails = true
            } label: {
                Label("Teslim", systemImage: "key.fill")
                    .font(KiraKanitFont.body(13, weight: .semibold))
                    .foregroundStyle(KiraKanitTokens.Colors.primary(for: scheme))
            }
            Button {
                showDamagesAndMeters = true
            } label: {
                Label("Hasar & Sayaç", systemImage: "gauge.with.needle")
                    .font(KiraKanitFont.body(13, weight: .semibold))
                    .foregroundStyle(KiraKanitTokens.Colors.pendingText(for: scheme))
            }
            if report.status != .locked {
                Button {
                    showAddRoomPrompt = true
                } label: {
                    Label("Oda ekle", systemImage: "plus")
                        .font(KiraKanitFont.body(13, weight: .semibold))
                        .foregroundStyle(KiraKanitTokens.Colors.primary(for: scheme))
                }
            }
        }
    }

    private func roomSubtitle(_ room: RoomRecord) -> String {
        if room.isMetersArea && !room.isCompleted {
            return "Elektrik, su, doğalgaz"
        }
        if !room.isCompleted {
            return "Henüz çekilmedi"
        }
        if room.noteCount > 0 {
            return "\(room.photoCount) medya · \(room.noteCount) hasar notu"
        }
        return "\(room.photoCount) medya"
    }

    private func roomStatusBadge(_ room: RoomRecord) -> String {
        if !room.isCompleted { return "Eksik" }
        if room.noteCount > 0 { return "\(room.noteCount) not" }
        return "Tamam"
    }

    private func statusDotColor(for status: ReportStatus) -> Color {
        switch status {
        case .approved, .locked:
            return KiraKanitTokens.Colors.primary(for: scheme)
        default:
            return KiraKanitTokens.Colors.pendingDot(for: scheme)
        }
    }

    private func statusTextColor(for status: ReportStatus) -> Color {
        switch status {
        case .approved, .locked:
            return KiraKanitTokens.Colors.primary(for: scheme)
        default:
            return KiraKanitTokens.Colors.pendingText(for: scheme)
        }
    }

    private func statusLineText(for status: ReportStatus) -> String {
        switch status {
        case .sent: return "Karşı tarafın onayı bekleniyor"
        case .approved, .locked: return "İki taraf onayladı · Kilitli"
        case .disputed: return "İtiraz notu eklendi"
        case .draft: return "Taslak · Çekim sürüyor"
        }
    }
}

public struct FlowPillLayout: Layout {
    var spacing: CGFloat = 6

    public func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? 320
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0

        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x + size.width > maxWidth, x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: maxWidth, height: y + rowHeight)
    }

    public func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0

        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX, x > bounds.minX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}
