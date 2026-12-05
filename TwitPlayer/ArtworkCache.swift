import SwiftUI
import ImageIO

/// Loads each artwork once per display size and keeps it decoded, so grid cells don't re-fetch or re-decode.
final class ArtworkCache: @unchecked Sendable {
    static let shared = ArtworkCache()

    private let images = NSCache<NSString, UIImage>()
    private let session: URLSession = {
        let config = URLSessionConfiguration.default
        // Artwork is published with a one-year cache policy; keep more of it than the shared cache does.
        config.urlCache = URLCache(memoryCapacity: 16 << 20, diskCapacity: 64 << 20)
        return URLSession(configuration: config)
    }()

    private init() {
        images.totalCostLimit = 64 << 20
    }

    /// Display sizes are rounded up so nearby tile sizes share one decoded image.
    static func bucket(_ pixels: Int) -> Int { max(60, (pixels + 59) / 60 * 60) }

    func cached(_ url: URL, maxPixel: Int) -> UIImage? {
        images.object(forKey: key(url, maxPixel: maxPixel))
    }

    func load(_ url: URL, maxPixel: Int) async throws -> UIImage {
        if let image = cached(url, maxPixel: maxPixel) { return image }
        let (data, response) = try await session.data(from: url)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else { throw URLError(.badServerResponse) }
        let image = try await Self.decode(data, maxPixel: maxPixel)
        images.setObject(image, forKey: key(url, maxPixel: maxPixel), cost: Self.cost(of: image))
        return image
    }

    private func key(_ url: URL, maxPixel: Int) -> NSString { "\(maxPixel)|\(url.absoluteString)" as NSString }

    private static func cost(of image: UIImage) -> Int {
        guard let cgImage = image.cgImage else { return 1 }
        return cgImage.bytesPerRow * cgImage.height
    }

    private static func decode(_ data: Data, maxPixel: Int) async throws -> UIImage {
        try await Task.detached(priority: .userInitiated) {
            let source = CGImageSourceCreateWithData(data as CFData, [kCGImageSourceShouldCache: false] as CFDictionary)
            let options = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceShouldCacheImmediately: true,
                kCGImageSourceThumbnailMaxPixelSize: maxPixel
            ] as CFDictionary
            guard let source, let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options) else {
                throw URLError(.cannotDecodeContentData)
            }
            return UIImage(cgImage: image)
        }.value
    }
}
