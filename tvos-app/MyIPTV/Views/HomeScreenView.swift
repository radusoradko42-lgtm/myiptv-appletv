import SwiftUI

// MARK: - Home Screen (Liquid Glass Hero + Live TV Quick Shelf + Continue Watching + VOD)

public struct HomeScreenView: View {
    @Environment(AppState.self) private var appState
    @State private var heroIndex: Int = 0

    public init() {}

    private var featuredItems: [MediaItem] {
        let pool = !appState.movies.isEmpty ? appState.movies : (!appState.series.isEmpty ? appState.series : appState.liveChannels)
        return Array(pool.prefix(5))
    }

    public var body: some View {
        if appState.isSyncing && appState.liveChannels.isEmpty && appState.movies.isEmpty {
            VStack(spacing: 20) {
                Spacer()
                ProgressView()
                    .scaleEffect(1.5)
                    .tint(BrandTheme.accentViolet)
                Text(appState.syncStatusMessage.isEmpty ? "Synchronizujem tvoj Xtream účet…" : appState.syncStatusMessage)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.85))
                Spacer()
            }
        } else if featuredItems.isEmpty {
            VStack(spacing: 20) {
                Spacer()
                Image(systemName: "tv.and.mediabox")
                    .font(.system(size: 56))
                    .foregroundStyle(BrandTheme.accentViolet)
                Text("Žiadne položky v playliste")
                    .font(.title2.bold())
                    .foregroundStyle(.white)
                Button {
                    Task { await appState.syncAllEnabledProviders() }
                } label: {
                    Label("Obnoviť playlist", systemImage: "arrow.clockwise")
                }
                .buttonStyle(LiquidGlassPillButtonStyle(prominentViolet: true))
                Spacer()
            }
        } else {
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 42) {
                    heroShowcaseSection
                        .focusSection()

                    if !appState.continueWatching.isEmpty {
                        continueWatchingShelf
                            .focusSection()
                    }

                    if !appState.visibleLiveChannels.isEmpty {
                        liveChannelsQuickShelf
                            .focusSection()
                    }

                    if !appState.visibleMovies.isEmpty {
                        moviesShelf
                            .focusSection()
                    }
                }
                .padding(.bottom, 90)
            }
            .onAppear {
                if let first = featuredItems.first {
                    appState.ambientBackdropURL = first.backdropURL ?? first.posterURL
                }
            }
        }
    }

    // MARK: - Full-Bleed Liquid Glass Hero Section

    private var heroShowcaseSection: some View {
        let hero = featuredItems[heroIndex % featuredItems.count]
        let inWatchlist = appState.isInWatchlist(hero)

        return HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 14) {
                Text(hero.providerName)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(BrandTheme.accentCyan)

                Text(hero.title.uppercased())
                    .font(.system(size: 62, weight: .black))
                    .lineLimit(2)
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.65), radius: 18, y: 6)

                HStack(spacing: 16) {
                    if let year = hero.year { Text(year) }
                    if let duration = hero.formattedDuration { Text(duration) }
                    if let rating = hero.rating, rating > 0 {
                        Label(String(format: "%.1f", rating), systemImage: "star.fill")
                            .foregroundStyle(.yellow)
                    }
                    Text(hero.genres.prefix(2).joined(separator: " • "))
                }
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(.white.opacity(0.78))

                if !hero.synopsis.isEmpty {
                    Text(hero.synopsis)
                        .font(.system(size: 19))
                        .foregroundStyle(.white.opacity(0.80))
                        .lineLimit(3)
                        .frame(maxWidth: 720, alignment: .leading)
                }

                HStack(spacing: 16) {
                    Button {
                        appState.play(hero)
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "play.fill")
                            Text("Prehrať")
                        }
                        .font(.system(size: 20, weight: .bold))
                    }
                    .buttonStyle(
                        LiquidGlassPillButtonStyle(
                            prominentViolet: true,
                            horizontalPadding: 34,
                            verticalPadding: 15
                        )
                    )

                    if hero.kind != .live {
                        Button {
                            appState.activeDetailItem = hero
                        } label: {
                            Text("Detail")
                                .font(.system(size: 19, weight: .semibold))
                        }
                        .buttonStyle(LiquidGlassPillButtonStyle(horizontalPadding: 28, verticalPadding: 15))
                    }

                    Button {
                        appState.toggleWatchlist(hero)
                    } label: {
                        Image(systemName: inWatchlist ? "checkmark" : "plus")
                            .font(.system(size: 19, weight: .bold))
                    }
                    .buttonStyle(LiquidGlassPillButtonStyle(isSelected: inWatchlist, horizontalPadding: 20, verticalPadding: 15))

                    if featuredItems.count > 1 {
                        Button {
                            withAnimation(.easeInOut(duration: 0.35)) {
                                heroIndex = (heroIndex + 1) % featuredItems.count
                                let next = featuredItems[heroIndex]
                                appState.ambientBackdropURL = next.backdropURL ?? next.posterURL
                            }
                        } label: {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 18, weight: .bold))
                        }
                        .buttonStyle(LiquidGlassPillButtonStyle(horizontalPadding: 18, verticalPadding: 15))
                    }
                }
                .padding(.top, 8)
            }

            Spacer()
        }
        .padding(.horizontal, 56)
        .padding(.top, 64)
    }

    // MARK: - Continue Watching Row

    private var continueWatchingShelf: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("Rozpozerané (Continue watching)")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                Button {
                    appState.selectedTab = .library
                } label: {
                    Text("Všetko ›")
                        .font(.system(size: 16, weight: .semibold))
                }
                .buttonStyle(LiquidGlassPillButtonStyle(horizontalPadding: 18, verticalPadding: 8))
            }
            .padding(.horizontal, 56)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 24) {
                    ForEach(appState.continueWatching.prefix(15)) { progress in
                        ContinueWatchingCardView(entry: progress)
                    }
                }
                .padding(.horizontal, 56)
                .padding(.vertical, 14)
            }
        }
    }

    // MARK: - Quick Live TV Channels Shelf

    private var liveChannelsQuickShelf: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("Živé TV vysielanie")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                Button {
                    appState.selectedTab = .liveTV
                } label: {
                    Text("EPG Program ›")
                        .font(.system(size: 16, weight: .semibold))
                }
                .buttonStyle(LiquidGlassPillButtonStyle(horizontalPadding: 18, verticalPadding: 8))
            }
            .padding(.horizontal, 56)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 22) {
                    ForEach(appState.visibleLiveChannels.prefix(20)) { channel in
                        LiveChannelQuickCard(channel: channel)
                    }
                }
                .padding(.horizontal, 56)
                .padding(.vertical, 14)
            }
        }
    }

    // MARK: - New Movies Shelf

    private var moviesShelf: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("Nové filmy u poskytovateľa")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                Button {
                    appState.selectedTab = .movies
                } label: {
                    Text("Katalóg ›")
                        .font(.system(size: 16, weight: .semibold))
                }
                .buttonStyle(LiquidGlassPillButtonStyle(horizontalPadding: 18, verticalPadding: 8))
            }
            .padding(.horizontal, 56)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 26) {
                    ForEach(appState.visibleMovies.prefix(20)) { movie in
                        MoviePosterCardView(item: movie)
                    }
                }
                .padding(.horizontal, 56)
                .padding(.vertical, 16)
            }
        }
    }
}

private struct LiveChannelQuickCard: View {
    @Environment(AppState.self) private var appState
    let channel: MediaItem
    @State private var isFocused: Bool = false

    var body: some View {
        Button {
            appState.play(channel)
        } label: {
            HStack(spacing: 16) {
                ArtworkImageView(urlString: channel.posterURL, contentMode: .fit)
                    .frame(width: 68, height: 68)
                    .padding(8)
                    .background(Color.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                VStack(alignment: .leading, spacing: 6) {
                    Text(channel.title)
                        .font(.system(size: 19, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text(channel.genres.first ?? "Live TV")
                        .font(.system(size: 14))
                        .foregroundStyle(.white.opacity(0.60))
                        .lineLimit(1)
                    if channel.tvArchiveEnabled {
                        Text("↺ TV Archív")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(BrandTheme.accentCyan)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(16)
            .frame(width: 320, height: 108)
            .background(LiquidGlassBackground(cornerRadius: 20, isFocused: isFocused))
        }
        .buttonStyle(
            LiquidGlassCardButtonStyle(cornerRadius: 20) { focused in
                isFocused = focused
            }
        )
    }
}
