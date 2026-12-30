import CoreGraphics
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
    public let damageNotes: [String]

    public init(
        roomName: String,
        stepLabel: String,
        capturedAtDisplay: String,
        sha256Prefix: String,
        jpegData: Data,
        damageNotes: [String] = []
    ) {
        self.roomName = roomName
        self.stepLabel = stepLabel
        self.capturedAtDisplay = capturedAtDisplay
        self.sha256Prefix = sha256Prefix
        self.jpegData = jpegData
        self.damageNotes = damageNotes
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

        let navy = CGColor(srgbRed: 0.1137, green: 0.2314, blue: 0.4314, alpha: 1.0)
        let ink = CGColor(srgbRed: 0.0588, green: 0.1059, blue: 0.1765, alpha: 1.0)
        let muted = CGColor(srgbRed: 0.3333, green: 0.3843, blue: 0.4549, alpha: 1.0)
        let pending = CGColor(srgbRed: 0.5412, green: 0.2941, blue: 0.0, alpha: 1.0)
        let surfaceBg = CGColor(srgbRed: 0.9569, green: 0.9647, blue: 0.9765, alpha: 1.0)

        // Page 1: Cover & Metadata
        ctx.beginPDFPage(nil)
        drawText(ctx, "KiraKanıt", x: 44, y: a4Height - 72, size: 28, bold: true, color: navy)
        drawText(ctx, "\(input.kind.labelTR) · Sürüm \(input.version)", x: 44, y: a4Height - 98, size: 13, bold: true, color: muted)
        drawText(ctx, input.propertyLabel, x: 44, y: a4Height - 134, size: 20, bold: true, color: ink)
        drawText(ctx, "Adres: \(input.addressText)", x: 44, y: a4Height - 158, size: 11, bold: false, color: ink)
        drawText(ctx, "Tarih: \(input.dateDisplay) · Anahtar adedi: \(input.keyCount)", x: 44, y: a4Height - 176, size: 11, bold: false, color: muted)

        var cursorY = a4Height - 214
        drawText(ctx, "Taraflar", x: 44, y: cursorY, size: 13, bold: true, color: navy)
        cursorY -= 18
        for party in input.partiesSummary {
            drawText(ctx, "• \(party)", x: 52, y: cursorY, size: 10.5, bold: false, color: ink)
            cursorY -= 16
        }

        cursorY -= 12
        drawText(ctx, "Sayaç Endeksleri", x: 44, y: cursorY, size: 13, bold: true, color: navy)
        cursorY -= 18
        for meter in input.metersSummary {
            drawText(ctx, "• \(meter)", x: 52, y: cursorY, size: 10.5, bold: false, color: ink)
            cursorY -= 16
        }

        cursorY -= 12
        drawText(ctx, "Demirbaşlar", x: 44, y: cursorY, size: 13, bold: true, color: navy)
        cursorY -= 18
        for fixture in input.fixturesSummary {
            drawText(ctx, "• \(fixture)", x: 52, y: cursorY, size: 10.5, bold: false, color: ink)
            cursorY -= 16
        }

        // Legal boundary box
        ctx.setFillColor(surfaceBg)
        ctx.fill(CGRect(x: 44, y: 48, width: a4Width - 88, height: 102))
        drawText(ctx, "Hukuki Sınır ve Bütünlük Notu", x: 56, y: 132, size: 10.5, bold: true, color: navy)
        drawText(ctx, "Bu kayıt hukuki görüş, noter tasdiki veya 5070 sayılı nitelikli e-imza/zaman damgası", x: 56, y: 114, size: 9.0, bold: false, color: muted)
        drawText(ctx, "değildir; HMK md. 199 kapsamında takdiri delil olarak değerlendirilebilecek, SHA-256", x: 56, y: 100, size: 9.0, bold: false, color: muted)
        drawText(ctx, "parmak iziyle bütünlüğü doğrulanabilen tarihli bir durum kaydıdır (TBK md. 316, 334, 335).", x: 56, y: 86, size: 9.0, bold: false, color: muted)
        drawText(ctx, "Manifest SHA-256: \(input.manifestSha256)", x: 56, y: 66, size: 8, bold: false, color: ink)
        ctx.endPDFPage()

        // Photo pages: 6 photos per page (2 cols x 3 rows) to keep 150 photos at 25 pages
        let photosPerPage = 6
        let colWidth: CGFloat = 246
        let cellHeight: CGFloat = 224
        let photoHeight: CGFloat = 158

        var index = 0
        while index < input.photos.count {
            ctx.beginPDFPage(nil)
            let endIdx = min(index + photosPerPage, input.photos.count)
            drawText(
                ctx,
                "Oda Fotoğrafları (\(index + 1)–\(endIdx) / \(input.photos.count))",
                x: 44,
                y: a4Height - 44,
                size: 13,
                bold: true,
                color: navy
            )

            for slot in 0..<(endIdx - index) {
                let item = input.photos[index + slot]
                let col = slot % 2
                let row = slot / 2
                let x = 44 + CGFloat(col) * (colWidth + 15)
                let topY = a4Height - 68 - CGFloat(row) * (cellHeight + 16)
                let imgRect = CGRect(x: x, y: topY - photoHeight, width: colWidth, height: photoHeight)

                if let src = CGImageSourceCreateWithData(item.jpegData as CFData, nil),
                   let cgImage = CGImageSourceCreateImageAtIndex(src, 0, nil) {
                    ctx.draw(cgImage, in: imgRect)
                } else {
                    ctx.setFillColor(surfaceBg)
                    ctx.fill(imgRect)
                }

                drawText(ctx, "\(item.roomName) · \(item.stepLabel)", x: x, y: imgRect.minY - 14, size: 9.5, bold: true, color: ink)
                drawText(ctx, "\(item.capturedAtDisplay) · #\(item.sha256Prefix)", x: x, y: imgRect.minY - 27, size: 8, bold: false, color: muted)
                if let firstNote = item.damageNotes.first {
                    drawText(ctx, "Hasar: \(firstNote)", x: x, y: imgRect.minY - 40, size: 8, bold: true, color: pending)
                }
            }

            ctx.endPDFPage()
            index = endIdx
        }

        // Final page: Integrity Digest Appendix & Approval
        ctx.beginPDFPage(nil)
        drawText(ctx, "Parmak İzi Eki ve Onay Özeti", x: 44, y: a4Height - 54, size: 16, bold: true, color: navy)
        drawText(ctx, "Manifest SHA-256: \(input.manifestSha256)", x: 44, y: a4Height - 78, size: 8.5, bold: true, color: ink)
        drawText(ctx, "Onay Durumu: \(input.approvalSummary)", x: 44, y: a4Height - 98, size: 10.5, bold: false, color: ink)
        if let drift = input.clockDriftNote {
            drawText(ctx, "Saat Farkı Notu: \(drift)", x: 44, y: a4Height - 116, size: 9.5, bold: true, color: pending)
        }

        var lineY = a4Height - 146
        for (idx, item) in input.photos.prefix(32).enumerated() {
            if lineY < 175 { break }
            drawText(
                ctx,
                String(format: "%03d · %@ / %@ · %@ · %@", idx + 1, item.roomName, item.stepLabel, item.capturedAtDisplay, item.sha256Prefix),
                x: 44,
                y: lineY,
                size: 7.5,
                bold: false,
                color: muted
            )
            lineY -= 12
        }
        if input.photos.count > 32 {
            drawText(ctx, "... toplam \(input.photos.count) medya kaydı manifest özetine dahildir.", x: 44, y: max(lineY, 165), size: 8.5, bold: true, color: ink)
        }

        // TBK md. 335 / HMK md. 400 notice + optional wet-signature block (HMK md. 205/1)
        ctx.setFillColor(surfaceBg)
        ctx.fill(CGRect(x: 44, y: 44, width: a4Width - 88, height: 110))
        drawText(ctx, "İsteğe Bağlı Islak İmza (HMK md. 205/1) ve Mevzuat Hatırlatması", x: 56, y: 136, size: 9.5, bold: true, color: navy)
        drawText(ctx, "Fotoğraflar tarafların bilgisi dâhilinde çekilmiştir. Olağan yıpranma kiracıya yükletilemez (TBK md. 334);", x: 56, y: 120, size: 8.0, bold: false, color: muted)
        drawText(ctx, "tahliyede tespit edilen eksiklikler hemen yazılı bildirilmelidir (TBK md. 335; uyuşmazlıkta HMK md. 400).", x: 56, y: 108, size: 8.0, bold: false, color: muted)
        drawText(ctx, "Kiracı Ad Soyad / İmza: ________________________     Tarih: ___/___/20__", x: 56, y: 80, size: 9.0, bold: false, color: ink)
        drawText(ctx, "Kiraya Veren / Yetkili Ad Soyad / İmza: ________________________", x: 56, y: 58, size: 9.0, bold: false, color: ink)
        ctx.endPDFPage()
        ctx.closePDF()

        return data as Data
    }

    public static func makeSyntheticJpeg(width: Int = 800, height: Int = 600, seed: Int, quality: Double = 0.72) -> Data {
        let bytesPerRow = width * 4
        var pixels = [UInt8](repeating: 255, count: bytesPerRow * height)
        var state = UInt64(bitPattern: Int64(seed &* 6364136223846793005 &+ 1442695040888963407))
        for y in 0..<height {
            for x in 0..<width {
                // Mix smooth architectural blocks with realistic camera sensor grain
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

    private static func resolveEmbeddedFont(size: CGFloat, bold: Bool, serif: Bool = false) -> CTFont {
        let candidates: [String]
        if serif {
            candidates = bold ? ["source_serif_4_700", "source_serif_4_600"] : ["source_serif_4_600", "source_serif_4_700"]
        } else {
            candidates = bold ? ["inter_600", "inter_700"] : ["inter_400", "inter_500"]
        }
        for name in candidates {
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
        color: CGColor,
        serif: Bool = false
    ) {
        let font = resolveEmbeddedFont(size: size, bold: bold, serif: serif)
        let attrs: [CFString: Any] = [
            kCTFontAttributeName: font,
            kCTForegroundColorAttributeName: color
        ]
        let attributed = CFAttributedStringCreate(kCFAllocatorDefault, text as CFString, attrs as CFDictionary)!
        let line = CTLineCreateWithAttributedString(attributed)
        ctx.saveGState()
        ctx.textMatrix = .identity
        ctx.textPosition = CGPoint(x: x, y: y)
        CTLineDraw(line, ctx)
        ctx.restoreGState()
    }
}
