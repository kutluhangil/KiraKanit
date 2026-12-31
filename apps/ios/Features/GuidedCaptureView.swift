import KiraKanitCore
import PhotosUI
import SwiftUI

struct GuidedCaptureView: View {
    let services: AppServices
    let flow: RoomFlow
    let reportId: String
    let roomId: String

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var camera = CameraController()
    @State private var stepIndex = 0
    @State private var ghost: UIImage?
    @State private var showsGhost = true
    @State private var picked: PhotosPickerItem?
    @State private var recordsVideo = false
    @State private var isTakingPhoto = false
    @State private var flash = false
    @State private var savedCount = 0
    @State private var errorMessage: String?

    private let steps = CaptureStep.standardSteps
    private var store: KiraKanitStore { services.store }
    private var report: InspectionReport? { store.reports.first { $0.id == reportId } }
    private var room: RoomRecord? { report?.rooms.first { $0.id == roomId } }
    private var step: CaptureStep { steps[stepIndex] }

    var body: some View {
        GeometryReader { geo in
            let isWide = geo.size.width > geo.size.height
            let layout = isWide ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))
            layout {
                viewfinder
                controls
                    .frame(maxWidth: isWide ? 360 : .infinity)
                    .fixedSize(horizontal: false, vertical: !isWide)
            }
        }
        .background(KK.bg.ignoresSafeArea())
        .foregroundStyle(KK.ink)
        .sensoryFeedback(.impact(weight: .medium), trigger: savedCount)
        .task(id: scenePhase) {
            if scenePhase == .active { await camera.start() } else { camera.stop() }
        }
        .task(id: stepIndex) { ghost = await loadGhost() }
        .onDisappear { camera.stop() }
        .onChange(of: picked) { _, item in
            guard let item else { return }
            Task { await importPhoto(item) }
        }
        .fullScreenCover(isPresented: $recordsVideo, onDismiss: { Task { await camera.start() } }) {
            VideoRecorder { url in
                recordsVideo = false
                if let url { finish(store.addCapturedVideoFile(reportId: reportId, roomId: roomId, stepKey: step.key, sourceURL: url)) }
            }
            .ignoresSafeArea()
        }
        .alert(L.errorTitle, isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            Button(L.actionOk, role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    // MARK: Viewfinder

    private var viewfinder: some View {
        ZStack {
            KiraKanitTokens.Model.ink
            if camera.isReady {
                CameraPreview(controller: camera)
            } else if !camera.isDenied, let room {
                SamplePhoto(room: room, media: MediaRecord(roomId: room.id, stepKey: step.key, sha256: ""))
            }
            if showsGhost, let ghost {
                Color.clear
                    .overlay { Image(uiImage: ghost).resizable().scaledToFill() }
                    .clipped()
                    .opacity(0.3)
                    .allowsHitTesting(false)
            }
            FrameCorners()
                .stroke(.white, style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
                .padding(26)
                .allowsHitTesting(false)
            if camera.isDenied { deniedNotice }
            Color.white.opacity(flash ? 0.85 : 0).allowsHitTesting(false)
        }
        .clipShape(.rect(bottomLeadingRadius: KiraKanitTokens.Radius.card, bottomTrailingRadius: KiraKanitTokens.Radius.card))
        .ignoresSafeArea(edges: .top)
        .overlay(alignment: .top) {
            HStack {
                RoundIconButton(systemImage: "xmark", label: L.actionClose) { dismiss() }
                Spacer()
                if ghost != nil {
                    RoundIconButton(
                        systemImage: showsGhost ? "square.on.square.fill" : "square.on.square",
                        label: showsGhost ? L.ghostHide : L.ghostShow
                    ) { showsGhost.toggle() }
                }
            }
            .padding(KiraKanitTokens.Spacing.md)
        }
    }

    private var deniedNotice: some View {
        VStack(spacing: KiraKanitTokens.Spacing.sm) {
            Text(L.cameraDeniedTitle).font(KiraFont.title)
            Text(L.cameraDeniedMessage).font(KiraFont.body).multilineTextAlignment(.center)
            Button(L.actionOpenSettings) {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
            .buttonStyle(.maket(.ink))
        }
        .maketCard()
        .padding(KiraKanitTokens.Spacing.xl)
    }

    // MARK: Controls

    private var controls: some View {
        VStack(spacing: KiraKanitTokens.Spacing.md) {
            VStack(spacing: 4) {
                Text(L.captureStep(RoomLabel.text(room?.name ?? ""), stepIndex + 1, steps.count))
                    .font(KiraFont.caption)
                    .foregroundStyle(KK.onBgMuted)
                Text(step.title).font(KiraFont.title).contentTransition(.opacity)
                Text(step.guidance)
                    .font(KiraFont.callout)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            stepBar
            HStack {
                PhotosPicker(selection: $picked, matching: .images) { SideLabel(title: L.captureLibrary, systemImage: "photo.on.rectangle") }
                Spacer()
                shutter
                Spacer()
                Button {
                    if VideoRecorder.isAvailable {
                        camera.stop()
                        recordsVideo = true
                    } else {
                        errorMessage = L.errorNoCamera
                    }
                } label: { SideLabel(title: L.captureVideo, systemImage: "video.fill") }
            }
            .buttonStyle(PressableStyle())
            if let last = room?.media.last(where: { $0.kind != "video" }) {
                Button {
                    flow.next = .sheet(.annotate(roomId: roomId, last))
                    dismiss()
                } label: {
                    Label(L.actionMarkDamage, systemImage: "scope")
                }
                .buttonStyle(.maket(.quiet))
            }
        }
        .padding(KiraKanitTokens.Spacing.lg)
        .animation(.kira(reduceMotion: reduceMotion), value: stepIndex)
    }

    private var stepBar: some View {
        HStack(spacing: 6) {
            ForEach(Array(steps.enumerated()), id: \.element.id) { index, item in
                let isDone = room?.media.contains { $0.stepKey == item.key } ?? false
                Button { stepIndex = index } label: {
                    RoundedRectangle(cornerRadius: 5)
                        .fill(isDone ? KK.primary : KK.surface)
                        .overlay { RoundedRectangle(cornerRadius: 5).stroke(index == stepIndex ? KK.action : .clear, lineWidth: 3) }
                        .frame(height: 14)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(item.title)
                .accessibilityValue(isDone ? L.badgeDone : L.badgeMissing)
                .accessibilityAddTraits(index == stepIndex ? .isSelected : [])
            }
        }
    }

    private var shutter: some View {
        Button { Task { await takePhoto() } } label: {
            Circle()
                .fill(KK.action)
                .frame(width: 68, height: 68)
                .padding(7)
                .background(KK.surface, in: .circle)
        }
        .disabled(isTakingPhoto || camera.isDenied)
        .accessibilityLabel(L.captureShutter)
    }

    // MARK: Saving

    private func takePhoto() async {
        isTakingPhoto = true
        defer { isTakingPhoto = false }
        var bytes = camera.isReady ? await camera.takePhoto() : nil
        #if targetEnvironment(simulator)
        bytes = bytes ?? simulatedPhoto()
        #endif
        guard let bytes else {
            errorMessage = camera.hasCamera ? L.errorPhotoTake : L.errorNoCamera
            return
        }
        if !reduceMotion {
            flash = true
            withAnimation(.easeOut(duration: 0.35)) { flash = false }
        }
        finish(store.addCapturedMedia(reportId: reportId, roomId: roomId, stepKey: step.key, rawBytes: bytes))
    }

    #if targetEnvironment(simulator)
    private func simulatedPhoto() -> Data? {
        guard let room else { return nil }
        return SamplePhoto.jpeg(room: room, stepKey: step.key)
    }
    #endif

    private func importPhoto(_ item: PhotosPickerItem) async {
        defer { picked = nil }
        guard let bytes = try? await item.loadTransferable(type: Data.self) else {
            errorMessage = L.errorPhotoLoad
            return
        }
        finish(store.addCapturedMedia(reportId: reportId, roomId: roomId, stepKey: step.key, rawBytes: bytes))
    }

    private func finish(_ saved: MediaRecord?) {
        guard let saved else {
            errorMessage = L.errorPhotoSave
            return
        }
        savedCount += 1
        if report?.isDemo == false {
            services.uploads.enqueue(reportId: reportId, media: saved, ownerUserId: services.auth.session?.userId)
            Task { await services.processUploads() }
        }
        if stepIndex < steps.count - 1 { stepIndex += 1 }
    }

    /// On move-out, the move-in photo of the same step lies over the viewfinder to match the angle.
    private func loadGhost() async -> UIImage? {
        guard let report, report.kind == .moveOut, let room,
              let source = store.pairedMoveInReport(for: report)?.rooms.first(where: { $0.name == room.name }),
              let media = source.media.first(where: { $0.stepKey == step.key }),
              let url = store.mediaFileURL(filename: media.localFilename)
        else { return nil }
        return await MediaThumbnailCache.shared.loadThumbnail(fileURL: url, maxPixelSize: 1000)
    }
}

private struct SideLabel: View {
    let title: String
    let systemImage: String

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: systemImage).font(.system(size: 20, weight: .semibold))
            Text(title).font(KiraFont.micro)
        }
        .foregroundStyle(KK.ink)
        .frame(width: 84, height: 60)
        .contentShape(.rect)
    }
}

private struct FrameCorners: Shape {
    func path(in rect: CGRect) -> Path {
        let arm = min(rect.width, rect.height) * 0.12
        var path = Path()
        for (x, y, dx, dy) in [(rect.minX, rect.minY, 1.0, 1.0), (rect.maxX, rect.minY, -1, 1), (rect.maxX, rect.maxY, -1, -1), (rect.minX, rect.maxY, 1, -1)] {
            path.move(to: CGPoint(x: x + arm * dx, y: y))
            path.addLine(to: CGPoint(x: x, y: y))
            path.addLine(to: CGPoint(x: x, y: y + arm * dy))
        }
        return path
    }
}
