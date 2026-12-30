import KiraKanitCore
import PDFKit
import SwiftUI

public enum ReportPdfBuilder {
    @MainActor
    public static func buildPdf(for report: InspectionReport, store: KiraKanitStore) -> (filename: String, data: Data) {
        let isoDateFormatter = DateFormatter()
        isoDateFormatter.locale = Locale(identifier: "en_US_POSIX")
        isoDateFormatter.dateFormat = "yyyy-MM-dd"
        let dateIso = isoDateFormatter.string(from: report.createdAt)

        let displayDateFormatter = DateFormatter()
        displayDateFormatter.locale = Locale(identifier: "tr_TR")
        displayDateFormatter.dateStyle = .long
        let dateDisplay = displayDateFormatter.string(from: report.createdAt)

        let filename = IntegrityEngine.buildPdfFilename(
            city: report.city,
            dateIso: dateIso,
            kind: report.kind,
            version: report.version
        )

        var photoInputs: [PdfReportPhotoInput] = []
        for room in report.rooms {
            for media in room.media {
                let bytes = store.loadMediaData(filename: media.localFilename)
                    ?? PdfReportGenerator.makeSyntheticJpeg(width: 400, height: 300, seed: abs(media.id.hashValue % 999) + 1, quality: 0.65)
                let stepLabel = CaptureStep.standardSteps.first(where: { $0.key == media.stepKey })?.titleTR ?? media.stepKey
                let matchingDamages = room.damages.filter { $0.mediaId == media.id }
                let notes = matchingDamages.map { $0.existedAtMoveIn ? "\($0.note) (Girişte vardı)" : $0.note }
                let circles = matchingDamages.map(\.circle)
                photoInputs.append(
                    PdfReportPhotoInput(
                        roomName: room.name,
                        stepLabel: stepLabel,
                        capturedAtDisplay: dateDisplay,
                        sha256Prefix: String(media.sha256.prefix(16)),
                        jpegData: bytes,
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

        return (filename, PdfReportGenerator.generate(input: input))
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
                let built = ReportPdfBuilder.buildPdf(for: report, store: store)
                pdfData = built.data
                let url = FileManager.default.temporaryDirectory.appendingPathComponent(built.filename)
                try? built.data.write(to: url, options: .atomic)
                exportURL = url
            }
        }
    }
}

private struct PdfKitRepresentable: UIViewRepresentable {
    let data: Data

    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.document = PDFDocument(data: data)
        return view
    }

    func updateUIView(_ uiView: PDFView, context: Context) {
        uiView.document = PDFDocument(data: data)
    }
}
