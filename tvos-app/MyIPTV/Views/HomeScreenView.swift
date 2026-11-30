import SwiftUI

// MARK: - Home Screen (Live TV Quick Access + Prehraj.to Hero & Continue Watching)

public struct HomeScreenView: View {
    @Environment(AppState.self) private var appState
    @State private var heroIndex: Int = 0

    public init() {}

    private var featuredCatalog: [CatalogMediaTitle] {
        Array(appState.trendingMoviesCatalog.prefix(6))
    }

    public var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 40) {
                if !featuredCatalog.isEmpty {
                    heroShowcaseSection
                        .focusSection()
                }

                if !appState.continueWatching.isEmpty {
                    continueWatchingShelf
                        .focusSection()
                }

                if !appState.visibleLiveChannels.isEmpty {
                    liveChannelsQuickShelf
                        .focusSection()
                }

                if !appState.trendingMoviesCatalog.isEmpty {
                    prehrajMoviesShelf
                        .focusSection()
                }

                if !appState.trendingSeriesCatalog.isEmpty {
                    prehrajSeriesShelf
                        .focusSection()
                }
            }
            .padding(.bottom, 88)
        }
        .onAppear {
            if let first = featuredCatalog.first {
                appState.ambientBackdropURL = first.background ?? first.poster
            }
        }
    }

    // MARK: - Prehraj.to Hero Spotlight

    private var heroShowcaseSection: some View {
        let hero = featuredCatalog[heroIndex % featuredCatalog.count]
        let isSaved = appState.isCatalogFavorite(hero)

        return HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    Text("PREHRAJ.TO TIPY")
                        .font(.system(size: 14, weight: .heavy))
                        .tracking(1.2)
                        .foregroundStyle(Color(red: 0.98, green: 0.78, blue: 0.30))

                    if appState.prehrajAccount.isPremium {
                        Text("👑 PREMIUM AKTÍVNE")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.green)
                    }
                }

                Text(hero.name.uppercased())
                    .font(.system(size: 60, weight: .black))
                    .lineLimit(2)
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.65), radius: 18, y: 6)

                HStack(spacing: 16) {
                    if let year = hero.year { Text(year) }
                    if let rating = hero.imdbRating {
                        Label("\(rating) IMDb", systemImage: "star.fill")
                            .foregroundStyle(.yellow)
                    }
                    Text(hero.genres.prefix(3).joined(separator: " • "))
                }
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(.white.opacity(0.78))

                if let desc = hero.descriptionText, !desc.isEmpty {
                    Text(desc)
                        .font(.system(size: 18))
                        .foregroundStyle(.white.opacity(0.80))
                        .lineLimit(3)
                        .frame(maxWidth: 740, alignment: .leading)
                }

                HStack(spacing: 16) {
                    Button {
                        appState.openStreamPicker(for: hero)
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "play.fill")
                            Text("Vybrať stream (Prehraj.to)")
                        }
                        .font(.system(size: 19, weight: .bold))
                    }
                    .buttonStyle(LiquidGlassPillButtonStyle(prominentViolet: true, horizontalPadding: 32, verticalPadding: 15))

                    Button {
                        appState.toggleCatalogFavorite(hero)
                    } label: {
                        Image(systemName: isSaved ? "star.fill" : "plus")
                            .font(.system(size: 19, weight: .bold))
                    }
                    .buttonStyle(LiquidGlassPillButtonStyle(isSelected: isSaved, horizontalPadding: 20, verticalPadding: 15))

                    if featuredCatalog.count > 1 {
                        Button {
                            withAnimation(.easeInOut(duration: 0.35)) {
                                heroIndex = (heroIndex + 1) % featuredCatalog.count
                                let next = featuredCatalog[heroIndex]
                                appState.ambientBackdropURL = next.background ?? next.poster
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
        .padding(.top, 54)
    }

    // MARK: - Continue Watching

    private var continueWatchingShelf: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("Pokračovať v sledovaní")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                Button {
                    appState.selectedTab = .library
                } label: {
                    Text("Knižnica ›")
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

    // MARK: - Live TV Quick Shelf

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
                    Text("EPG & Stanice ›")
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

    // MARK: - Prehraj.to Trending Movies & Series Shelves

    private var prehrajMoviesShelf: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("Populárne filmy • Prehraj.to")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                Button {
                    appState.selectedTab = .prehrajTo
                } label: {
                    Text("Otvoriť Prehraj.to ›")
                        .font(.system(size: 16, weight: .semibold))
                }
                .buttonStyle(LiquidGlassPillButtonStyle(horizontalPadding: 18, verticalPadding: 8))
            }
            .padding(.horizontal, 56)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 24) {
                    ForEach(appState.trendingMoviesCatalog.prefix(18)) { movie in
                        KodiCatalogPosterCard(titleItem: movie) {
                            appState.openStreamPicker(for: movie)
                        }
                    }
                }
                .padding(.horizontal, 56)
                .padding(.vertical, 14)
            }
        }
    }

    private var prehrajSeriesShelf: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Populárne seriály • Prehraj.to")
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(.white)
                .padding(.horizontal, 56)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 24) {
                    ForEach(appState.trendingSeriesCatalog.prefix(18)) { show in
                        KodiCatalogPosterCard(titleItem: show) {
                            appState.activeSeriesEpisodesTitle = show
                        }
                    }
                }
                .padding(.horizontal, 56)
                .padding(.vertical, 14)
            }
        }
    }
}

public struct LiveChannelQuickCard: View {
    @Environment(AppState.self) private var appState
    public let channel: MediaItem
    @State private var isFocused: Bool = false

    public init(channel: MediaItem) {
        self.channel = channel
    }

    public var body: some View {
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
