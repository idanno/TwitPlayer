import Foundation

struct Artwork: Decodable, Hashable {
    let url: URL?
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
