import SwiftUI

// MARK: - Home Screen (Full-Bleed Hero Banner + "Continue watching" + "New at your providers")

public struct HomeScreenView: View {
    @Environment(AppState.self) private var appState
    @State private var heroIndex: Int = 0

    public init() {}

    private var featuredItems: [MediaItem] {
        Array(appState.movies.prefix(3))
    }

    private var currentHero: MediaItem {
        guard !featuredItems.isEmpty else { return DemoCatalog.movies[0] }
        return featuredItems[heroIndex % featuredItems.count]
    }

    public var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 46) {
                heroShowcaseSection

                if !appState.continueWatching.isEmpty {
                    continueWatchingShelf
                }

                newAtProvidersShelf
            }
            .padding(.bottom, 90)
        }
        .onAppear {
            appState.ambientBackdropURL = currentHero.backdropURL
        }
    }

    // MARK: - Full-Bleed Hero Section (Screenshot 2 Inspiration)

    private var heroShowcaseSection: some View {
        let hero = currentHero
        let inWatchlist = appState.isInWatchlist(hero)

        return HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 16) {
                Text("Trending movies")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(.white.opacity(0.75))

                Text(hero.title.uppercased())
                    .font(.system(size: 76, weight: .black, design: .default))
                    .tracking(2)
                    .foregroundStyle(.white)

                HStack(spacing: 18) {
                    if let year = hero.year {
                        Text(year)
                    }
                    if let duration = hero.formattedDuration {
                        Text(duration)
                    }
                    Text(hero.genres.joined(separator: ", "))
                }
                .font(.system(size: 19, weight: .medium))
                .foregroundStyle(.white.opacity(0.78))

                Text(hero.synopsis)
                    .font(.system(size: 20))
                    .foregroundStyle(.white.opacity(0.82))
                    .lineSpacing(4)
                    .lineLimit(3)
                    .frame(maxWidth: 690, alignment: .leading)

                // Hero Action Buttons: [▶ Play]  [More info]  [+]
                HStack(spacing: 16) {
                    Button {
                        appState.play(hero)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "play.fill")
                                .font(.system(size: 18, weight: .bold))
                            Text("Play")
                                .font(.system(size: 20, weight: .bold))
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 36)
                        .padding(.vertical, 16)
                        .background(BrandTheme.accentViolet, in: Capsule())
                        .shadow(color: BrandTheme.accentViolet.opacity(0.5), radius: 18, y: 6)
                    }
                    .buttonStyle(.plain)

                    Button {
                        appState.activeDetailItem = hero
                    } label: {
                        Text("More info")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 30)
                            .padding(.vertical, 16)
                            .background(Color.white.opacity(0.10), in: Capsule())
                            .overlay(Capsule().strokeBorder(Color.white.opacity(0.12), lineWidth: 1))
                    }
                    .buttonStyle(.plain)

                    Button {
                        appState.toggleWatchlist(hero)
                    } label: {
                        Image(systemName: inWatchlist ? "checkmark" : "plus")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 56, height: 56)
                            .background(Color.white.opacity(0.10), in: Circle())
                            .overlay(Circle().strokeBorder(Color.white.opacity(0.14), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 10)
            }

            Spacer()

            // Hero Slide Pagination Dots on Right
            HStack(spacing: 8) {
                ForEach(featuredItems.indices, id: \.self) { idx in
                    Button {
                        withAnimation(.easeInOut(duration: 0.4)) {
                            heroIndex = idx
                            appState.ambientBackdropURL = featuredItems[idx].backdropURL
                        }
                    } label: {
                        Capsule()
                            .fill(idx == heroIndex ? Color.white : Color.white.opacity(0.35))
                            .frame(width: idx == heroIndex ? 26 : 8, height: 6)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.bottom, 16)
        }
        .padding(.horizontal, 60)
        .padding(.top, 95)
    }

    // MARK: - "Continue watching" Row

    private var continueWatchingShelf: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Text("Continue watching")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(.white)

                Spacer()

                Button {
                    appState.selectedTab = .library
                } label: {
                    HStack(spacing: 6) {
                        Text("All")
                        Image(systemName: "chevron.right")
                            .font(.caption.bold())
                    }
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.85))
                    .padding(.horizontal, 18)
                    .padding(.vertical, 8)
                    .background(Color.white.opacity(0.10), in: Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 60)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 24) {
                    ForEach(appState.continueWatching) { progress in
                        ContinueWatchingCardView(entry: progress)
                    }
                }
                .padding(.horizontal, 60)
                .padding(.vertical, 12)
            }
        }
    }

    // MARK: - "New at your providers" Multi-Xtream Shelf

    private var newAtProvidersShelf: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("New at your providers")
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(.white)
                .padding(.horizontal, 60)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 28) {
                    ForEach(appState.visibleMovies) { movie in
                        MoviePosterCardView(item: movie)
                    }
                }
                .padding(.horizontal, 60)
                .padding(.vertical, 16)
            }
        }
    }
}
