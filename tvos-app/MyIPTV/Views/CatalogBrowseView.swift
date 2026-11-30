import SwiftUI

// MARK: - Sports (Live TV) & Library (Continue Watching + My List + Prehraj.to History)

public struct CatalogBrowseView: View {
    @Environment(AppState.self) private var appState
    public let mode: MainTab

    private let liveGridColumns = Array(repeating: GridItem(.flexible(), spacing: 24), count: 4)
    private let posterGridColumns = Array(repeating: GridItem(.flexible(), spacing: 26), count: 5)

    public init(mode: MainTab) {
        self.mode = mode
    }

    public var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 30) {
                Text(mode.localizedTitle)
                    .font(.system(size: 46, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 56)

                if mode == .sports {
                    sportsSection
                } else {
                    librarySection
                }
            }
            .padding(.top, 18)
            .padding(.bottom, 80)
        }
    }

    private var sportsSection: some View {
        Group {
            if appState.sportsLiveChannels.isEmpty {
                VStack(spacing: 14) {
                    Image(systemName: "sportscourt")
                        .font(.system(size: 46))
                        .foregroundStyle(.white.opacity(0.45))
                    Text("V tvojom Live TV playliste neboli nájdené žiadne športové stanice.")
                        .foregroundStyle(.white.opacity(0.68))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 80)
            } else {
                LazyVGrid(columns: liveGridColumns, spacing: 24) {
                    ForEach(appState.sportsLiveChannels) { channel in
                        LiveChannelQuickCard(channel: channel)
                    }
                }
                .padding(.horizontal, 56)
                .focusSection()
            }
        }
    }

    private var librarySection: some View {
        VStack(alignment: .leading, spacing: 34) {
            if !appState.continueWatching.isEmpty {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Pokračovať v sledovaní")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 56)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 24) {
                            ForEach(appState.continueWatching) { entry in
                                ContinueWatchingCardView(entry: entry)
                            }
                        }
                        .padding(.horizontal, 56)
                        .padding(.vertical, 12)
                    }
                }
                .focusSection()
            }

            if !appState.savedCatalogFavorites.isEmpty {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Môj zoznam (Prehraj.to)")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 56)

                    LazyVGrid(columns: posterGridColumns, spacing: 30) {
                        ForEach(appState.savedCatalogFavorites) { fav in
                            KodiCatalogPosterCard(titleItem: fav) {
                                if fav.type == "series" {
                                    appState.activeSeriesEpisodesTitle = fav
                                } else {
                                    appState.openStreamPicker(for: fav)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 56)
                }
                .focusSection()
            }

            if !appState.prehrajWatchedHistory.isEmpty {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Naposledy prehraté súbory z Prehraj.to")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 56)

                    LazyVStack(spacing: 12) {
                        ForEach(appState.prehrajWatchedHistory.prefix(20)) { stream in
                            KodiTwoLineStreamRowButton(
                                stream: stream,
                                isPremiumAccount: appState.prehrajAccount.isPremium
                            ) {
                                Task { try? await appState.playPrehrajStream(stream) }
                            }
                        }
                    }
                    .padding(.horizontal, 56)
                }
                .focusSection()
            }

            if appState.continueWatching.isEmpty && appState.savedCatalogFavorites.isEmpty && appState.prehrajWatchedHistory.isEmpty {
                VStack(spacing: 14) {
                    Image(systemName: "bookmark.slash")
                        .font(.system(size: 46))
                        .foregroundStyle(.white.opacity(0.42))
                    Text("Knižnica je zatiaľ prázdna — spusti film alebo seriál v sekcii Prehraj.to.")
                        .foregroundStyle(.white.opacity(0.68))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 80)
            }
        }
    }
}
