import Foundation

@main
struct ModelTests {
    static func main() throws {
        let decoder = JSONDecoder()
        let episodeJSON = #"{"id":"1","label":"Example","episodeNumber":"42","memberOnly":false,"video_hd":null,"video_large":{"mediaUrl":"https://example.com/episode.mp4","runningTime":"01:00:00"}}"#
        let episode = try decoder.decode(Episode.self, from: Data(episodeJSON.utf8))
        precondition(episode.video?.mediaUrl?.pathExtension == "mp4", "Fall back to available video quality")
        let locked = try decoder.decode(Episode.self, from: Data(#"{"id":"2","label":"Members","memberOnly":true,"video_hd":null}"#.utf8))
        precondition(locked.video == nil && locked.memberOnly == true)
        precondition("<p>Tech &amp; news</p>".plainText == "Tech & news")
        print("PASS: media fallback, member-only episodes, HTML cleanup")
    }
}
