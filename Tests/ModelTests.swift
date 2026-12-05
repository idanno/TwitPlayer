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
        // The API schema types video_large and video_small as string|null, unlike video_hd.
        let legacy = try decoder.decode(Episode.self, from: Data(#"{"id":"3","label":"Legacy","video_hd":null,"video_large":"https://example.com/large.mp4"}"#.utf8))
        precondition(legacy.video?.mediaUrl?.lastPathComponent == "large.mp4", "Accept a plain-string media entry")
        let cover = try decoder.decode(Artwork.self, from: Data(#"{"url":"https://example.com/aby2400.jpg","width":2048,"height":2048,"derivatives":{"thumbnail":"https://example.com/thumb.jpg","twit_album_art_300x300":"https://example.com/300.jpg","twit_album_art_600x600":"https://example.com/600.jpg","twit_album_art_1400x1400":"https://example.com/1400.jpg","twit_slideshow_800x200":"https://example.com/banner.jpg"}}"#.utf8))
        precondition(cover.url(fillingWidth: 390)?.lastPathComponent == "600.jpg", "Smallest size that fills the tile")
        precondition(cover.url(fillingWidth: 700)?.lastPathComponent == "1400.jpg")
        precondition(cover.url(fillingWidth: 2000)?.lastPathComponent == "aby2400.jpg", "Fall back to the original when no size fills")
        let hero = try decoder.decode(Artwork.self, from: Data(#"{"url":"https://example.com/hero.jpg","width":1920,"height":1080,"derivatives":{"twit_thumb_720x405":"https://example.com/720.jpg","twit_slideshow_1600x400":"https://example.com/banner.jpg","twit_slideshow_600x450":"https://example.com/square.jpg"}}"#.utf8))
        precondition(hero.url(fillingWidth: 420)?.lastPathComponent == "720.jpg")
        precondition(hero.url(fillingWidth: 1300)?.lastPathComponent == "hero.jpg", "Never substitute a cropped banner")
        let undimensioned = try decoder.decode(Artwork.self, from: Data(#"{"url":"https://example.com/old.jpg","derivatives":{"twit_album_art_300x300":null}}"#.utf8))
        precondition(undimensioned.url(fillingWidth: 400)?.lastPathComponent == "old.jpg", "Missing dimensions use the original; null sizes are tolerated")
        precondition("<p>Tech &amp; news</p>".plainText == "Tech & news")
        print("PASS: media fallback, plain-string media, member-only episodes, artwork sizing, HTML cleanup")
    }
}
