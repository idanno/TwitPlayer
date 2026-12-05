import SwiftUI
import AVKit

@MainActor
final class Playback: ObservableObject {
    let player = AVPlayer()
    @Published var error: String?
    private var observation: NSKeyValueObservation?
    private var failureObserver: NSObjectProtocol?
    private var timeObserver: Any?
    private var resumeKey: String?

    init() {
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
        timeObserver = player.addPeriodicTimeObserver(forInterval: CMTime(seconds: 10, preferredTimescale: 600), queue: .main) { [weak self] _ in
            Task { @MainActor in self?.savePosition() }
        }
    }
    func play(_ url: URL, episodeID: String) {
        stop()
        error = nil
        resumeKey = "resume.\(episodeID)"
        let item = AVPlayerItem(url: url)
        observation = item.observe(\.status, options: [.new]) { [weak self] item, _ in
            Task { @MainActor in
                guard let self, self.player.currentItem === item else { return }
                if item.status == .failed { self.error = "This video could not be played. The source may be unavailable. Please try again." }
            }
        }
        failureObserver = NotificationCenter.default.addObserver(forName: .AVPlayerItemFailedToPlayToEndTime, object: item, queue: .main) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.player.currentItem === item else { return }
                self.error = "Playback was interrupted. Please try again."
            }
        }
        player.replaceCurrentItem(with: item)
        if let key = resumeKey {
            let seconds = UserDefaults.standard.double(forKey: key)
            if seconds > 0 { player.seek(to: CMTime(seconds: seconds, preferredTimescale: 600)) }
        }
        player.play()
    }
    func savePosition() {
        guard let key = resumeKey else { return }
        let seconds = player.currentTime().seconds
        let duration = player.currentItem?.duration.seconds ?? .nan
        guard seconds.isFinite, seconds > 0 else { return }
        UserDefaults.standard.set(duration.isFinite && duration - seconds < 20 ? 0 : seconds, forKey: key)
    }
    func stop() {
        savePosition()
        player.pause()
        observation = nil
        if let failureObserver { NotificationCenter.default.removeObserver(failureObserver) }
        failureObserver = nil
        player.replaceCurrentItem(with: nil)
        resumeKey = nil
    }
    deinit {
        if let timeObserver { player.removeTimeObserver(timeObserver) }
        if let failureObserver { NotificationCenter.default.removeObserver(failureObserver) }
    }
}

struct NativePlayer: UIViewControllerRepresentable {
    let player: AVPlayer
    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let controller = AVPlayerViewController()
        controller.player = player
        return controller
    }
    func updateUIViewController(_ controller: AVPlayerViewController, context: Context) {
        controller.player = player
    }
}

struct FullscreenPlayer: View {
    let player: AVPlayer
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NativePlayer(player: player).ignoresSafeArea()
            #if os(iOS)
            .overlay(alignment: .topLeading) {
                Button { dismiss() } label: {
                    Label("Close", systemImage: "xmark")
                        .font(.headline).padding(12)
                        .background(.ultraThinMaterial, in: Capsule())
                }.buttonStyle(.plain).padding()
            }
            #endif
    }
}

struct EpisodePlayer: View {
    let episode: Episode
    @StateObject private var playback = Playback()
    var body: some View {
        ZStack {
            FullscreenPlayer(player: playback.player)
            if let error = playback.error {
                VStack(spacing: 24) {
                    Text(error).multilineTextAlignment(.center)
                    Button("Try again") { start() }
                }.padding(AppLayout.isTV ? 60 : 24).background(.ultraThinMaterial)
            }
        }
        .onAppear { start() }
        .onDisappear { playback.stop() }
    }
    private func start() {
        if let url = episode.video?.mediaUrl { playback.play(url, episodeID: episode.id) }
    }
}
