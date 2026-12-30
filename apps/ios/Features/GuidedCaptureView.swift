import KiraKanitCore
import PhotosUI
import SwiftUI

public struct GuidedCaptureView: View {
    @Bindable var store: KiraKanitStore
    let reportId: String
    let roomId: String
    var uploadQueue: UploadQueueManager?
    var authManager: CloudAuthManager?
    var onAnnotateLastPhoto: ((MediaRecord) -> Void)?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var currentStepIndex = 0
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var tabletopMode = false
    @State private var captureFeedbackTrigger = 0
    @State private var lastCaptured: MediaRecord?
    @State private var activeCameraMode: CameraCaptureMediaType?
    @State private var locationProvider = LocationDistrictProvider()
    @State private var showGhostOverlay = true

    private let steps = CaptureStep.standardSteps

    public init(
        store: KiraKanitStore,
        reportId: String,
        roomId: String,
        uploadQueue: UploadQueueManager? = nil,
        authManager: CloudAuthManager? = nil,
        onAnnotateLastPhoto: ((MediaRecord) -> Void)? = nil
    ) {
        self.store = store
        self.reportId = reportId
        self.roomId = roomId
        self.uploadQueue = uploadQueue
        self.authManager = authManager
        self.onAnnotateLastPhoto = onAnnotateLastPhoto
    }

    private var room: RoomRecord? {
        store.reports.first(where: { $0.id == reportId })?.rooms.first(where: { $0.id == roomId })
    }

    private var currentStep: CaptureStep {
        steps[min(max(currentStepIndex, 0), steps.count - 1)]
    }

    public var body: some View {
        NavigationStack {
            GeometryReader { geo in
                let useTabletop = tabletopMode || (horizontalSizeClass == .regular && geo.size.height > 700)
                if useTabletop {
                    VStack(spacing: 0) {
                        viewfinderPane
                            .frame(height: geo.size.height * 0.52)
                        tabletopControlsPane
                            .frame(maxHeight: .infinity)
                    }
                } else {
                    ZStack {
                        viewfinderPane.ignoresSafeArea()
                        VStack {
                            Spacer()
                            bottomOverlayBar
                        }
                    }
                }
            }
            .background(Color.black.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Kapat") { dismiss() }
                        .foregroundStyle(.white)
                }
                ToolbarItem(placement: .principal) {
                    stepChip
                }
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 12) {
                        if ghostImage != nil {
                            Button {
                                showGhostOverlay.toggle()
                            } label: {
                                Image(systemName: showGhostOverlay ? "square.on.square.fill" : "square.on.square")
                                    .foregroundStyle(.white)
                            }
                            .accessibilityLabel("Giriş hayalet kılavuzu")
                        }
                        Button {
                            tabletopMode.toggle()
                        } label: {
                            Image(systemName: tabletopMode ? "rectangle.inset.filled" : "rectangle.split.1x2")
                                .foregroundStyle(.white)
                        }
                        .accessibilityLabel("Masa duruşu")
                    }
                }
            }
            .toolbarBackground(.hidden, for: .navigationBar)
            .sensoryFeedback(.impact(flexibility: .soft), trigger: captureFeedbackTrigger)
            .onChange(of: selectedPhotoItem) { _, newItem in
                guard let newItem else { return }
                Task {
                    if let data = try? await newItem.loadTransferable(type: Data.self) {
                        recordPhoto(rawBytes: data, kind: "photo")
                    }
                    selectedPhotoItem = nil
                }
            }
            .fullScreenCover(isPresented: Binding(
                get: { activeCameraMode != nil },
                set: { if !$0 { activeCameraMode = nil } }
            )) {
                if let mode = activeCameraMode {
                    CameraPickerView(
                        mediaType: mode,
                        onCaptured: { bytes, kind in
                            recordPhoto(rawBytes: bytes, kind: kind)
                            activeCameraMode = nil
                        },
                        onCancel: { activeCameraMode = nil }
                    )
                    .ignoresSafeArea()
                }
            }
            .onAppear {
                locationProvider.requestDistrictIfPermitted()
            }
        }
    }

    private var stepChip: some View {
        Text("\(room?.name ?? "Oda") · \(currentStepIndex + 1)/\(steps.count) · \(currentStep.titleTR)")
            .font(KiraKanitFont.body(13, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .kiraGlassCapsule()
    }

    private var ghostImage: UIImage? {
        guard let roomName = room?.name,
              let data = store.ghostOverlayData(forMoveOutReportId: reportId, roomName: roomName, stepKey: currentStep.key)
        else { return nil }
        return UIImage(data: data)
    }

    private var viewfinderPane: some View {
        ZStack {
            if LiveCameraPreviewView.isLiveCameraSupported {
                LiveCameraPreviewView()
            } else {
                LinearGradient(
                    colors: [Color(red: 0.06, green: 0.10, blue: 0.18), Color(red: 0.11, green: 0.16, blue: 0.25)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }

            // 30% ghost overlay from move-in photo on move-out capture so angles match exactly
            if showGhostOverlay, let ghost = ghostImage {
                Image(uiImage: ghost)
                    .resizable()
                    .scaledToFill()
                    .opacity(0.30)
                    .allowsHitTesting(false)
            }

            // Framing guide silhouette
            RoundedRectangle(cornerRadius: 24)
                .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [10, 8]))
                .foregroundStyle(.white.opacity(0.55))
                .padding(28)

            VStack(spacing: 10) {
                Image(systemName: stepIcon(for: currentStep.key))
                    .font(.system(size: 40, weight: .light))
                    .foregroundStyle(.white.opacity(0.85))
                Text(currentStep.titleTR)
                    .font(KiraKanitFont.serif(24, bold: false))
                    .foregroundStyle(.white)
                Text(currentStep.guidanceTR)
                    .font(KiraKanitFont.body(13))
                    .foregroundStyle(.white.opacity(0.85))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 36)
                if showGhostOverlay && ghostImage != nil {
                    Text("Giriş açısı hayalet kılavuzu açık (%30)")
                        .font(KiraKanitFont.body(11.5, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(.black.opacity(0.45), in: Capsule())
                }
            }
        }
    }

    private var bottomOverlayBar: some View {
        VStack(spacing: 14) {
            capturedStrip
            HStack(spacing: 24) {
                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    VStack(spacing: 4) {
                        Image(systemName: "photo.on.rectangle")
                            .font(.title3)
                        Text("Arşiv")
                            .font(KiraKanitFont.body(11, weight: .medium))
                    }
                    .foregroundStyle(.white)
                    .frame(width: 60, height: 52)
                }

                Button {
                    triggerCapture(mode: .photo)
                } label: {
                    ZStack {
                        Circle()
                            .stroke(.white, lineWidth: 4)
                            .frame(width: 72, height: 72)
                        Circle()
                            .fill(.white)
                            .frame(width: 58, height: 58)
                    }
                }
                .accessibilityLabel("Fotoğraf çek")

                Button {
                    triggerCapture(mode: .video)
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: "video")
                            .font(.title3)
                        Text("Video")
                            .font(KiraKanitFont.body(11, weight: .medium))
                    }
                    .foregroundStyle(.white)
                    .frame(width: 52, height: 52)
                }
                .accessibilityLabel("Video çek (en fazla 60 saniye)")

                Button {
                    if let target = lastCaptured ?? room?.media.last {
                        onAnnotateLastPhoto?(target)
                    }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: "exclamationmark.circle")
                            .font(.title3)
                        Text("Hasar")
                            .font(KiraKanitFont.body(11, weight: .medium))
                    }
                    .foregroundStyle(.white)
                    .frame(width: 60, height: 52)
                }
                .disabled((lastCaptured ?? room?.media.last) == nil)
            }
            .padding(.bottom, 20)
        }
        .padding(.top, 12)
        .background(.black.opacity(0.65))
    }

    private var tabletopControlsPane: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Adımlar · \(room?.name ?? "")")
                .font(KiraKanitFont.body(14, weight: .semibold))
                .foregroundStyle(KiraKanitTokens.Colors.muted(for: scheme))
                .padding(.horizontal, 20)
                .padding(.top, 14)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Array(steps.enumerated()), id: \.element.id) { idx, step in
                        let captured = room?.media.contains(where: { $0.stepKey == step.key }) ?? false
                        Button {
                            currentStepIndex = idx
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: captured ? "checkmark.circle.fill" : "circle")
                                Text(step.titleTR)
                            }
                            .font(KiraKanitFont.body(13, weight: .semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(
                                idx == currentStepIndex
                                    ? KiraKanitTokens.Colors.primary(for: scheme)
                                    : KiraKanitTokens.Colors.surfaceSubtle(for: scheme),
                                in: Capsule()
                            )
                            .foregroundStyle(
                                idx == currentStepIndex
                                    ? .white
                                    : KiraKanitTokens.Colors.ink(for: scheme)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 20)
            }

            capturedStrip
                .padding(.horizontal, 20)

            HStack(spacing: 12) {
                Button {
                    triggerCapture(mode: .photo)
                } label: {
                    Label("Bu adımı çek", systemImage: "camera.fill")
                        .font(KiraKanitFont.body(15, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(KiraKanitTokens.Colors.primary(for: scheme), in: RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)

                if let target = lastCaptured ?? room?.media.last {
                    Button {
                        onAnnotateLastPhoto?(target)
                    } label: {
                        Label("Hasar ekle", systemImage: "scope")
                            .font(KiraKanitFont.body(15, weight: .semibold))
                            .foregroundStyle(KiraKanitTokens.Colors.pendingText(for: scheme))
                            .padding(.horizontal, 16)
                            .frame(minHeight: 48)
                            .background(KiraKanitTokens.Colors.surfaceSubtle(for: scheme), in: RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
            Spacer()
        }
        .background(KiraKanitTokens.Colors.surface(for: scheme))
    }

    private var capturedStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(room?.media ?? []) { media in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(stepTitle(for: media.stepKey))
                            .font(KiraKanitFont.body(11, weight: .semibold))
                            .foregroundStyle(.white)
                        Text("#\(String(media.sha256.prefix(8)))")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.75))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(Color(red: 0.11, green: 0.23, blue: 0.43), in: RoundedRectangle(cornerRadius: 10))
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private func triggerCapture(mode: CameraCaptureMediaType) {
        if CameraPickerView.isCameraAvailable {
            activeCameraMode = mode
        } else {
            // Simulator fallback (no camera hardware): record deterministic original bytes
            let bytes = PdfReportGenerator.makeSyntheticJpeg(
                width: 800,
                height: 600,
                seed: Int.random(in: 1...9999),
                quality: 0.78
            )
            recordPhoto(rawBytes: bytes, kind: mode == .video ? "video" : "photo")
        }
    }

    private func recordPhoto(rawBytes: Data, kind: String = "photo") {
        if let saved = store.addCapturedMedia(
            reportId: reportId,
            roomId: roomId,
            stepKey: currentStep.key,
            kind: kind,
            rawBytes: rawBytes
        ) {
            lastCaptured = saved
            captureFeedbackTrigger += 1
            if let district = locationProvider.cityDistrictSummary,
               !district.isEmpty,
               let rIdx = store.reports.firstIndex(where: { $0.id == reportId }),
               store.reports[rIdx].city.isEmpty {
                store.reports[rIdx].city = district
                store.save()
            }
            if let queue = uploadQueue {
                queue.enqueue(reportId: reportId, media: saved)
                if let session = authManager?.session {
                    let transport = ServerMediaTransport(
                        accessToken: session.accessToken,
                        mediaDirectoryURL: store.mediaDirectoryURL
                    )
                    Task {
                        await queue.processQueue(using: transport) { job, serverDate in
                            store.markMediaUploaded(reportId: job.reportId, mediaId: job.mediaId, serverReceivedAt: serverDate)
                        }
                    }
                }
            }
            if currentStepIndex < steps.count - 1 {
                currentStepIndex += 1
            }
        }
    }

    private func stepTitle(for key: String) -> String {
        steps.first(where: { $0.key == key })?.titleTR ?? key
    }

    private func stepIcon(for key: String) -> String {
        switch key {
        case "wide": return "viewfinder"
        case "walls": return "square.split.2x1"
        case "floor": return "square.grid.3x3"
        case "ceiling": return "lightbulb"
        case "doors_windows": return "door.left.hand.open"
        default: return "washer"
        }
    }
}
