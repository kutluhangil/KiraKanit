import Foundation
import PDFKit
import XCTest
@testable import KiraKanitCore

private struct IntegrityVectorsFile: Decodable {
    struct MediaHashVector: Decodable {
        let id: String
        let payloadBase64: String
        let expectedSha256: String
    }
    struct ManifestVector: Decodable {
        let id: String
        let reportId: String
        let entries: [ManifestEntry]
        let expectedCanonical: String
        let expectedManifestSha256: String
    }
    struct ClockDriftVector: Decodable {
        let id: String
        let deviceEpochSeconds: Int
        let serverEpochSeconds: Int
        let toleranceSeconds: Int
        let expectedWarning: Bool
        let expectedAbsDriftSeconds: Int
    }
    struct IpPrefixVector: Decodable {
        let input: String
        let expected: String
    }
    struct TurkishCaseVector: Decodable {
        let input: String
        let expectedUpper: String?
        let expectedLower: String?
    }
    struct PdfFilenameVector: Decodable {
        let city: String
        let dateIso: String
        let kind: String
        let version: Int
        let expected: String
    }

    let version: Int
    let mediaHashVectors: [MediaHashVector]
    let manifestVectors: [ManifestVector]
    let clockDriftVectors: [ClockDriftVector]
    let ipPrefixVectors: [IpPrefixVector]
    let turkishCaseVectors: [TurkishCaseVector]
    let pdfFilenameVectors: [PdfFilenameVector]
}

final class IntegrityAndPdfSpikeTests: XCTestCase {
    private func loadVectors() throws -> IntegrityVectorsFile {
        // Locate shared/fixtures/integrity/vectors.json relative to source file
        let thisFile = URL(fileURLWithPath: #filePath)
        let repoRoot = thisFile
            .deletingLastPathComponent() // KiraKanitCoreTests
            .deletingLastPathComponent() // Tests
            .deletingLastPathComponent() // KiraKanitCore
            .deletingLastPathComponent() // Packages
            .deletingLastPathComponent() // ios
            .deletingLastPathComponent() // apps
            .deletingLastPathComponent() // KiraKanit
        let vectorsURL = repoRoot.appendingPathComponent("shared/fixtures/integrity/vectors.json")
        let data = try Data(contentsOf: vectorsURL)
        return try JSONDecoder().decode(IntegrityVectorsFile.self, from: data)
    }

    func testSharedIntegrityVectorsMatchAcrossPlatforms() throws {
        let vectors = try loadVectors()

        for v in vectors.mediaHashVectors {
            let payload = Data(base64Encoded: v.payloadBase64) ?? Data()
            XCTAssertEqual(IntegrityEngine.sha256Hex(data: payload), v.expectedSha256, "mediaHash \(v.id)")
        }

        for v in vectors.manifestVectors {
            let canonical = IntegrityEngine.buildCanonicalManifest(reportId: v.reportId, entries: v.entries)
            XCTAssertEqual(canonical, v.expectedCanonical, "canonical \(v.id)")
            let manifestHash = IntegrityEngine.computeManifestSha256(reportId: v.reportId, entries: v.entries)
            XCTAssertEqual(manifestHash, v.expectedManifestSha256, "manifestHash \(v.id)")
        }

        for v in vectors.clockDriftVectors {
            let result = IntegrityEngine.evaluateClockDrift(
                deviceEpochSeconds: v.deviceEpochSeconds,
                serverEpochSeconds: v.serverEpochSeconds,
                toleranceSeconds: v.toleranceSeconds
            )
            XCTAssertEqual(result.warning, v.expectedWarning, "drift warning \(v.id)")
            XCTAssertEqual(result.absDriftSeconds, v.expectedAbsDriftSeconds, "drift seconds \(v.id)")
        }

        for v in vectors.ipPrefixVectors {
            XCTAssertEqual(IntegrityEngine.extractIpPrefix(v.input), v.expected, "ipPrefix \(v.input)")
        }

        for v in vectors.turkishCaseVectors {
            if let upper = v.expectedUpper {
                XCTAssertEqual(IntegrityEngine.turkishUppercased(v.input), upper, "trUpper \(v.input)")
            }
            if let lower = v.expectedLower {
                XCTAssertEqual(IntegrityEngine.turkishLowercased(v.input), lower, "trLower \(v.input)")
            }
        }

        for v in vectors.pdfFilenameVectors {
            let kind = ReportKind(rawValue: v.kind) ?? .moveIn
            XCTAssertEqual(
                IntegrityEngine.buildPdfFilename(city: v.city, dateIso: v.dateIso, kind: kind, version: v.version),
                v.expected,
                "pdfFilename \(v.city)"
            )
        }
    }

    func testNormalizedCircleProjectionAcrossScreenSizes() {
        let circle = NormalizedCircle(centerX: 0.4, centerY: 0.6, radius: 0.1)
        let compact = circle.project(width: 390, height: 520)
        let unfolded = circle.project(width: 1180, height: 844)
        XCTAssertEqual(compact.x / 390.0, unfolded.x / 1180.0, accuracy: 0.0001)
        XCTAssertEqual(compact.y / 520.0, unfolded.y / 844.0, accuracy: 0.0001)
        XCTAssertEqual(compact.r / 390.0, unfolded.r / 844.0, accuracy: 0.0001)
    }

    func test150PhotosTurkishPdfUnder40MB() throws {
        // Generate 15 distinct noisy 800x600 JPEGs (realistic photo entropy) and embed 150 photo slots
        let sampleJpegs = (0..<15).map { PdfReportGenerator.makeSyntheticJpeg(width: 800, height: 600, seed: $0 + 1, quality: 0.70) }
        XCTAssertTrue(sampleJpegs.allSatisfy { $0.count > 40_000 }, "Synthetic JPEGs must have realistic photo entropy")

        let roomNames = ["Salon", "Mutfak", "Banyo", "WC", "Yatak 1", "Yatak 2", "Balkon", "Antre", "Sayaçlar"]
        var photos: [PdfReportPhotoInput] = []
        var manifestEntries: [ManifestEntry] = []

        for i in 0..<150 {
            let jpeg = sampleJpegs[i % sampleJpegs.count]
            let hash = IntegrityEngine.sha256Hex(data: jpeg)
            let roomIdx = i % roomNames.count
            let step = CaptureStep.standardSteps[i % CaptureStep.standardSteps.count]
            photos.append(
                PdfReportPhotoInput(
                    roomName: roomNames[roomIdx],
                    stepLabel: step.titleTR,
                    capturedAtDisplay: "3 Mar 2026 10:\(String(format: "%02d", i % 60))",
                    sha256Prefix: String(hash.prefix(16)),
                    jpegData: jpeg,
                    damageNotes: i == 0 ? ["Tezgâh sol köşede çizik (ğüşıİöçâ)"] : []
                )
            )
            manifestEntries.append(
                ManifestEntry(
                    mediaId: "m-\(String(format: "%03d", i + 1))",
                    roomId: "r-\(roomIdx + 1)",
                    roomSort: roomIdx + 1,
                    stepKey: step.key,
                    sha256: hash,
                    capturedAtIsoUtc: "2026-03-03T07:42:00Z"
                )
            )
        }

        let manifestHash = IntegrityEngine.computeManifestSha256(reportId: "spike-150", entries: manifestEntries)
        let pdfData = PdfReportGenerator.generate(
            input: PdfReportInput(
                propertyLabel: "Kadıköy Daire · Şişli Testi",
                addressText: "Caferağa Mah. Moda Cad. No:14/6 Kadıköy, İstanbul",
                kind: .moveIn,
                dateDisplay: "3 Mart 2026",
                version: 1,
                partiesSummary: ["Ayşe Yılmaz (Kiracı)", "Mehmet Özdemir (Ev sahibi)"],
                metersSummary: ["Elektrik: 14.820 kWh", "Su: 218 m³", "Doğalgaz: 1.402 m³"],
                fixturesSummary: ["Kombi (çalışıyor)", "Bulaşık makinesi", "Salon perdesi"],
                keyCount: 3,
                manifestSha256: manifestHash,
                approvalSummary: "İki taraf onayladı · 3 Mart 2026",
                clockDriftNote: nil,
                photos: photos
            )
        )

        let sizeMB = Double(pdfData.count) / (1024.0 * 1024.0)
        print(String(format: "SPIKE_PDF_150_SIZE_MB=%.2f bytes=%d", sizeMB, pdfData.count))
        XCTAssertGreaterThan(pdfData.count, 50_000)
        XCTAssertLessThan(pdfData.count, PdfReportGenerator.maxRecommendedPdfBytes, "150-photo PDF must stay under 40 MB")

        let doc = try XCTUnwrap(PDFDocument(data: pdfData))
        XCTAssertEqual(doc.pageCount, 27, "1 cover + 25 photo pages (150/6) + 1 appendix page")
        let fullText = doc.string ?? ""
        XCTAssertTrue(fullText.contains("Kadıköy"), "Turkish ı/ö preserved in PDF text")
        XCTAssertTrue(fullText.contains("Şişli"), "Turkish Ş/ş preserved in PDF text")
        XCTAssertTrue(fullText.contains("Caferağa"), "Turkish ğ preserved in PDF text")
        XCTAssertTrue(fullText.contains("ğüşıİöçâ"), "All Turkish special characters preserved in PDF text")
        XCTAssertTrue(fullText.contains(manifestHash), "Manifest SHA-256 embedded in PDF")
    }
}
