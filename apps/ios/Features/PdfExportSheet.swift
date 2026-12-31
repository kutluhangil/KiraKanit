import KiraKanitCore
import PDFKit
import SwiftUI

public enum ReportPdfBuilder {
    @MainActor
    public static func buildPdf(for report: InspectionReport, store: KiraKanitStore) -> (filename: String, data: Data) {
        let request = makeBuildRequest(for: report, mediaDir: store.mediaDirectoryURL, samples: samplePhotos(for: report))
        return executeBuild(request: request)
    }

    @MainActor
    public static func buildPdfAsync(for report: InspectionReport, mediaDir: URL) async -> (filename: String, data: Data) {
        let samples = samplePhotos(for: report)
        return await Task.detached(priority: .userInitiated) {
            executeBuild(request: makeBuildRequest(for: report, mediaDir: mediaDir, samples: samples))
        }.value
    }

    /// The sample report has no photo files, so the PDF shows its model rooms.
    @MainActor
    private static func samplePhotos(for report: InspectionReport) -> [String: Data] {
        guard report.isDemo else { return [:] }
        var samples: [String: Data] = [:]
        for room in report.rooms {
            for media in room.media where media.localFilename.isEmpty {
                samples[media.id] = SamplePhoto.jpeg(room: room, media: media)
            }
        }
        return samples
    }

    private struct BuildRequest: Sendable {
        let filename: String
        let input: PdfReportInput
    }

    private static func makeBuildRequest(for report: InspectionReport, mediaDir: URL, samples: [String: Data]) -> BuildRequest {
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
                } else {
                    bytes = samples[media.id] ?? Data()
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

        // The latest decision of each person; the cover lists every record with its details.
        var decisions: [(name: String, text: String)] = []
        for item in report.approvals {
            decisions.removeAll { $0.name == item.partyName }
            decisions.append((item.partyName, item.decision == "approved" ? "Onaylandı" : "İtiraz var"))
        }
        let approvalSummary = decisions.isEmpty
            ? report.status.labelTR
            : decisions.map { "\($0.name): \($0.text)" }.joined(separator: " · ")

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
        let verifySegment = report.isDemo ? "demo" : manifest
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
            damageLines: report.allDamages.map { entry in
                let tail = entry.damage.existedAtMoveIn ? " (Girişte vardı)" : ""
                return "\(entry.roomName): \(entry.damage.note), \(entry.damage.severity.labelTR)\(tail)"
            },
            approvalLines: report.approvals.map { item in
                let decision = item.decision == "approved" ? "Onaylandı" : "İtiraz var"
                let origin = item.ipPrefix == "unknown" ? "yerel cihaz" : "IP \(item.ipPrefix)"
                let note = item.note.map { " · Not: \($0)" } ?? ""
                return "\(item.partyName) · \(decision) · \(photoTimeFormatter.string(from: item.decidedAt)) · \(item.verifiedEmail), \(origin)\(note)"
            },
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
                        .accessibilityLabel(L.pdfPreview)
                } else {
                    ProgressView(L.pdfWorking)
                        .font(KiraFont.body)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .background(KK.bg.ignoresSafeArea())
            .navigationTitle(L.pdfTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L.actionClose) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if let url = exportURL {
                        ShareLink(item: url) {
                            Label(L.actionShare, systemImage: "square.and.arrow.up")
                        }
                        .tint(KK.action)
                    }
                }
            }
            .task {
                let mediaDir = store.mediaDirectoryURL
                let built = await ReportPdfBuilder.buildPdfAsync(for: report, mediaDir: mediaDir)
                pdfData = built.data
                let url = FileManager.default.temporaryDirectory
                    .appendingPathComponent(built.filename)
                if (try? built.data.write(to: url, options: [.atomic, .completeFileProtectionUnlessOpen])) != nil { exportURL = url }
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
