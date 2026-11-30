import SwiftUI

// MARK: - Movies / Series / Sports / Library Browse Screen (Screenshot 1 Inspiration)

public struct CatalogBrowseView: View {
    @Environment(AppState.self) private var appState
    public let mode: MainTab

    @State private var activeScrubberLetter: String = "S"
    @State private var showPINPromptForAdult: Bool = false
    @State private var enteredPIN: String = ""
    @State private var pinError: Bool = false

    public init(mode: MainTab) {
        self.mode = mode
    }

    private var items: [MediaItem] {
        switch mode {
        case .movies: return appState.visibleMovies
        case .series: return appState.visibleSeries
        case .sports: return appState.sportsLiveAndVOD
        case .library: return appState.watchlistItems
        default: return appState.visibleMovies
        }
    }

    public var body: some View {
        ZStack(alignment: .trailing) {
            ScrollViewReader { proxy in
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 30) {
                        // Title + "⇄ Browse options A-Z" Button
                        headerBar

                        // Category Filter Pills Row
                        if mode == .movies || mode == .series {
                            categoryFilterRow
                        }

                        if mode == .library && !appState.continueWatching.isEmpty {
                            VStack(alignment: .leading, spacing: 18) {
                                Text("Continue watching")
                                    .font(.system(size: 25, weight: .bold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 60)

                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 24) {
                                        ForEach(appState.continueWatching) { entry in
                                            ContinueWatchingCardView(entry: entry)
                                        }
                                    }
                                    .padding(.horizontal, 60)
                                }
                            }
                        }

                        // Section Header: "New at your providers"
                        Text(sectionSubtitle)
                            .font(.system(size: 25, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 60)
                            .padding(.top, 8)

                        // Poster Cards Shelf / Grid
                        LazyVGrid(
                            columns: [GridItem(.adaptive(minimum: 245, maximum: 265), spacing: 28)],
                            alignment: .leading,
                            spacing: 38
                        ) {
                            ForEach(items) { item in
                                MoviePosterCardView(item: item)
                                    .id(item.id)
                            }
                        }
                        .padding(.horizontal, 60)
                        .padding(.trailing, 44)
                        .padding(.bottom, 90)
                    }
                    .padding(.top, 26)
                }
                .overlay(alignment: .trailing) {
                    if mode == .movies || mode == .series {
                        AlphabetScrubberRail(activeLetter: activeScrubberLetter) { letter in
                            activeScrubberLetter = letter
                            if let match = items.first(where: { $0.indexLetter == letter }) {
                                withAnimation(.spring(duration: 0.35)) {
                                    proxy.scrollTo(match.id, anchor: .topLeading)
                                }
                            }
                        }
                        .padding(.trailing, 24)
                    }
                }
            }
        }
        .alert("Rodičovský zámok (18+)", isPresented: $showPINPromptForAdult) {
            SecureField("4-miestny PIN (predvolený 1234)", text: $enteredPIN)
            Button("Odomknúť") {
                if appState.unlockCategory("adult_locked", enteredPIN: enteredPIN) {
                    pinError = false
                    enteredPIN = ""
                } else {
                    pinError = true
                    enteredPIN = ""
                }
            }
            Button("Zrušiť", role: .cancel) { enteredPIN = "" }
        } message: {
            Text(pinError ? "Nesprávny PIN kód. Skúste znova." : "Zadajte PIN profilu \(appState.activeProfile.name) pre zobrazenie zamknutých kategórií.")
        }
    }

    private var headerBar: some View {
        HStack(alignment: .center) {
            Text(mode.localizedTitle)
                .font(.system(size: 54, weight: .bold))
                .foregroundStyle(.white)

            Spacer()

            Button {
                cycleSortOption()
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 17, weight: .semibold))
                    Text("Browse options")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                    Text(appState.sortOption.rawValue)
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(.white.opacity(0.58))
                }
                .padding(.horizontal, 26)
                .padding(.vertical, 15)
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.12), lineWidth: 1))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 60)
    }

    private var categoryFilterRow: some View {
        let activeCategory = (mode == .movies) ? appState.selectedMovieCategory : appState.selectedSeriesCategory

        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 14) {
                ForEach(appState.movieGenrePills, id: \.self) { genre in
                    CategoryFilterPill(title: genre, isSelected: activeCategory == genre) {
                        if mode == .movies {
                            appState.selectedMovieCategory = genre
                        } else {
                            appState.selectedSeriesCategory = genre
                        }
                    }
                }

                CategoryFilterPill(title: "All categories", isSelected: false, trailingIcon: "chevron.down") {
                    if mode == .movies {
                        appState.selectedMovieCategory = "All"
                    } else {
                        appState.selectedSeriesCategory = "All"
                    }
                }

                if appState.isCategoryLocked("adult_locked") {
                    CategoryFilterPill(title: "18+ Locked", isSelected: false, trailingIcon: "lock.fill") {
                        showPINPromptForAdult = true
                    }
                }
            }
            .padding(.horizontal, 60)
        }
    }

    private var sectionSubtitle: String {
        switch mode {
        case .movies, .series:
            return "New at your providers"
        case .sports:
            return "Live Sports & Match Replays"
        case .library:
            return "Saved in Your Watchlist (+)"
        default:
            return "Catalog"
        }
    }

    private func cycleSortOption() {
        let all = SortOption.allCases
        if let idx = all.firstIndex(of: appState.sortOption) {
            appState.sortOption = all[(idx + 1) % all.count]
        }
    }
}
