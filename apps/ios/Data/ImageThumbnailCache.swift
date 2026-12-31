import Foundation
import ImageIO
import SwiftUI
import UIKit

/// Downsamples and caches local inspection photos off the main thread so SwiftUI
/// drag gestures and grids never decode full 12-48 MP JPEGs synchronously on @MainActor.
public final class MediaThumbnailCache: @unchecked Sendable {
    public static let shared = MediaThumbnailCache()
    private let cache = NSCache<NSString, UIImage>()

    private init() {
        cache.countLimit = 80
        cache.totalCostLimit = 48 * 1024 * 1024
    }

    public func cachedImage(for key: String) -> UIImage? {
        cache.object(forKey: key as NSString)
    }

    public func removeAll() {
        cache.removeAllObjects()
    }

    public func loadThumbnail(fileURL: URL, maxPixelSize: Int = 900) async -> UIImage? {
        let key = "\(fileURL.path)#\(maxPixelSize)"
        if let hit = cache.object(forKey: key as NSString) {
            return hit
        }
        let decoded: UIImage? = await Task.detached(priority: .userInitiated) {
            Self.decodeDownsampled(fileURL: fileURL, maxPixelSize: maxPixelSize)
        }.value
        if let decoded {
            let cost = Int(decoded.size.width * decoded.size.height * decoded.scale * decoded.scale * 4)
            cache.setObject(decoded, forKey: key as NSString, cost: max(cost, 1))
        }
        return decoded
    }

    public static func decodeDownsampled(fileURL: URL, maxPixelSize: Int) -> UIImage? {
        guard FileManager.default.fileExists(atPath: fileURL.path),
              let src = CGImageSourceCreateWithURL(fileURL as CFURL, nil)
        else { return nil }
        let opts: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: max(64, maxPixelSize)
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary) else {
            return nil
        }
        return UIImage(cgImage: cgImage)
    }

    public static func extractImageDimensions(from data: Data) -> (width: Int, height: Int) {
        guard let src = CGImageSourceCreateWithData(data as CFData, nil),
              let props = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [CFString: Any],
              let w = props[kCGImagePropertyPixelWidth] as? Int,
              let h = props[kCGImagePropertyPixelHeight] as? Int,
              w > 0, h > 0
        else { return (1200, 900) }
        let orientation = (props[kCGImagePropertyOrientation] as? UInt32) ?? 1
        if orientation >= 5 && orientation <= 8 {
            return (h, w)
        }
        return (w, h)
    }
}

public struct AsyncMediaImageView: View {
    let fileURL: URL?
    let maxPixelSize: Int
    @State private var image: UIImage?

    public init(fileURL: URL?, maxPixelSize: Int = 900) {
        self.fileURL = fileURL
        self.maxPixelSize = maxPixelSize
        if let url = fileURL {
            let key = "\(url.path)#\(maxPixelSize)"
            _image = State(initialValue: MediaThumbnailCache.shared.cachedImage(for: key))
        }
    }

    public var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Color.clear
            }
        }
        .task(id: fileURL?.path ?? "") {
            guard let url = fileURL else {
                image = nil
                return
            }
            image = await MediaThumbnailCache.shared.loadThumbnail(fileURL: url, maxPixelSize: maxPixelSize)
        }
    }
}
