import KiraKanitCore
import SwiftUI

/// The long-lived objects every screen shares.
@MainActor
struct AppServices {
    let store: KiraKanitStore
    let purchases: PurchaseManager
    let auth: CloudAuthManager
    let uploads: UploadQueueManager

    func processUploads() async {
        guard let session = auth.session, uploads.pendingCount > 0 else { return }
        let transport = ServerMediaTransport(
            accessToken: session.accessToken,
            mediaDirectoryURL: store.mediaDirectoryURL,
            wifiOnly: uploads.wifiOnly
        )
        await uploads.processQueue(using: transport, currentUserId: session.userId) { job, serverDate in
            store.markMediaUploaded(reportId: job.reportId, mediaId: job.mediaId, serverReceivedAt: serverDate)
        }
    }
}

/// Decides which sheet is on screen. One presenter for the whole app means two sheets never compete.
@MainActor
@Observable
final class RoomFlow {
    enum Sheet: Identifiable {
        case newReport, settings, handover, meters, faceToFace, share, pdf, paywall
        case detail(RoomRecord)
        case annotate(roomId: String, MediaRecord)

        var id: String {
            switch self {
            case .detail(let room): "detail-\(room.id)"
            case .annotate(_, let media): "annotate-\(media.id)"
            default: String(describing: self)
            }
        }
    }

    enum Step {
        case capture(RoomRecord)
        case sheet(Sheet)
    }

    var sheet: Sheet?
    var capture: RoomRecord?
    var asksRoomName = false
    var confirmsReportDeletion = false
    /// Runs once the current screen has closed.
    var next: Step?

    private let services: AppServices

    init(services: AppServices) {
        self.services = services
    }

    func open(_ room: RoomRecord) {
        services.store.selectedRoomId = room.id
        if room.isCompleted {
            sheet = .detail(room)
        } else if room.isMetersArea {
            sheet = .meters
        } else {
            startCapture(room)
        }
    }

    func startCapture(_ room: RoomRecord) {
        guard let report = services.store.activeReport, report.status != .locked else { return }
        services.store.selectedRoomId = room.id
        let isFree = services.purchases.isFreeRoomCaptureAllowed(currentCompletedRooms: report.completedRoomCount)
        if report.isDemo || room.isCompleted || isFree {
            capture = room
        } else {
            sheet = .paywall
        }
    }

    func runNext() {
        guard let step = next else { return }
        next = nil
        switch step {
        case .capture(let room): startCapture(room)
        case .sheet(let value): sheet = value
        }
    }
}

struct RoomFlowPresenter: ViewModifier {
    let services: AppServices
    @Bindable var flow: RoomFlow

    func body(content: Content) -> some View {
        content
            .sheet(item: $flow.sheet, onDismiss: flow.runNext) { sheet in
                screen(for: sheet)
            }
            .fullScreenCover(item: $flow.capture, onDismiss: flow.runNext) { room in
                if let report = services.store.activeReport {
                    GuidedCaptureView(services: services, flow: flow, reportId: report.id, roomId: room.id)
                }
            }
    }

    @ViewBuilder
    private func screen(for sheet: RoomFlow.Sheet) -> some View {
        let store = services.store
        switch sheet {
        case .newReport:
            PropertyFormView(store: store)
        case .settings:
            SettingsSheet(services: services)
        case .meters:
            DamagesAndMetersView(services: services, flow: flow)
        case .paywall:
            PaywallSheet(purchaseManager: services.purchases)
        case .detail(let room):
            if let report = store.activeReport {
                RoomDetailView(services: services, flow: flow, reportId: report.id, roomId: room.id)
            }
        case .annotate(let roomId, let media):
            if let report = store.activeReport {
                DamageAnnotationView(store: store, reportId: report.id, roomId: roomId, media: media)
            }
        case .handover:
            if let report = store.activeReport { TurkeyDetailsEditorSheet(store: store, report: report) }
        case .faceToFace:
            if let report = store.activeReport { FaceToFaceSheet(store: store, report: report) }
        case .share:
            if let report = store.activeReport { ShareLinkSheet(services: services, reportId: report.id) }
        case .pdf:
            if let report = store.activeReport { PdfPreviewSheet(store: store, report: report) }
        }
    }
}
