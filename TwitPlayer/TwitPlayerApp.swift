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
    let url: URL?
    var body: some View {
        GeometryReader { geometry in
            AsyncImage(url: url) { image in
                image.resizable().scaledToFit()
            } placeholder: {
                ZStack { TwitTheme.line; Image(systemName: "play.rectangle").font(.largeTitle).foregroundStyle(TwitTheme.muted) }
            }.frame(width: geometry.size.width, height: geometry.size.height)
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
    @State private var shows: [Show] = []
    @State private var error: String?
    @State private var loading = true
    @State private var archive = false
    private var filtered: [Show] {
        shows.filter { ($0.active == true) != archive }
    }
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
                            ArtworkView(url: show.coverArt?.url)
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
        .task { if shows.isEmpty { await load() } }
    }
    private func load() async {
        loading = true; error = nil
        defer { loading = false }
        do { shows = try await TwitAPI.shared.shows() }
        catch { self.error = "We couldn’t load the shows. Check your connection and try again." }
    }
}

struct EpisodesView: View {
    @Environment(\.appLayout) private var layout
    let title: String
    var showID: String? = nil
    @State private var episodes: [Episode] = []
    @State private var page = 1
    @State private var hasMore = true
    @State private var loading = false
    @State private var loaded = false
    @State private var error: String?
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 35) {
                PageHeading(eyebrow: showID == nil ? "Fresh from the network" : "The episode collection",
                            title: title.uppercased(), subtitle: "Great conversations. On your schedule.")
                LazyVGrid(columns: layout.episodeColumns, spacing: layout.gap) {
                    ForEach(episodes) { episode in
                        NavigationLink(value: episode) {
                            VStack(alignment: .leading, spacing: 0) {
                                ArtworkView(url: episode.heroImage?.url).aspectRatio(16 / 9, contentMode: .fit)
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
        .task { if !loaded { await load() } }
    }
    private func load() async {
        guard !loading else { return }
        loading = true; error = nil
        defer { loading = false }
        do {
            let response = try await TwitAPI.shared.episodes(showID: showID, page: page)
            let existing = Set(episodes.map(\.id))
            episodes += response.episodes.filter { !existing.contains($0.id) }
            hasMore = !response.episodes.isEmpty && page * 25 < response.count
            page += 1; loaded = true
        } catch { self.error = "We couldn’t load the episodes. Check your connection and try again." }
    }
}

struct EpisodeDetail: View {
    @Environment(\.appLayout) private var layout
    let episode: Episode
    @State private var playing = false
    var body: some View {
        ScrollView {
        layout.splitLayout {
            ArtworkView(url: episode.heroImage?.url).aspectRatio(16 / 9, contentMode: .fit).frame(width: layout.videoWidth)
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
