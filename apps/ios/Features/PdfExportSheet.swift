import KiraKanitCore
import PDFKit
import SwiftUI

public enum ReportPdfBuilder {
    @MainActor
    public static func buildPdf(for report: InspectionReport, store: KiraKanitStore) -> (filename: String, data: Data) {
        let request = makeBuildRequest(for: report, mediaDir: store.mediaDirectoryURL)
        return executeBuild(request: request)
    }

    public static func buildPdfAsync(for report: InspectionReport, mediaDir: URL) async -> (filename: String, data: Data) {
        let request = makeBuildRequest(for: report, mediaDir: mediaDir)
        return await Task.detached(priority: .userInitiated) {
            executeBuild(request: request)
        }.value
    }

    private struct BuildRequest: Sendable {
        let filename: String
        let input: PdfReportInput
    }

    private static func makeBuildRequest(for report: InspectionReport, mediaDir: URL) -> BuildRequest {
        let isoDateFormatter = DateFormatter()
        isoDateFormatter.locale = Locale(identifier: "en_US_POSIX")
        isoDateFormatter.dateFormat = "yyyy-MM-dd"
        let dateIso = isoDateFormatter.string(from: report.createdAt)

        let displayDateFormatter = DateFormatter()
        displayDateFormatter.locale = Locale(identifier: "tr_TR")
        displayDateFormatter.dateStyle = .long
        let dateDisplay = displayDateFormatter.string(from: report.createdAt)

        let photoTimeFormatter = DateFormatter()
        photoTimeFormatter.locale = Locale(identifier: "tr_TR")
        photoTimeFormatter.dateStyle = .short
        photoTimeFormatter.timeStyle = .short

        let filename = IntegrityEngine.buildPdfFilename(
            city: report.city,
            dateIso: dateIso,
            kind: report.kind,
            version: report.version
        )

        var photoInputs: [PdfReportPhotoInput] = []
        for room in report.rooms {
            for media in room.media {
                let isVideo = media.kind == "video"
                let bytes: Data
                if isVideo {
                    bytes = Data()
                } else if !media.localFilename.isEmpty,
                          let loaded = try? Data(contentsOf: mediaDir.appendingPathComponent(media.localFilename)) {
                    bytes = loaded
                } else if report.id == "demo-kadikoy-giris" {
                    bytes = PdfReportGenerator.makeSyntheticJpeg(
                        width: 400,
                        height: 300,
                        seed: abs(media.id.hashValue % 999) + 1,
                        quality: 0.65
                    )
                } else {
                    bytes = Data()
                }
                let stepLabel = CaptureStep.standardSteps.first(where: { $0.key == media.stepKey })?.titleTR ?? media.stepKey
                let matchingDamages = room.damages.filter { $0.mediaId == media.id }
                let notes = matchingDamages.map { $0.existedAtMoveIn ? "\($0.note) (Girişte vardı)" : $0.note }
                let circles = matchingDamages.map(\.circle)
                let capturedDisplay = photoTimeFormatter.string(from: media.capturedAtDevice)
                photoInputs.append(
                    PdfReportPhotoInput(
                        roomName: room.name,
                        stepLabel: stepLabel,
                        capturedAtDisplay: capturedDisplay,
                        sha256Prefix: String(media.sha256.prefix(16)),
                        jpegData: bytes,
                        isVideo: isVideo,
                        damageNotes: notes,
                        damageCircles: circles
                    )
                )
            }
        }

        let approvalSummary: String
        if let last = report.approvals.last {
            approvalSummary = "\(last.partyName) (\(last.verifiedEmail), IP \(last.ipPrefix)) · \(last.decision == "approved" ? "Onaylandı" : "İtiraz var")"
        } else {
            approvalSummary = report.status.labelTR
        }

        var maxDriftSeconds = 0
        for room in report.rooms {
            for media in room.media {
                if let srv = media.receivedAtServer {
                    let drift = IntegrityEngine.evaluateClockDrift(
                        deviceEpochSeconds: Int(media.capturedAtDevice.timeIntervalSince1970),
                        serverEpochSeconds: Int(srv.timeIntervalSince1970)
                    )
                    if drift.warning {
                        maxDriftSeconds = max(maxDriftSeconds, drift.absDriftSeconds)
                    }
                }
            }
        }
        let clockDriftNote: String? = maxDriftSeconds > 0
            ? "Uyarı: Bu kayıtta cihaz saati ile sunucu alış zamanı arasında \(max(1, maxDriftSeconds / 60)) dakika fark tespit edilmiştir; sunucu alış zamanı esas alınır."
            : nil

        let manifest = report.manifestSha256 ?? report.computeCurrentManifest()
        let verifySegment = report.id == "demo-kadikoy-giris" ? "demo" : manifest
        let verifyUrl = "\(KiraKanitServerConfig.current().baseURL.absoluteString)/dogrula/\(verifySegment)"

        let input = PdfReportInput(
            propertyLabel: report.propertyLabel,
            addressText: "\(report.addressText) \(report.floorUnit)".trimmingCharacters(in: .whitespaces),
            kind: report.kind,
            dateDisplay: dateDisplay,
            version: report.version,
            partiesSummary: report.parties.map { "\($0.name) (\($0.role.labelTR))" },
            metersSummary: report.meters.map { m in
                let val = m.value.isEmpty ? "Girilmedi" : "\(m.value) \(m.kind.unit)"
                let sub = m.subscriberNo.isEmpty ? "" : " · Tesisat: \(m.subscriberNo)"
                return "\(m.kind.labelTR): \(val)\(sub)"
            },
            fixturesSummary: report.fixtures,
            keyCount: report.keyCount,
            manifestSha256: manifest,
            approvalSummary: approvalSummary,
            clockDriftNote: clockDriftNote,
            trSummaryLines: report.turkeyDetails.pdfSummaryLines(),
            verificationUrl: verifyUrl,
            photos: photoInputs
        )

        return BuildRequest(filename: filename, input: input)
    }

    private static func executeBuild(request: BuildRequest) -> (filename: String, data: Data) {
        (request.filename, PdfReportGenerator.generate(input: request.input))
    }
}

public struct PdfPreviewSheet: View {
    @Bindable var store: KiraKanitStore
    let report: InspectionReport
    @Environment(\.dismiss) private var dismiss
    @State private var pdfData: Data?
    @State private var exportURL: URL?

    public init(store: KiraKanitStore, report: InspectionReport) {
        self.store = store
        self.report = report
    }

    public var body: some View {
        NavigationStack {
            Group {
                if let data = pdfData {
                    PdfKitRepresentable(data: data)
                        .accessibilityLabel("Tutanak PDF önizleme")
                } else {
                    ProgressView("PDF hazırlanıyor...")
                }
            }
            .navigationTitle("PDF Tutanak")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Kapat") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if let url = exportURL {
                        ShareLink(item: url) {
                            Label("Paylaş", systemImage: "square.and.arrow.up")
                        }
                    }
                }
            }
            .task {
                let mediaDir = store.mediaDirectoryURL
                let built = await ReportPdfBuilder.buildPdfAsync(for: report, mediaDir: mediaDir)
                pdfData = built.data
                let url = FileManager.default.temporaryDirectory
                    .appendingPathComponent("kk-\(UUID().uuidString)-\(built.filename)")
                try? built.data.write(to: url, options: [.atomic, .completeFileProtectionUnlessOpen])
                exportURL = url
            }
            .onDisappear {
                if let url = exportURL {
                    try? FileManager.default.removeItem(at: url)
                }
            }
        }
    }
}

private struct PdfKitRepresentable: UIViewRepresentable {
    let data: Data

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        context.coordinator.lastByteCount = data.count
        view.document = PDFDocument(data: data)
        return view
    }

    func updateUIView(_ uiView: PDFView, context: Context) {
        if context.coordinator.lastByteCount != data.count || uiView.document == nil {
            context.coordinator.lastByteCount = data.count
            uiView.document = PDFDocument(data: data)
        }
    }

    final class Coordinator {
        var lastByteCount: Int = -1
    }
}
