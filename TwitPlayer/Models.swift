import Foundation

struct Artwork: Decodable, Hashable {
    let url: URL?
    let width: Int?
    let height: Int?
    let derivatives: [String: String?]?

    /// The smallest published size that still fills `pixels` across, or the original when none does.
    func url(fillingWidth pixels: CGFloat) -> URL? {
        guard let url, let width, let height, width > 0, height > 0 else { return url }
        let aspect = Double(width) / Double(height)
        let sizes = (derivatives ?? [:]).compactMap { name, value -> (width: Double, url: URL)? in
            // Sizes are named like "twit_album_art_600x600"; keep the original aspect so banner crops are never used.
            let dimensions = name.split(separator: "_").last?.split(separator: "x") ?? []
            guard dimensions.count == 2, let w = Double(dimensions[0]), let h = Double(dimensions[1]), h > 0,
                  abs(w / h - aspect) < 0.05, let candidate = value.flatMap({ URL(string: $0) }) else { return nil }
            return (w, candidate)
        }
        return sizes.filter { $0.width >= Double(pixels) }.min { $0.width < $1.width }?.url ?? url
    }
}
struct Show: Decodable, Identifiable, Hashable {
    let id: String
    let label: String
    let tagLine: String?
    let active: Bool?
    let coverArt: Artwork?
}
struct Media: Decodable, Hashable {
    let mediaUrl: URL?
    let runningTime: String?

    private enum CodingKeys: String, CodingKey { case mediaUrl, runningTime }

    init(from decoder: Decoder) throws {
        // The API schema types video_large and video_small as string|null, not as objects like video_hd.
        if let source = try? decoder.singleValueContainer().decode(String.self) {
            mediaUrl = source.isEmpty ? nil : URL(string: source)
            runningTime = nil
            return
        }
        let container = try decoder.container(keyedBy: CodingKeys.self)
        mediaUrl = try container.decodeIfPresent(URL.self, forKey: .mediaUrl)
        runningTime = try container.decodeIfPresent(String.self, forKey: .runningTime)
    }
}
struct Episode: Decodable, Identifiable, Hashable {
    let id: String
    let label: String
    let episodeNumber: String?
    let airingDate: String?
    let teaser: String?
    let heroImage: Artwork?
    let memberOnly: Bool?
    let video_hd: Media?
    let video_large: Media?
    let video_small: Media?
    var video: Media? { [video_hd, video_large, video_small].compactMap { $0 }.first { $0.mediaUrl != nil } }
    var dateLabel: String { String((airingDate ?? "").prefix(10)) }
}
struct ShowsResponse: Decodable { let shows: [Show]; let count: Int }
struct EpisodesResponse: Decodable { let episodes: [Episode]; let count: Int }

extension String {
    var plainText: String {
        replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
            .replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&#039;", with: "'")
            .replacingOccurrences(of: "&nbsp;", with: " ")
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
