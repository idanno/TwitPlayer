import SwiftUI

@main
struct TwitPlayerApp: App {
    var body: some Scene {
        WindowGroup { PlayerRootView() }
    }
}

struct PlayerRootView: View {
    @State private var selectedTab = 0
    var body: some View {
            TabView(selection: $selectedTab) {
                NavigationStack { AdaptiveContainer { EpisodesView(title: "Latest episodes") } }
                    .tabItem { Label("Latest", systemImage: "play.rectangle") }.tag(0)
                NavigationStack { AdaptiveContainer { ShowsView() } }
                    .tabItem { Label("Shows", systemImage: "square.grid.2x2") }.tag(1)
                AdaptiveContainer { SettingsView() }.tabItem { Label("Settings", systemImage: "gearshape") }.tag(2)
            }
            .tint(TwitTheme.sky)
            .preferredColorScheme(.dark)
            .buttonStyle(NetworkButtonStyle())
            #if DEBUG
            .onAppear {
                if let tab = ProcessInfo.processInfo.environment["TWIT_PREVIEW_TAB"].flatMap(Int.init), (0...2).contains(tab) {
                    selectedTab = tab
                }
            }
            #endif
            .background(TwitTheme.background.ignoresSafeArea())
    }
}

struct ArtworkView: View {
    let artwork: Artwork?
    @Environment(\.displayScale) private var displayScale
    @State private var image: UIImage?
    @State private var failed = false
    var body: some View {
        GeometryReader { geometry in
            let side = max(geometry.size.width, geometry.size.height) * displayScale
            let maxPixel = side > 0 ? ArtworkCache.bucket(Int(side.rounded(.up))) : 0
            ZStack {
                TwitTheme.line
                if let image {
                    Image(uiImage: image).resizable().scaledToFit()
                } else {
                    Image(systemName: failed ? "wifi.exclamationmark" : "play.rectangle")
                        .font(.largeTitle).foregroundStyle(TwitTheme.muted)
                }
            }.frame(width: geometry.size.width, height: geometry.size.height)
                .task(id: maxPixel) {
                    guard maxPixel > 0, let url = artwork?.url(fillingWidth: CGFloat(maxPixel)) else { return }
                    failed = false
                    do { image = try await ArtworkCache.shared.load(url, maxPixel: maxPixel) }
                    catch { failed = true }
                }
        }
    }
}

struct FailureView: View {
    let message: String
    let retry: () -> Void
    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "wifi.exclamationmark").font(.largeTitle)
            Text(message).multilineTextAlignment(.center)
            Button("Try again", action: retry)
        }.padding(50)
    }
}

struct ShowsView: View {
    @Environment(\.appLayout) private var layout
    @Environment(\.scenePhase) private var scenePhase
    @State private var shows: [Show] = []
    @State private var error: String?
    @State private var loading = true
    @State private var loadedAt: Date?
    @State private var archive = false
    private var filtered: [Show] {
        shows.filter { ($0.active == true) != archive }
    }
    private var isStale: Bool { loadedAt.map { Date().timeIntervalSince($0) > TwitAPI.cacheLifetime } ?? true }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 35) {
                layout.controlsLayout {
                    PageHeading(eyebrow: archive ? "The archive" : "The TWiT network",
                                title: archive ? "FROM THE ARCHIVES" : "FIND YOUR NEXT FAVORITE.",
                                subtitle: archive ? "Classic conversations from retired shows." : "Technology. Conversations. People you trust.")
                    Button(archive ? "Current shows" : "Retired shows") { archive.toggle() }
                }
                if loading { ProgressView("Loading shows…") }
                if let error { FailureView(message: error) { Task { await load() } } }
                LazyVGrid(columns: layout.showColumns, spacing: layout.gap) {
                    ForEach(filtered) { show in
                        NavigationLink(value: show) {
                            ArtworkView(artwork: show.coverArt)
                                .aspectRatio(1, contentMode: .fit)
                                .background(TwitTheme.surface)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        }.accessibilityLabel(show.label)
                            .accessibilityHint("Browse episodes")
                            .artworkButton()
                    }
                }
                if !loading && error == nil && filtered.isEmpty { Text("No shows found.") }
            }.pagePadding(layout)
        }
        .networkPage()
        .navigationDestination(for: Show.self) { show in AdaptiveContainer { EpisodesView(title: show.label, showID: show.id) } }
        .task { if isStale { await load() } }
        .refreshable { await load() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active && isStale { Task { await load() } }
        }
    }
    private func load() async {
        loading = true; error = nil
        defer { loading = false }
        do { shows = try await TwitAPI.shared.shows(); loadedAt = Date() }
        catch { self.error = "We couldn’t load the shows. \(error.loadFailureHint)" }
    }
}

struct EpisodesView: View {
    @Environment(\.appLayout) private var layout
    @Environment(\.scenePhase) private var scenePhase
    let title: String
    var showID: String? = nil
    @State private var episodes: [Episode] = []
    @State private var page = 1
    @State private var hasMore = true
    @State private var loading = false
    @State private var loadedAt: Date?
    @State private var error: String?
    private var isStale: Bool { loadedAt.map { Date().timeIntervalSince($0) > TwitAPI.cacheLifetime } ?? true }
    /// A list still on its first page refreshes in place; deeper paging is left where the viewer is.
    private var refreshesOnReturn: Bool { page <= 2 }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 35) {
                PageHeading(eyebrow: showID == nil ? "Fresh from the network" : "The episode collection",
                            title: title.uppercased(), subtitle: "Great conversations. On your schedule.")
                LazyVGrid(columns: layout.episodeColumns, spacing: layout.gap) {
                    ForEach(episodes) { episode in
                        NavigationLink(value: episode) {
                            VStack(alignment: .leading, spacing: 0) {
                                ArtworkView(artwork: episode.heroImage).aspectRatio(16 / 9, contentMode: .fit)
                                VStack(alignment: .leading, spacing: 12) {
                                    Text("EPISODE \(episode.episodeNumber ?? "—")")
                                        .font(.adaptive(15, .caption).bold()).tracking(1.7).foregroundStyle(TwitTheme.muted)
                                    Text(episode.label).font(.adaptive(26, .headline).bold())
                                        .lineLimit(AppLayout.isTV ? 2 : nil)
                                        .frame(minHeight: AppLayout.isTV ? 66 : 0, alignment: .topLeading)
                                    Rectangle().fill(TwitTheme.line).frame(height: 1)
                                    Text("\(episode.dateLabel)  ·  \(episode.video?.runningTime ?? "Video unavailable")")
                                        .font(.adaptive(18, .caption)).foregroundStyle(TwitTheme.muted)
                                }.padding(22)
                            }.frame(maxWidth: .infinity).background(TwitTheme.surface).foregroundStyle(TwitTheme.text)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        }.artworkButton()
                    }
                }
                if let error { FailureView(message: error) { Task { await load() } } }
                if loading { ProgressView("Loading episodes…") }
                else if hasMore { Button(episodes.isEmpty ? "Find more episodes" : "Load more") { Task { await load() } } }
                else if episodes.isEmpty { Text("No episodes are available for this show.") }
            }.pagePadding(layout)
        }
        .networkPage()
        .navigationDestination(for: Episode.self) { episode in AdaptiveContainer { EpisodeDetail(episode: episode) } }
        .task { if refreshesOnReturn && isStale { await load(replacing: true) } }
        .refreshable { await load(replacing: true) }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active && refreshesOnReturn && isStale { Task { await load(replacing: true) } }
        }
    }
    private func load(replacing: Bool = false) async {
        guard !loading else { return }
        loading = true; error = nil
        defer { loading = false }
        do {
            let response = try await TwitAPI.shared.episodes(showID: showID, page: replacing ? 1 : page)
            let fresh = response.episodes
            let existing = Set(episodes.map(\.id))
            episodes = replacing ? fresh : episodes + fresh.filter { !existing.contains($0.id) }
            page = replacing ? 2 : page + 1
            hasMore = !fresh.isEmpty && (page - 1) * TwitAPI.episodePageSize < response.count
            loadedAt = Date()
        } catch { self.error = "We couldn’t load the episodes. \(error.loadFailureHint)" }
    }
}

struct EpisodeDetail: View {
    @Environment(\.appLayout) private var layout
    let episode: Episode
    @State private var playing = false
    var body: some View {
        ScrollView {
        layout.splitLayout {
            ArtworkView(artwork: episode.heroImage).aspectRatio(16 / 9, contentMode: .fit).frame(width: layout.videoWidth)
                .background(TwitTheme.navy).clipShape(RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 25) {
                Text("EPISODE \(episode.episodeNumber ?? "")  /  \(episode.dateLabel)").font(.adaptive(18, .caption).bold()).tracking(2).foregroundStyle(TwitTheme.muted)
                Text(episode.label).font(.adaptive(48, .largeTitle).weight(.heavy))
                Text((episode.teaser ?? "").plainText).font(AppLayout.isTV ? .system(size: 27, design: .serif) : .body).foregroundStyle(TwitTheme.muted).lineLimit(AppLayout.isTV ? 5 : nil)
                if episode.video?.mediaUrl != nil {
                    Button { playing = true } label: { Label("Watch episode", systemImage: "play.fill") }
                        .buttonStyle(NetworkButtonStyle(prominent: true))
                } else {
                    Text(episode.memberOnly == true ? "This episode requires Club TWiT. Member sign-in is not available in this version." : "No public video is available for this episode.")
                        .foregroundStyle(.secondary)
                }
            }.frame(maxWidth: 700, alignment: .leading)
        }.pagePadding(layout)
        }.networkPage()
        .fullScreenCover(isPresented: $playing) { EpisodePlayer(episode: episode) }
    }
}
