import CoreGraphics
import Foundation
import ImageIO
import KiraKanitCore
import Vision

public enum MeterOcrExtractor {
    /// Extracts the most plausible numeric meter reading from recognized OCR lines.
    public static func extractReading(from lines: [String]) -> String? {
        let pattern = try? NSRegularExpression(pattern: #"\d{3,8}([.,]\d{1,3})?"#)
        var candidates: [String] = []
        for line in lines {
            let cleaned = line.replacingOccurrences(of: " ", with: "")
            let ns = cleaned as NSString
            let matches = pattern?.matches(in: cleaned, range: NSRange(location: 0, length: ns.length)) ?? []
            for m in matches {
                candidates.append(ns.substring(with: m.range))
            }
        }
        return candidates.max(by: { $0.count < $1.count })
    }

    public static func recognizeMeterReading(from imageData: Data) async -> String? {
        guard let src = CGImageSourceCreateWithData(imageData as CFData, nil),
              let cgImage = CGImageSourceCreateImageAtIndex(src, 0, nil)
        else { return nil }

        let props = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [CFString: Any]
        let rawOrientation = (props?[kCGImagePropertyOrientation] as? UInt32) ?? 1
        let cgOrientation = CGImagePropertyOrientation(rawValue: rawOrientation) ?? .up

        return await withCheckedContinuation { continuation in
            let request = VNRecognizeTextRequest { req, _ in
                let observations = (req.results as? [VNRecognizedTextObservation]) ?? []
                let lines = observations.compactMap { $0.topCandidates(1).first?.string }
                continuation.resume(returning: extractReading(from: lines))
            }
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = false
            let handler = VNImageRequestHandler(cgImage: cgImage, orientation: cgOrientation, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(returning: nil)
            }
        }
    }
}
