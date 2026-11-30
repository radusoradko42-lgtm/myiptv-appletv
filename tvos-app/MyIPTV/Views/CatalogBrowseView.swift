import SwiftUI

// MARK: - Movies / Series / Sports / Library Browse Screen (Predictable 5-Column Siri Remote Grid)

public struct CatalogBrowseView: View {
    @Environment(AppState.self) private var appState
    public let mode: MainTab

    @State private var showPINOverlay: Bool = false
    @State private var enteredPIN: String = ""
    @State private var pinError: Bool = false

    private let gridColumns = Array(repeating: GridItem(.flexible(), spacing: 28), count: 5)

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

    private var categoryNames: [String] {
        switch mode {
        case .movies: return appState.movieCategoryNames
        case .series: return appState.seriesCategoryNames
        default: return []
        }
    }

    public var body: some View {
        ZStack {
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 28) {
                    headerBar
                        .focusSection()

                    if !categoryNames.isEmpty {
                        categoryFilterRow
                            .focusSection()
                    }

                    if mode == .library && !appState.continueWatching.isEmpty {
                        VStack(alignment: .leading, spacing: 18) {
                            Text("Rozpozerané (Continue watching)")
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
                                .padding(.vertical, 10)
                            }
                        }
                        .focusSection()
                    }

                    if items.isEmpty {
                        VStack(spacing: 14) {
                            Image(systemName: "film.stack")
                                .font(.system(size: 46))
                                .foregroundStyle(.white.opacity(0.45))
                            Text(mode == .library ? "Zatiaľ nemáš uložené žiadne položky vo Watchliste (+)." : "V tejto kategórii nie sú žiadne položky.")
                                .font(.title3)
                                .foregroundStyle(.white.opacity(0.68))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 80)
                    } else {
                        LazyVGrid(columns: gridColumns, spacing: 38) {
                            ForEach(items) { item in
                                MoviePosterCardView(item: item)
                            }
                        }
                        .padding(.horizontal, 56)
                        .padding(.bottom, 90)
                        .focusSection()
                    }
                }
                .padding(.top, 20)
            }

            if showPINOverlay {
                parentalPINLiquidOverlay
            }
        }
    }

    private var headerBar: some View {
        HStack(alignment: .center) {
            Text(mode.localizedTitle)
                .font(.system(size: 48, weight: .bold))
                .foregroundStyle(.white)

            Spacer()

            Button {
                cycleSortOption()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "arrow.up.arrow.down")
                        .font(.system(size: 16, weight: .semibold))
                    Text("Zoradiť:")
                        .font(.system(size: 17, weight: .semibold))
                    Text(appState.sortOption.rawValue)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(BrandTheme.accentCyan)
                }
            }
            .buttonStyle(LiquidGlassPillButtonStyle(horizontalPadding: 24, verticalPadding: 13))
        }
        .padding(.horizontal, 56)
    }

    private var categoryFilterRow: some View {
        let activeCategory = (mode == .movies) ? appState.selectedMovieCategory : appState.selectedSeriesCategory

        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(categoryNames, id: \.self) { catName in
                    CategoryFilterPill(title: catName, isSelected: activeCategory == catName) {
                        if mode == .movies {
                            appState.selectedMovieCategory = catName
                        } else {
                            appState.selectedSeriesCategory = catName
                        }
                    }
                }

                if appState.hasLockedRestrictedCategories {
                    CategoryFilterPill(title: "18+ Zamknuté", isSelected: false, trailingIcon: "lock.fill") {
                        showPINOverlay = true
                    }
                }
            }
            .padding(.horizontal, 56)
            .padding(.vertical, 8)
        }
    }

    private var parentalPINLiquidOverlay: some View {
        ZStack {
            Color.black.opacity(0.84).ignoresSafeArea()

            VStack(spacing: 22) {
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 44))
                    .foregroundStyle(BrandTheme.accentViolet)

                Text("Rodičovský zámok")
                    .font(.title2.bold())
                    .foregroundStyle(.white)

                Text(pinError ? "Nesprávny PIN kód. Skús znova." : "Zadaj 4-miestny PIN profilu (predvolený: 1234)")
                    .font(.callout)
                    .foregroundStyle(pinError ? .red : .white.opacity(0.7))

                SecureField("PIN", text: $enteredPIN)
                    .frame(width: 260)
                    .environment(\.colorScheme, .dark)

                HStack(spacing: 16) {
                    Button("Odomknúť") {
                        if appState.unlockRestrictedCategories(enteredPIN: enteredPIN) {
                            pinError = false
                            enteredPIN = ""
                            showPINOverlay = false
                        } else {
                            pinError = true
                            enteredPIN = ""
                        }
                    }
                    .buttonStyle(LiquidGlassPillButtonStyle(prominentViolet: true))

                    Button("Zrušiť") {
                        enteredPIN = ""
                        pinError = false
                        showPINOverlay = false
                    }
                    .buttonStyle(LiquidGlassPillButtonStyle())
                }
            }
            .padding(44)
            .background(LiquidGlassBackground(cornerRadius: 28))
        }
    }

    private func cycleSortOption() {
        let all = SortOption.allCases
        if let idx = all.firstIndex(of: appState.sortOption) {
            appState.sortOption = all[(idx + 1) % all.count]
        }
    }
}
