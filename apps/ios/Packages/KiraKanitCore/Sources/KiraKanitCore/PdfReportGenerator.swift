import CoreGraphics
import CoreImage
import CoreText
import Foundation
import ImageIO
import UniformTypeIdentifiers

public struct PdfReportPhotoInput: Sendable {
    public let roomName: String
    public let stepLabel: String
    public let capturedAtDisplay: String
    public let sha256Prefix: String
    public let jpegData: Data
    public let isVideo: Bool
    public let damageNotes: [String]
    public let damageCircles: [NormalizedCircle]

    public init(
        roomName: String,
        stepLabel: String,
        capturedAtDisplay: String,
        sha256Prefix: String,
        jpegData: Data,
        isVideo: Bool = false,
        damageNotes: [String] = [],
        damageCircles: [NormalizedCircle] = []
    ) {
        self.roomName = roomName
        self.stepLabel = stepLabel
        self.capturedAtDisplay = capturedAtDisplay
        self.sha256Prefix = sha256Prefix
        self.jpegData = jpegData
        self.isVideo = isVideo
        self.damageNotes = damageNotes
        self.damageCircles = damageCircles
    }
}

public struct PdfReportInput: Sendable {
    public let propertyLabel: String
    public let addressText: String
    public let kind: ReportKind
    public let dateDisplay: String
    public let version: Int
    public let partiesSummary: [String]
    public let metersSummary: [String]
    public let fixturesSummary: [String]
    public let keyCount: Int
    public let manifestSha256: String
    public let approvalSummary: String
    public let clockDriftNote: String?
    public let trSummaryLines: [String]
    public let verificationUrl: String?
    public let damageLines: [String]
    public let approvalLines: [String]
    public let photos: [PdfReportPhotoInput]

    public init(
        propertyLabel: String,
        addressText: String,
        kind: ReportKind,
        dateDisplay: String,
        version: Int,
        partiesSummary: [String],
        metersSummary: [String],
        fixturesSummary: [String],
        keyCount: Int,
        manifestSha256: String,
        approvalSummary: String,
        clockDriftNote: String? = nil,
        trSummaryLines: [String] = [],
        verificationUrl: String? = nil,
        damageLines: [String] = [],
        approvalLines: [String] = [],
        photos: [PdfReportPhotoInput]
    ) {
        self.propertyLabel = propertyLabel
        self.addressText = addressText
        self.kind = kind
        self.dateDisplay = dateDisplay
        self.version = version
        self.partiesSummary = partiesSummary
        self.metersSummary = metersSummary
        self.fixturesSummary = fixturesSummary
        self.keyCount = keyCount
        self.manifestSha256 = manifestSha256
        self.approvalSummary = approvalSummary
        self.clockDriftNote = clockDriftNote
        self.trSummaryLines = trSummaryLines
        self.verificationUrl = verificationUrl
        self.damageLines = damageLines
        self.approvalLines = approvalLines
        self.photos = photos
    }
}

public enum PdfReportGenerator {
    public static let a4Width: CGFloat = 595.2
    public static let a4Height: CGFloat = 841.8
    public static let maxRecommendedPdfBytes: Int = 40 * 1024 * 1024

    public static func generate(input: PdfReportInput) -> Data {
        let data = NSMutableData()
        var mediaBox = CGRect(x: 0, y: 0, width: a4Width, height: a4Height)
        let title = "KiraKanıt — \(input.propertyLabel) (\(input.kind.labelTR))" as CFString
        let auxInfo: [CFString: Any] = [
            kCGPDFContextTitle: title,
            kCGPDFContextAuthor: "KiraKanıt",
            kCGPDFContextCreator: "KiraKanıt PDF Engine"
        ]
        guard let consumer = CGDataConsumer(data: data as CFMutableData),
              let ctx = CGContext(consumer: consumer, mediaBox: &mediaBox, auxInfo as CFDictionary)
        else {
            return Data()
        }

        let ink = CGColor(srgbRed: 0.0706, green: 0.1922, blue: 0.1686, alpha: 1.0)
        let muted = CGColor(srgbRed: 0.2314, green: 0.3529, blue: 0.3255, alpha: 1.0)
        let pending = CGColor(srgbRed: 0.6196, green: 0.1725, blue: 0.0588, alpha: 1.0)
        let pendingDot = CGColor(srgbRed: 0.8118, green: 0.2392, blue: 0.0980, alpha: 1.0)
        let pendingFill = CGColor(srgbRed: 0.8118, green: 0.2392, blue: 0.0980, alpha: 0.20)
        let surfaceBg = CGColor(srgbRed: 0.9294, green: 0.9569, blue: 0.9490, alpha: 1.0)

        // Page 1: Cover & Metadata
        ctx.beginPDFPage(nil)
        drawText(ctx, "KiraKanıt", x: 44, y: a4Height - 68, size: 28, bold: true, color: ink)
        drawText(ctx, "\(input.kind.labelTR) · Sürüm \(input.version)", x: 44, y: a4Height - 92, size: 12.5, bold: true, color: muted)
        drawText(ctx, input.propertyLabel, x: 44, y: a4Height - 126, size: 20, bold: true, color: ink)
        let addressHeight = drawWrappedText(
            ctx,
            "Adres: \(input.addressText)",
            rect: CGRect(x: 44, y: a4Height - 178, width: a4Width - 180, height: 34),
            size: 10,
            bold: false,
            color: ink
        )
        let dateY = a4Height - 148 - max(16, addressHeight)
        drawText(ctx, "Tarih: \(input.dateDisplay) · Toplam anahtar: \(input.keyCount)", x: 44, y: dateY, size: 10.5, bold: false, color: muted)

        // Verification QR on cover top-right
        if let verifyUrl = input.verificationUrl, let qrImage = makeQRCodeImage(from: verifyUrl) {
            let qrRect = CGRect(x: a4Width - 124, y: a4Height - 134, width: 80, height: 80)
            ctx.saveGState()
            ctx.interpolationQuality = .none
            ctx.draw(qrImage, in: qrRect)
            ctx.restoreGState()
            drawText(ctx, "Doğrulama QR", x: a4Width - 118, y: a4Height - 146, size: 8, bold: true, color: muted)
        }

        drawLegalBox(ctx, manifest: input.manifestSha256, background: surfaceBg, ink: ink, muted: muted)

        // Sections flow onto as many pages as they need; nothing is dropped from the record.
        var cursorY = dateY - 26
        var floorY: CGFloat = 170
        func breakPage() {
            ctx.endPDFPage()
            ctx.beginPDFPage(nil)
            cursorY = a4Height - 54
            floorY = 54
        }
        func section(_ title: String, _ lines: [String], color: CGColor) {
            guard !lines.isEmpty else { return }
            if cursorY - 34 < floorY { breakPage() }
            drawText(ctx, title, x: 44, y: cursorY, size: 12.5, bold: true, color: ink)
            cursorY -= 17
            for line in lines {
                let bullet = "• \(line)"
                let height = wrappedHeight(bullet, width: a4Width - 96, size: 9.8)
                if cursorY + 10 - height < floorY { breakPage() }
                drawWrappedText(
                    ctx,
                    bullet,
                    rect: CGRect(x: 52, y: cursorY + 10 - height, width: a4Width - 96, height: height),
                    size: 9.8,
                    bold: false,
                    color: color
                )
                cursorY -= height + 2.5
            }
            cursorY -= 11
        }
        section("Taraflar", input.partiesSummary, color: ink)
        section("Teslim, Boya, Anahtar ve Depozito Özeti", input.trSummaryLines, color: ink)
        section("Sayaç Endeksleri ve Tesisatlar", input.metersSummary, color: ink)
        section("Demirbaşlar", input.fixturesSummary, color: ink)
        section("Hasar Listesi", input.damageLines, color: pending)
        section("Onay Kayıtları", input.approvalLines, color: ink)
        ctx.endPDFPage()

        // Photo pages: 6 photos per page (2 cols x 3 rows)
        let photosPerPage = 6
        let colWidth: CGFloat = 246
        let cellHeight: CGFloat = 228
        let photoHeight: CGFloat = 154

        var index = 0
        while index < input.photos.count {
            ctx.beginPDFPage(nil)
            let endIdx = min(index + photosPerPage, input.photos.count)
            drawText(
                ctx,
                "Oda Fotoğrafları ve Medya Kayıtları (\(index + 1)–\(endIdx) / \(input.photos.count))",
                x: 44,
                y: a4Height - 44,
                size: 13,
                bold: true,
                color: ink
            )

            for slot in 0..<(endIdx - index) {
                let item = input.photos[index + slot]
                let col = slot % 2
                let row = slot / 2
                let x = 44 + CGFloat(col) * (colWidth + 15)
                let topY = a4Height - 66 - CGFloat(row) * (cellHeight + 14)
                let imgRect = CGRect(x: x, y: topY - photoHeight, width: colWidth, height: photoHeight)

                ctx.setFillColor(surfaceBg)
                ctx.fill(imgRect)

                var drawnRect = imgRect
                if item.isVideo {
                    drawText(ctx, "Video Kaydı (MP4)", x: imgRect.minX + 14, y: imgRect.midY + 8, size: 11, bold: true, color: ink)
                    drawText(ctx, "Orijinal video dosyası bütünlük özetine dahildir.", x: imgRect.minX + 14, y: imgRect.midY - 10, size: 8.5, bold: false, color: muted)
                } else if let orientedImage = decodeOrientedPdfImage(from: item.jpegData, maxPixelSize: 1000) {
                    drawnRect = aspectFitRect(imageWidth: CGFloat(orientedImage.width), imageHeight: CGFloat(orientedImage.height), in: imgRect)
                    ctx.draw(orientedImage, in: drawnRect)
                }

                // Draw normalized damage circles mapped onto the actual aspect-fit drawn photo rect
                if !item.damageCircles.isEmpty && !item.isVideo {
                    ctx.saveGState()
                    ctx.clip(to: drawnRect)
                    for circle in item.damageCircles {
                        let proj = circle.project(width: Double(drawnRect.width), height: Double(drawnRect.height))
                        let cx = drawnRect.minX + CGFloat(proj.x)
                        let cy = drawnRect.maxY - CGFloat(proj.y)
                        let r = CGFloat(proj.r)
                        let circleRect = CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)
                        ctx.setFillColor(pendingFill)
                        ctx.fillEllipse(in: circleRect)
                        ctx.setStrokeColor(pendingDot)
                        ctx.setLineWidth(2.2)
                        ctx.strokeEllipse(in: circleRect)
                    }
                    ctx.restoreGState()
                }

                drawText(ctx, "\(item.roomName) · \(item.stepLabel)", x: x, y: imgRect.minY - 13, size: 9.2, bold: true, color: ink)
                drawText(ctx, "\(item.capturedAtDisplay) · #\(item.sha256Prefix)", x: x, y: imgRect.minY - 25, size: 7.8, bold: false, color: muted)
                if !item.damageNotes.isEmpty {
                    let combined = "Hasar: " + item.damageNotes.joined(separator: " | ")
                    _ = drawWrappedText(
                        ctx,
                        combined,
                        rect: CGRect(x: x, y: imgRect.minY - 58, width: colWidth, height: 30),
                        size: 7.8,
                        bold: true,
                        color: pending
                    )
                }
            }

            ctx.endPDFPage()
            index = endIdx
        }

        // Final page: Integrity Digest Appendix, QR & Wet-Signature Block
        ctx.beginPDFPage(nil)
        drawText(ctx, "Parmak İzi Eki ve Onay Özeti", x: 44, y: a4Height - 54, size: 16, bold: true, color: ink)
        drawText(ctx, "Manifest SHA-256: \(input.manifestSha256)", x: 44, y: a4Height - 78, size: 8.5, bold: true, color: ink)
        _ = drawWrappedText(
            ctx,
            "Onay Durumu: \(input.approvalSummary)",
            rect: CGRect(x: 44, y: a4Height - 118, width: a4Width - 88, height: 32),
            size: 10,
            bold: false,
            color: ink
        )
        if let drift = input.clockDriftNote {
            _ = drawWrappedText(
                ctx,
                "Saat Farkı Notu: \(drift)",
                rect: CGRect(x: 44, y: a4Height - 146, width: a4Width - 88, height: 28),
                size: 9,
                bold: true,
                color: pending
            )
        }
        if let verifyUrl = input.verificationUrl {
            drawText(ctx, "Bağımsız doğrulama: \(verifyUrl)", x: 44, y: a4Height - 156, size: 8.2, bold: false, color: ink)
        }

        var lineY = a4Height - 178
        for (idx, item) in input.photos.prefix(38).enumerated() {
            if lineY < 172 { break }
            drawText(
                ctx,
                String(format: "%03d · %@ / %@ · %@ · %@", idx + 1, item.roomName, item.stepLabel, item.capturedAtDisplay, item.sha256Prefix),
                x: 44,
                y: lineY,
                size: 7.4,
                bold: false,
                color: muted
            )
            lineY -= 11.5
        }
        if input.photos.count > 38 {
            drawText(ctx, "... toplam \(input.photos.count) medya kaydı özete dahildir; kalan parmak izleri fotoğraf sayfalarındadır.", x: 44, y: max(lineY, 164), size: 8.5, bold: true, color: ink)
        }

        // TBK md. 335 / HMK md. 400 notice + optional wet-signature block (HMK md. 205/1)
        ctx.setFillColor(surfaceBg)
        ctx.fill(CGRect(x: 44, y: 44, width: a4Width - 88, height: 110))
        drawText(ctx, "İsteğe Bağlı Islak İmza (HMK md. 205/1) ve Mevzuat Hatırlatması", x: 56, y: 136, size: 9.5, bold: true, color: ink)
        drawText(ctx, "Fotoğraflar tarafların bilgisi dâhilinde çekilmiştir. Olağan yıpranma kiracıya yükletilemez (TBK md. 334);", x: 56, y: 120, size: 8.0, bold: false, color: muted)
        drawText(ctx, "tahliyede tespit edilen eksiklikler hemen yazılı bildirilmelidir (TBK md. 335; uyuşmazlıkta HMK md. 400).", x: 56, y: 108, size: 8.0, bold: false, color: muted)
        drawText(ctx, "Kiracı Ad Soyad / İmza: ________________________     Tarih: ___/___/20__", x: 56, y: 80, size: 9.0, bold: false, color: ink)
        drawText(ctx, "Kiraya Veren / Yetkili Ad Soyad / İmza: ________________________", x: 56, y: 58, size: 9.0, bold: false, color: ink)
        ctx.endPDFPage()
        ctx.closePDF()

        return data as Data
    }

    /// Decodes JPEG/PNG respecting EXIF orientation, capping resolution, and preserving DCT JPEG compression
    /// so 150-photo PDFs stay compact (~4-6 MB) rather than embedding uncompressed bitmaps.
    private static func decodeOrientedPdfImage(from data: Data, maxPixelSize: Int) -> CGImage? {
        guard !data.isEmpty,
              let src = CGImageSourceCreateWithData(data as CFData, nil)
        else { return nil }
        let props = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [CFString: Any]
        let orientation = (props?[kCGImagePropertyOrientation] as? UInt32) ?? 1
        let w = (props?[kCGImagePropertyPixelWidth] as? Int) ?? 0
        let h = (props?[kCGImagePropertyPixelHeight] as? Int) ?? 0
        let isJpeg = (CGImageSourceGetType(src) as String?) == UTType.jpeg.identifier

        // Fast path: upright JPEG already within size cap -> embed directly without recompression
        if isJpeg && orientation == 1 && max(w, h) <= maxPixelSize,
           let direct = CGImageSourceCreateImageAtIndex(src, 0, nil) {
            return direct
        }

        let opts: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize
        ]
        guard let oriented = CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary) else {
            return nil
        }

        // Re-encode oriented thumbnail as JPEG so CGContext embeds DCT-compressed image stream in PDF
        let jpegBuf = NSMutableData()
        if let dest = CGImageDestinationCreateWithData(jpegBuf, UTType.jpeg.identifier as CFString, 1, nil) {
            let destOpts: [CFString: Any] = [kCGImageDestinationLossyCompressionQuality: 0.72]
            CGImageDestinationAddImage(dest, oriented, destOpts as CFDictionary)
            if CGImageDestinationFinalize(dest),
               let reSrc = CGImageSourceCreateWithData(jpegBuf as CFData, nil),
               let reImg = CGImageSourceCreateImageAtIndex(reSrc, 0, nil) {
                return reImg
            }
        }
        return oriented
    }

    private static func aspectFitRect(imageWidth: CGFloat, imageHeight: CGFloat, in container: CGRect) -> CGRect {
        guard imageWidth > 0, imageHeight > 0 else { return container }
        let scale = min(container.width / imageWidth, container.height / imageHeight)
        let w = imageWidth * scale
        let h = imageHeight * scale
        return CGRect(
            x: container.minX + (container.width - w) * 0.5,
            y: container.minY + (container.height - h) * 0.5,
            width: w,
            height: h
        )
    }

    private static func makeQRCodeImage(from string: String) -> CGImage? {
        guard let filter = CIFilter(name: "CIQRCodeGenerator"),
              let data = string.data(using: .utf8)
        else { return nil }
        filter.setValue(data, forKey: "inputMessage")
        filter.setValue("M", forKey: "inputCorrectionLevel")
        guard let output = filter.outputImage else { return nil }
        let scaled = output.transformed(by: CGAffineTransform(scaleX: 6, y: 6))
        let ciContext = CIContext(options: nil)
        return ciContext.createCGImage(scaled, from: scaled.extent)
    }

    public static func makeSyntheticJpeg(width: Int = 800, height: Int = 600, seed: Int, quality: Double = 0.72) -> Data {
        let bytesPerRow = width * 4
        var pixels = [UInt8](repeating: 255, count: bytesPerRow * height)
        var state = UInt64(bitPattern: Int64(seed &* 6364136223846793005 &+ 1442695040888963407))
        for y in 0..<height {
            for x in 0..<width {
                state = state &* 2862933555777941757 &+ 3037000493
                let grain = Int((state >> 58) & 0x3F) - 32
                let baseR = ((x / 16) * 23 + (y / 16) * 11 + seed * 7) & 0xFF
                let baseG = ((x / 12) * 17 + (y / 20) * 19 + seed * 13) & 0xFF
                let baseB = ((x / 20) * 13 + (y / 12) * 29 + seed * 5) & 0xFF
                let offset = y * bytesPerRow + x * 4
                pixels[offset] = UInt8(clamping: baseR + grain)
                pixels[offset + 1] = UInt8(clamping: baseG + grain)
                pixels[offset + 2] = UInt8(clamping: baseB + grain)
                pixels[offset + 3] = 255
            }
        }
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let provider = CGDataProvider(data: Data(pixels) as CFData),
              let image = CGImage(
                  width: width,
                  height: height,
                  bitsPerComponent: 8,
                  bitsPerPixel: 32,
                  bytesPerRow: bytesPerRow,
                  space: colorSpace,
                  bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                  provider: provider,
                  decode: nil,
                  shouldInterpolate: false,
                  intent: .defaultIntent
              )
        else {
            return Data()
        }

        let mutableData = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(mutableData, UTType.jpeg.identifier as CFString, 1, nil) else {
            return Data()
        }
        let opts: [CFString: Any] = [kCGImageDestinationLossyCompressionQuality: quality]
        CGImageDestinationAddImage(dest, image, opts as CFDictionary)
        CGImageDestinationFinalize(dest)
        return mutableData as Data
    }

    private static func drawLegalBox(_ ctx: CGContext, manifest: String, background: CGColor, ink: CGColor, muted: CGColor) {
        ctx.setFillColor(background)
        ctx.fill(CGRect(x: 44, y: 48, width: a4Width - 88, height: 102))
        drawText(ctx, "Hukuki Sınır ve Bütünlük Notu", x: 56, y: 132, size: 10.5, bold: true, color: ink)
        drawText(ctx, "Bu kayıt hukuki görüş, noter tasdiki veya 5070 sayılı nitelikli e-imza/zaman damgası", x: 56, y: 114, size: 9.0, bold: false, color: muted)
        drawText(ctx, "değildir; HMK md. 199 kapsamında takdiri delil olarak değerlendirilebilecek, SHA-256", x: 56, y: 100, size: 9.0, bold: false, color: muted)
        drawText(ctx, "parmak iziyle bütünlüğü doğrulanabilen tarihli bir durum kaydıdır (TBK md. 316, 334, 335).", x: 56, y: 86, size: 9.0, bold: false, color: muted)
        drawText(ctx, "Manifest SHA-256: \(manifest)", x: 56, y: 66, size: 8, bold: false, color: ink)
    }

    private static func wrappedHeight(_ text: String, width: CGFloat, size: CGFloat) -> CGFloat {
        let attrs: [CFString: Any] = [kCTFontAttributeName: resolveEmbeddedFont(size: size, bold: false)]
        guard let attributed = CFAttributedStringCreate(kCFAllocatorDefault, text as CFString, attrs as CFDictionary) else {
            return size * 1.4
        }
        let suggested = CTFramesetterSuggestFrameSizeWithConstraints(
            CTFramesetterCreateWithAttributedString(attributed),
            CFRangeMake(0, 0),
            nil,
            CGSize(width: width, height: .greatestFiniteMagnitude),
            nil
        )
        return ceil(suggested.height) + 1
    }

    private static func resolveEmbeddedFont(size: CGFloat, bold: Bool) -> CTFont {
        do {
            let name = bold ? "red_hat_display_700" : "red_hat_display_500"
            if let url = Bundle.main.url(forResource: name, withExtension: "ttf", subdirectory: "Fonts")
                ?? Bundle.main.url(forResource: name, withExtension: "ttf"),
               let provider = CGDataProvider(url: url as CFURL),
               let cgFont = CGFont(provider) {
                return CTFontCreateWithGraphicsFont(cgFont, size, nil, nil)
            }
        }
        let fallbackName: CFString = (bold ? "Helvetica-Bold" : "Helvetica") as CFString
        return CTFontCreateWithName(fallbackName, size, nil)
    }

    private static func drawText(
        _ ctx: CGContext,
        _ text: String,
        x: CGFloat,
        y: CGFloat,
        size: CGFloat,
        bold: Bool,
        color: CGColor
    ) {
        let font = resolveEmbeddedFont(size: size, bold: bold)
        let attrs: [CFString: Any] = [
            kCTFontAttributeName: font,
            kCTForegroundColorAttributeName: color
        ]
        guard let attributed = CFAttributedStringCreate(kCFAllocatorDefault, text as CFString, attrs as CFDictionary) else {
            return
        }
        let line = CTLineCreateWithAttributedString(attributed)
        ctx.saveGState()
        ctx.textMatrix = .identity
        ctx.textPosition = CGPoint(x: x, y: y)
        CTLineDraw(line, ctx)
        ctx.restoreGState()
    }

    @discardableResult
    private static func drawWrappedText(
        _ ctx: CGContext,
        _ text: String,
        rect: CGRect,
        size: CGFloat,
        bold: Bool,
        color: CGColor
    ) -> CGFloat {
        let font = resolveEmbeddedFont(size: size, bold: bold)
        let attrs: [CFString: Any] = [
            kCTFontAttributeName: font,
            kCTForegroundColorAttributeName: color
        ]
        guard let attributed = CFAttributedStringCreate(kCFAllocatorDefault, text as CFString, attrs as CFDictionary) else {
            return 0
        }
        let framesetter = CTFramesetterCreateWithAttributedString(attributed)
        let suggested = CTFramesetterSuggestFrameSizeWithConstraints(
            framesetter,
            CFRangeMake(0, 0),
            nil,
            CGSize(width: rect.width, height: rect.height),
            nil
        )
        let path = CGPath(rect: rect, transform: nil)
        let frame = CTFramesetterCreateFrame(framesetter, CFRangeMake(0, 0), path, nil)
        ctx.saveGState()
        ctx.textMatrix = .identity
        CTFrameDraw(frame, ctx)
        ctx.restoreGState()
        return suggested.height
    }
}
