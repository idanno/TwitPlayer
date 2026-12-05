import Foundation

@main
struct APISmoke {
    static func main() async throws {
        let shows = try await TwitAPI.shared.shows()
        precondition(!shows.isEmpty)
        let page = try await TwitAPI.shared.episodes()
        precondition(!page.episodes.isEmpty)
        let show = shows.first { $0.label == "Windows Weekly" }!
        let filtered = try await TwitAPI.shared.episodes(showID: show.id)
        precondition(!filtered.episodes.isEmpty)
        print("PASS: \(shows.count) shows, \(page.episodes.count) recent episodes, \(filtered.episodes.count) Windows Weekly episodes")
        print("Latest public video: \(page.episodes.first { $0.video != nil }?.label ?? "none")")
    }
}
