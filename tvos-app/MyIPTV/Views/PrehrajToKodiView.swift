import SwiftUI

// MARK: - Prehraj.to Section in Authentic Kodi Plugin Layout (Menu + Catalog + 2-Line Stream Picker)

public enum PrehrajKodiMenuSection: String, CaseIterable, Identifiable {
    case search = "Hľadať"
    case continueWatching = "Pokračovať v sledovaní"
    case movies = "Filmy"
    case series = "Seriály"
    case watchedFiles = "Naposledy sledované"
    case myList = "Môj zoznam"
    case premiumAccount = "Prehraj.to Premium účet"

    public var id: String { rawValue }

    public var iconName: String {
        switch self {
        case .search: return "magnifyingglass"
        case .continueWatching: return "play.tv.fill"
        case .movies: return "film.fill"
        case .series: return "tv.inset.filled"
        case .watchedFiles: return "clock.arrow.circlepath"
        case .myList: return "star.fill"
        case .premiumAccount: return "crown.fill"
        }
    }
}

public struct PrehrajToKodiView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedMenu: PrehrajKodiMenuSection = .movies

    // Direct Prehraj.to Search State
    @State private var directQuery: String = ""
    @State private var directResults: [PrehrajToStreamItem] = []
    @State private var isSearchingDirect: Bool = false
    @State private var directError: String?

    // Movies & Series Catalog Filter State
    @State private var selectedMovieGenre: String = "Populárne"
    @State private var selectedSeriesGenre: String = "Populárne"
    @State private var catalogMovies: [CatalogMediaTitle] = []
    @State private var catalogSeries: [CatalogMediaTitle] = []
    @State private var isLoadingCatalog: Bool = false

    // Premium Account Form State
    @State private var emailInput: String = ""
    @State private var passwordInput: String = ""
    @State private var isLoggingIn: Bool = false
    @State private var accountFeedback: String?
    @State private var isPlayingDirectFile: Bool = false

    private let movieGenreOptions: [(label: String, id: String, genre: String?)] = [
        ("Populárne", "top", nil),
        ("Najlepšie hodnotené", "imdbRating", nil),
        ("Akčné", "top", "Action"),
        ("Komédie", "top", "Comedy"),
        ("Sci-Fi", "top", "Sci-Fi"),
        ("Trilery", "top", "Thriller"),
        ("Animované", "top", "Animation"),
        ("Horory", "top", "Horror"),
        ("Dokumentárne", "top", "Documentary"),
        ("Rodinné", "top", "Family")
    ]

    private let seriesGenreOptions: [(label: String, id: String, genre: String?)] = [
        ("Populárne", "top", nil),
        ("Najlepšie hodnotené", "imdbRating", nil),
        ("Sci-Fi", "top", "Sci-Fi"),
        ("Krimi", "top", "Crime"),
        ("Komédie", "top", "Comedy"),
        ("Dráma", "top", "Drama"),
        ("Animované", "top", "Animation")
    ]

    private let posterGridColumns = Array(repeating: GridItem(.flexible(), spacing: 24), count: 4)

    public init() {}

    public var body: some View {
        HStack(alignment: .top, spacing: 30) {
            // LEFT SIDEBAR: Authentic Kodi Addon Directory Menu (`02-menu.jpg` style in Liquid Glass)
            kodiLeftSidebarMenu
                .frame(width: 410)
                .focusSection()

            // RIGHT PANE: Active Kodi Menu Content
            Group {
                switch selectedMenu {
                case .search:
                    directSearchPane
                case .continueWatching:
                    continueWatchingPane
                case .movies:
                    moviesCatalogPane
                case .series:
                    seriesCatalogPane
                case .watchedFiles:
                    watchedHistoryPane
                case .myList:
                    myListPane
                case .premiumAccount:
                    premiumAccountPane
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .focusSection()
        }
        .padding(.horizontal, 52)
        .padding(.top, 14)
        .padding(.bottom, 44)
        .onAppear {
            if emailInput.isEmpty { emailInput = appState.prehrajAccount.email }
            if catalogMovies.isEmpty {
                catalogMovies = appState.trendingMoviesCatalog
                Task { await reloadMoviesCatalog() }
            }
            if catalogSeries.isEmpty {
                catalogSeries = appState.trendingSeriesCatalog
                Task { await reloadSeriesCatalog() }
            }
        }
    }

    // MARK: - Left Kodi Directory Sidebar

    private var kodiLeftSidebarMenu: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Prehraj.to Header + Account Status Badge
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(red: 0.95, green: 0.73, blue: 0.25).opacity(0.22))
                    .frame(width: 44, height: 44)
                    .overlay(
                        Image(systemName: "play.rectangle.fill")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(Color(red: 0.98, green: 0.78, blue: 0.30))
                    )

                VStack(alignment: .leading, spacing: 2) {
                    Text("Prehraj.to")
                        .font(.system(size: 24, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)

                    if appState.prehrajAccount.isPremium {
                        Text("👑 PREMIUM • \(appState.prehrajAccount.premiumDaysLeft) dní")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Color.green)
                    } else if appState.prehrajAccount.isConfigured {
                        Text("Prihlásený (Free režim)")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(BrandTheme.accentCyan)
                    } else {
                        Text("Bez účtu (Free 1080p)")
                            .font(.system(size: 13))
                            .foregroundStyle(.white.opacity(0.55))
                    }
                }
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 6)

            // Kodi Menu Items
            ForEach(PrehrajKodiMenuSection.allCases) { section in
                let isSelected = selectedMenu == section
                Button {
                    withAnimation(.spring(duration: 0.22)) {
                        selectedMenu = section
                    }
                } label: {
                    HStack(spacing: 14) {
                        Image(systemName: section.iconName)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(
                                section == .premiumAccount
                                    ? Color(red: 0.98, green: 0.78, blue: 0.30)
                                    : (isSelected ? BrandTheme.accentCyan : .white.opacity(0.75))
                            )
                            .frame(width: 26)

                        Text(section.rawValue)
                            .font(.system(size: 18, weight: isSelected ? .bold : .medium))
                            .lineLimit(1)

                        Spacer()
                    }
                }
                .buttonStyle(
                    LiquidGlassPillButtonStyle(
                        isSelected: isSelected,
                        horizontalPadding: 20,
                        verticalPadding: 13
                    )
                )
            }

            Spacer()
        }
        .padding(22)
        .background(LiquidGlassBackground(cornerRadius: 26))
    }

    // MARK: - 1. Direct Search on Prehraj.to ("Hľadať")

    private var directSearchPane: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Hľadať priamo na Prehraj.to")
                .font(.system(size: 32, weight: .bold))
                .foregroundStyle(.white)

            HStack(spacing: 14) {
                TextField("Zadaj názov filmu, seriálu (napr. Pelíšky 1080p CZ, S01E01)…", text: $directQuery)
                    .environment(\.colorScheme, .dark)
                    .onSubmit {
                        runDirectSearch(directQuery)
                    }

                Button {
                    runDirectSearch(directQuery)
                } label: {
                    Label(isSearchingDirect ? "Hľadám…" : "Hľadať", systemImage: "magnifyingglass")
                        .font(.headline)
                }
                .buttonStyle(LiquidGlassPillButtonStyle(prominentViolet: true))
            }

            if !appState.prehrajSearchHistory.isEmpty && directResults.isEmpty && !isSearchingDirect {
                VStack(alignment: .leading, spacing: 12) {
                    Text("História hľadania")
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.65))

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(appState.prehrajSearchHistory, id: \.self) { term in
                                Button {
                                    directQuery = term
                                    runDirectSearch(term)
                                } label: {
                                    Label(term, systemImage: "clock")
                                        .font(.callout)
                                }
                                .buttonStyle(LiquidGlassPillButtonStyle(horizontalPadding: 18, verticalPadding: 9))
                            }
                        }
                        .padding(.vertical, 6)
                    }
                }
            }

            if let err = directError {
                Text(err)
                    .foregroundStyle(.orange)
                    .font(.callout)
            }

            if isSearchingDirect || isPlayingDirectFile {
                HStack(spacing: 14) {
                    ProgressView().tint(BrandTheme.accentViolet)
                    Text(isPlayingDirectFile ? "Získavam priamy stream zo servera Prehraj.to…" : "Vyhľadávam súbory na Prehraj.to…")
                        .foregroundStyle(.white.opacity(0.8))
                }
                .padding(.top, 24)
            } else if !directResults.isEmpty {
                ScrollView(.vertical, showsIndicators: false) {
                    LazyVStack(spacing: 12) {
                        ForEach(directResults) { stream in
                            KodiTwoLineStreamRowButton(
                                stream: stream,
                                isPremiumAccount: appState.prehrajAccount.isPremium
                            ) {
                                playDirectItem(stream)
                            }
                        }
                    }
                    .padding(.vertical, 8)
                    .padding(.horizontal, 4)
                }
            }
        }
    }

    // MARK: - 2. Continue Watching ("Pokračovať v sledovaní")

    private var continueWatchingPane: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Pokračovať v sledovaní")
                .font(.system(size: 32, weight: .bold))
                .foregroundStyle(.white)

            if appState.continueWatching.isEmpty {
                emptyPlaceholder("Zatiaľ nemáš žiadne rozpozerané filmy ani seriály z Prehraj.to.")
            } else {
                ScrollView(.vertical, showsIndicators: false) {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 24), GridItem(.flexible(), spacing: 24), GridItem(.flexible(), spacing: 24)], spacing: 28) {
                        ForEach(appState.continueWatching) { entry in
                            ContinueWatchingCardView(entry: entry)
                        }
                    }
                    .padding(.vertical, 12)
                }
            }
        }
    }

    // MARK: - 3. Movies Catalog ("Filmy" -> Click opens Kodi 2-Line Stream Picker!)

    private var moviesCatalogPane: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Filmy • Prehraj.to")
                .font(.system(size: 32, weight: .bold))
                .foregroundStyle(.white)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(movieGenreOptions, id: \.label) { opt in
                        CategoryFilterPill(title: opt.label, isSelected: selectedMovieGenre == opt.label) {
                            selectedMovieGenre = opt.label
                            Task { await reloadMoviesCatalog() }
                        }
                    }
                }
                .padding(.vertical, 6)
            }

            if isLoadingCatalog && catalogMovies.isEmpty {
                ProgressView("Načítavam katalóg filmov…")
                    .tint(BrandTheme.accentViolet)
                    .padding(.top, 40)
            } else {
                ScrollView(.vertical, showsIndicators: false) {
                    LazyVGrid(columns: posterGridColumns, spacing: 32) {
                        ForEach(catalogMovies) { movie in
                            KodiCatalogPosterCard(titleItem: movie) {
                                appState.openStreamPicker(for: movie)
                            }
                        }
                    }
                    .padding(.vertical, 12)
                    .padding(.horizontal, 4)
                }
            }
        }
    }

    // MARK: - 4. Series Catalog ("Seriály" -> Seasons & Episodes -> Kodi 2-Line Stream Picker!)

    private var seriesCatalogPane: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Seriály • Prehraj.to")
                .font(.system(size: 32, weight: .bold))
                .foregroundStyle(.white)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(seriesGenreOptions, id: \.label) { opt in
                        CategoryFilterPill(title: opt.label, isSelected: selectedSeriesGenre == opt.label) {
                            selectedSeriesGenre = opt.label
                            Task { await reloadSeriesCatalog() }
                        }
                    }
                }
                .padding(.vertical, 6)
            }

            if isLoadingCatalog && catalogSeries.isEmpty {
                ProgressView("Načítavam katalóg seriálov…")
                    .tint(BrandTheme.accentViolet)
                    .padding(.top, 40)
            } else {
                ScrollView(.vertical, showsIndicators: false) {
                    LazyVGrid(columns: posterGridColumns, spacing: 32) {
                        ForEach(catalogSeries) { show in
                            KodiCatalogPosterCard(titleItem: show) {
                                appState.activeSeriesEpisodesTitle = show
                            }
                        }
                    }
                    .padding(.vertical, 12)
                    .padding(.horizontal, 4)
                }
            }
        }
    }

    // MARK: - 5. Watched Files History ("Naposledy sledované" like plugin.video.prehrajto)

    private var watchedHistoryPane: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Naposledy sledované súbory")
                .font(.system(size: 32, weight: .bold))
                .foregroundStyle(.white)

            if appState.prehrajWatchedHistory.isEmpty {
                emptyPlaceholder("História prehratých súborov na Prehraj.to je zatiaľ prázdna.")
            } else {
                ScrollView(.vertical, showsIndicators: false) {
                    LazyVStack(spacing: 12) {
                        ForEach(appState.prehrajWatchedHistory) { stream in
                            KodiTwoLineStreamRowButton(
                                stream: stream,
                                isPremiumAccount: appState.prehrajAccount.isPremium
                            ) {
                                playDirectItem(stream)
                            }
                        }
                    }
                    .padding(.vertical, 8)
                }
            }
        }
    }

    // MARK: - 6. My List ("Môj zoznam")

    private var myListPane: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Môj zoznam")
                .font(.system(size: 32, weight: .bold))
                .foregroundStyle(.white)

            if appState.savedCatalogFavorites.isEmpty {
                emptyPlaceholder("V zozname zatiaľ nemáš uložené žiadne filmy ani seriály.")
            } else {
                ScrollView(.vertical, showsIndicators: false) {
                    LazyVGrid(columns: posterGridColumns, spacing: 32) {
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
                    .padding(.vertical, 12)
                }
            }
        }
    }

    // MARK: - 7. Prehraj.to Premium Account Login (Direct + Mobile QR Code!)

    private var premiumAccountPane: some View {
        HStack(alignment: .top, spacing: 28) {
            // Left: Account Form
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 12) {
                    Image(systemName: "crown.fill")
                        .font(.title2)
                        .foregroundStyle(Color(red: 0.98, green: 0.78, blue: 0.30))
                    Text("Prehraj.to Premium Účet")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundStyle(.white)
                }

                Text("S aktívnym účtom Prehraj.to Premium získavaš oficiálne JSON API bez limitov, plné 4K / 1080p rozlíšenie, originálne MKV súbory s priestorovým 5.1 zvukom (AC3/EAC3/DTS) a automatické titulky.")
                    .font(.callout)
                    .foregroundStyle(.white.opacity(0.72))
                    .lineSpacing(3)

                if appState.prehrajAccount.isConfigured {
                    HStack(spacing: 14) {
                        Image(systemName: appState.prehrajAccount.isPremium ? "checkmark.seal.fill" : "person.crop.circle.badge.checkmark")
                            .font(.title2)
                            .foregroundStyle(appState.prehrajAccount.isPremium ? .green : BrandTheme.accentCyan)

                        VStack(alignment: .leading, spacing: 3) {
                            Text("Prihlásený: \(appState.prehrajAccount.email)")
                                .font(.headline)
                                .foregroundStyle(.white)
                            Text(
                                appState.prehrajAccount.isPremium
                                    ? "Stav: PREMIUM AKTÍVNE (zostáva \(appState.prehrajAccount.premiumDaysLeft) dní)"
                                    : "Stav: Účet prihlásený (bez aktívneho predplatného Premium)"
                            )
                            .font(.caption.weight(.bold))
                            .foregroundStyle(appState.prehrajAccount.isPremium ? .green : .orange)
                        }
                        Spacer()
                    }
                    .padding(18)
                    .background(LiquidGlassBackground(cornerRadius: 18, isSelected: true))
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Prehraj.to E-mail")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.7))
                    TextField("vas@email.sk", text: $emailInput)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                        .environment(\.colorScheme, .dark)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Prehraj.to Heslo")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.7))
                    SecureField("Heslo k účtu Prehraj.to", text: $passwordInput)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                        .environment(\.colorScheme, .dark)
                }

                if let accountFeedback {
                    Text(accountFeedback)
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(accountFeedback.contains("Chyba") || accountFeedback.contains("zlyhalo") ? .orange : .green)
                }

                HStack(spacing: 14) {
                    Button {
                        submitPrehrajLogin()
                    } label: {
                        Label(isLoggingIn ? "Overujem…" : "Prihlásiť Premium účet", systemImage: "crown.fill")
                            .font(.headline)
                    }
                    .buttonStyle(LiquidGlassPillButtonStyle(prominentViolet: true))

                    if appState.prehrajAccount.isConfigured {
                        Button {
                            Task {
                                await appState.logoutPrehrajTo()
                                passwordInput = ""
                                accountFeedback = "Účet bol odhlásený."
                            }
                        } label: {
                            Text("Odhlásiť")
                                .font(.callout.weight(.semibold))
                        }
                        .buttonStyle(LiquidGlassPillButtonStyle())
                    }
                }
            }
            .padding(30)
            .background(LiquidGlassBackground(cornerRadius: 26))

            // Right: Mobile QR Code for effortless Prehraj.to password entry!
            VStack(spacing: 16) {
                Text("Prihlásiť cez mobil (QR)")
                    .font(.title3.bold())
                    .foregroundStyle(.white)

                if let urlStr = appState.pairingServer.pairingURLString,
                   let qrImg = RemotePairingServer.makeQRCodeImage(from: urlStr) {
                    Image(uiImage: qrImg)
                        .interpolation(.none)
                        .resizable()
                        .frame(width: 195, height: 195)
                        .padding(14)
                        .background(Color.white, in: RoundedRectangle(cornerRadius: 20))

                    Text(urlStr)
                        .font(.system(size: 17, weight: .bold, design: .monospaced))
                        .foregroundStyle(BrandTheme.accentCyan)
                }

                Text("Otvor QR kód v mobile, prepni hore na záložku „Prehraj.to Premium“ a odošli e-mail s heslom jedným ťuknutím.")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.6))
                    .multilineTextAlignment(.center)
            }
            .padding(28)
            .frame(width: 340)
            .background(LiquidGlassBackground(cornerRadius: 26))
            .onAppear {
                appState.pairingServer.start()
            }
        }
    }

    // MARK: - Actions & Helpers

    private func emptyPlaceholder(_ message: String) -> some View {
        VStack(spacing: 14) {
            Image(systemName: "sparkles.tv")
                .font(.system(size: 44))
                .foregroundStyle(.white.opacity(0.4))
            Text(message)
                .font(.callout)
                .foregroundStyle(.white.opacity(0.65))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 70)
    }

    private func runDirectSearch(_ q: String) {
        let trimmed = q.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        isSearchingDirect = true
        directError = nil
        appState.recordPrehrajSearchQuery(trimmed)
        Task {
            do {
                directResults = try await appState.prehrajClient.search(query: trimmed, limit: 48)
                if directResults.isEmpty {
                    directError = "Pre výraz „\(trimmed)“ sa na Prehraj.to nenašli žiadne súbory."
                }
            } catch {
                directError = error.localizedDescription
            }
            isSearchingDirect = false
        }
    }

    private func playDirectItem(_ stream: PrehrajToStreamItem) {
        isPlayingDirectFile = true
        directError = nil
        Task {
            do {
                try await appState.playPrehrajStream(stream)
            } catch {
                directError = error.localizedDescription
            }
            isPlayingDirectFile = false
        }
    }

    private func reloadMoviesCatalog() async {
        guard let opt = movieGenreOptions.first(where: { $0.label == selectedMovieGenre }) else { return }
        isLoadingCatalog = true
        catalogMovies = await appState.cinemetaClient.fetchCatalog(type: "movie", catalogID: opt.id, genre: opt.genre)
        isLoadingCatalog = false
    }

    private func reloadSeriesCatalog() async {
        guard let opt = seriesGenreOptions.first(where: { $0.label == selectedSeriesGenre }) else { return }
        isLoadingCatalog = true
        catalogSeries = await appState.cinemetaClient.fetchCatalog(type: "series", catalogID: opt.id, genre: opt.genre)
        isLoadingCatalog = false
    }

    private func submitPrehrajLogin() {
        isLoggingIn = true
        accountFeedback = nil
        Task {
            do {
                let res = try await appState.loginPrehrajTo(email: emailInput, password: passwordInput)
                accountFeedback = res.isPremium
                    ? "Úspešne prihlásené! PREMIUM je aktívne (zostáva \(res.daysLeft) dní)."
                    : "Účet prihlásený, ale nemá aktívne predplatné Premium."
            } catch {
                accountFeedback = error.localizedDescription
            }
            isLoggingIn = false
        }
    }
}

// MARK: - Kodi Catalog Poster Card

public struct KodiCatalogPosterCard: View {
    @Environment(AppState.self) private var appState
    public let titleItem: CatalogMediaTitle
    public let onSelect: () -> Void
    @State private var isFocused: Bool = false

    public var body: some View {
        Button(action: onSelect) {
            VStack(alignment: .leading, spacing: 10) {
                ZStack(alignment: .topTrailing) {
                    ArtworkImageView(urlString: titleItem.poster)
                        .frame(width: 220, height: 326)
                        .background(BrandTheme.obsidianGlass)
                        .clipped()

                    if let rating = titleItem.imdbRating, !rating.isEmpty {
                        HStack(spacing: 4) {
                            Image(systemName: "star.fill")
                                .font(.system(size: 11))
                                .foregroundStyle(.yellow)
                            Text(rating)
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(.white)
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(Color.black.opacity(0.75), in: Capsule())
                        .padding(10)
                    }
                }
                .frame(width: 220, height: 326)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(
                            isFocused ? BrandTheme.accentViolet : Color.white.opacity(0.16),
                            lineWidth: isFocused ? 3.2 : 1
                        )
                )
                .shadow(
                    color: isFocused ? BrandTheme.accentViolet.opacity(0.55) : .black.opacity(0.45),
                    radius: isFocused ? 22 : 10,
                    y: isFocused ? 8 : 4
                )

                VStack(alignment: .leading, spacing: 2) {
                    Text(titleItem.name)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)

                    Text([titleItem.year, titleItem.genres.first].compactMap { $0 }.joined(separator: " • "))
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.56))
                        .lineLimit(1)
                }
                .frame(width: 220, alignment: .leading)
            }
        }
        .buttonStyle(
            LiquidGlassCardButtonStyle(cornerRadius: 18) { focused in
                isFocused = focused
                if focused {
                    appState.ambientBackdropURL = titleItem.background ?? titleItem.poster
                }
            }
        )
    }
}

// MARK: - Authentic Kodi 2-Line Stream Row (`03-vyber-streamu.jpg` Style!)

public struct KodiTwoLineStreamRowButton: View {
    public let stream: PrehrajToStreamItem
    public let isPremiumAccount: Bool
    public let action: () -> Void

    @State private var isFocused: Bool = false

    public init(stream: PrehrajToStreamItem, isPremiumAccount: Bool, action: @escaping () -> Void) {
        self.stream = stream
        self.isPremiumAccount = isPremiumAccount
        self.action = action
    }

    private var badgeColor: Color {
        switch stream.resolutionTier {
        case .uhd4K: return Color(red: 0.90, green: 0.36, blue: 0.34)   // Kodi UHD 4K Coral Red
        case .fhd1080: return Color(red: 0.32, green: 0.80, blue: 0.48) // Kodi FHD 1080 Emerald Green
        case .hd720: return Color(red: 0.30, green: 0.68, blue: 0.95)   // Kodi HD 720 Sky Blue
        case .sd: return Color(red: 0.55, green: 0.58, blue: 0.68)      // SD Slate
        }
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: 18) {
                // Left Kodi Resolution Badge Box (UHD/4K, FHD/1080, HD/720, SD)
                VStack(spacing: 2) {
                    Text(stream.resolutionTier.topBadgeLabel)
                        .font(.system(size: 12, weight: .heavy))
                        .foregroundStyle(badgeColor)

                    Text(stream.resolutionTier.rawValue)
                        .font(.system(size: 16, weight: .black))
                        .foregroundStyle(Color.black.opacity(0.9))
                        .frame(width: 64, height: 26)
                        .background(badgeColor, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                }
                .frame(width: 70)

                // Center 2-Line Kodi Metadata + Filename
                VStack(alignment: .leading, spacing: 5) {
                    // Line 1: Language + Size + Bitrate + Duration + Source
                    HStack(spacing: 12) {
                        Text(stream.detectedLanguageBadge)
                            .font(.system(size: 19, weight: .heavy))
                            .foregroundStyle(Color(red: 0.38, green: 0.92, blue: 0.55))

                        if !stream.formattedSize.isEmpty {
                            Text(stream.formattedSize)
                                .font(.system(size: 19, weight: .bold))
                                .foregroundStyle(.white.opacity(0.92))
                        }

                        ForEach(stream.detectedCodecBadges, id: \.self) { codec in
                            Text("[\(codec)]")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Color(red: 0.45, green: 0.88, blue: 0.62))
                        }

                        if let bitrate = stream.formattedBitrate {
                            Text(bitrate)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(.white.opacity(0.64))
                        }

                        if !stream.formattedDuration.isEmpty {
                            Text(stream.formattedDuration)
                                .font(.system(size: 14, weight: .medium, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.64))
                        }

                        Spacer()

                        Text(isPremiumAccount ? "👑 Prehraj.to Originál" : "Prehraj.to")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(isPremiumAccount ? Color(red: 0.98, green: 0.78, blue: 0.30) : BrandTheme.accentCyan)
                    }

                    // Line 2: Original Prehraj.to Filename
                    Text(stream.title)
                        .font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.68))
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .background(
                LiquidGlassBackground(
                    cornerRadius: 18,
                    isFocused: isFocused
                )
            )
        }
        .buttonStyle(
            LiquidGlassCardButtonStyle(cornerRadius: 18) { focused in
                isFocused = focused
            }
        )
    }
}

// MARK: - Kodi "Vyber stream" Full-Screen Dialog (`03-vyber-streamu.jpg` Overlay!)

public struct PrehrajToStreamPickerOverlay: View {
    @Environment(AppState.self) private var appState
    public let context: AppState.StreamPickerContext

    @State private var editableQuery: String = ""
    @State private var streams: [PrehrajToStreamItem] = []
    @State private var isLoading: Bool = true
    @State private var isResolvingPlayback: Bool = false
    @State private var filterHDOnly: Bool = false
    @State private var filterCZSKOnly: Bool = false
    @State private var errorMessage: String?

    public init(context: AppState.StreamPickerContext) {
        self.context = context
    }

    private var filteredStreams: [PrehrajToStreamItem] {
        streams
            .filter { s in
                if filterHDOnly && (s.resolutionTier != .uhd4K && s.resolutionTier != .fhd1080) {
                    return false
                }
                if filterCZSKOnly && !s.isCzechOrSlovak {
                    return false
                }
                return true
            }
            .sorted { a, b in
                // Sort CZ/SK & higher size/quality first just like Kodi stream resolvers!
                if a.isCzechOrSlovak != b.isCzechOrSlovak {
                    return a.isCzechOrSlovak && !b.isCzechOrSlovak
                }
                return a.sizeBytes > b.sizeBytes
            }
    }

    public var body: some View {
        ZStack {
            Color.black.opacity(0.90).ignoresSafeArea()

            VStack(alignment: .leading, spacing: 20) {
                // Kodi-style Top Header Bar
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Vyber stream • Prehraj.to")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(BrandTheme.accentCyan)
                        Text(context.displayTitle)
                            .font(.system(size: 32, weight: .bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                    }

                    Spacer()

                    Button {
                        appState.activeStreamPicker = nil
                    } label: {
                        Label("Zrušiť", systemImage: "xmark")
                            .font(.headline)
                    }
                    .buttonStyle(LiquidGlassPillButtonStyle())
                }
                .focusSection()

                // Stream Filter Bar + Editable Query
                HStack(spacing: 12) {
                    CategoryFilterPill(
                        title: "Všetky streamy (\(streams.count))",
                        isSelected: !filterHDOnly && !filterCZSKOnly
                    ) {
                        filterHDOnly = false
                        filterCZSKOnly = false
                    }

                    CategoryFilterPill(
                        title: "Iba 4K / 1080p",
                        isSelected: filterHDOnly
                    ) {
                        filterHDOnly.toggle()
                    }

                    CategoryFilterPill(
                        title: "Iba SK / CZ",
                        isSelected: filterCZSKOnly
                    ) {
                        filterCZSKOnly.toggle()
                    }

                    Spacer()

                    TextField("Upraviť hľadaný názov…", text: $editableQuery)
                        .frame(width: 360)
                        .environment(\.colorScheme, .dark)
                        .onSubmit {
                            Task { await loadStreams(query: editableQuery) }
                        }

                    Button {
                        Task { await loadStreams(query: editableQuery) }
                    } label: {
                        Image(systemName: "magnifyingglass")
                    }
                    .buttonStyle(LiquidGlassPillButtonStyle(horizontalPadding: 18, verticalPadding: 12))
                }
                .focusSection()

                if let err = errorMessage {
                    Text(err)
                        .foregroundStyle(.orange)
                        .font(.callout)
                }

                if isLoading || isResolvingPlayback {
                    VStack(spacing: 16) {
                        Spacer()
                        ProgressView()
                            .scaleEffect(1.4)
                            .tint(BrandTheme.accentViolet)
                        Text(isResolvingPlayback ? "Spúšťam vybraný stream z Prehraj.to…" : "Hľadám dostupné streamy na Prehraj.to…")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.85))
                        Spacer()
                    }
                    .frame(maxWidth: .infinity)
                } else if filteredStreams.isEmpty {
                    VStack(spacing: 14) {
                        Spacer()
                        Image(systemName: "film.stack")
                            .font(.system(size: 46))
                            .foregroundStyle(.white.opacity(0.4))
                        Text("Žiadne vyhovujúce streamy. Skús vypnúť filter alebo upraviť názov vpravo hore.")
                            .foregroundStyle(.white.opacity(0.7))
                        Spacer()
                    }
                    .frame(maxWidth: .infinity)
                } else {
                    ScrollView(.vertical, showsIndicators: false) {
                        LazyVStack(spacing: 12) {
                            ForEach(filteredStreams) { stream in
                                KodiTwoLineStreamRowButton(
                                    stream: stream,
                                    isPremiumAccount: appState.prehrajAccount.isPremium
                                ) {
                                    launchStream(stream)
                                }
                            }
                        }
                        .padding(.vertical, 8)
                        .padding(.horizontal, 4)
                    }
                    .focusSection()
                }
            }
            .padding(48)
            .frame(maxWidth: 1480, maxHeight: 920)
            .background(LiquidGlassBackground(cornerRadius: 32))
            .padding(40)
        }
        .onAppear {
            editableQuery = context.searchQuery
            Task { await loadStreams(query: context.searchQuery) }
        }
        .onExitCommand {
            appState.activeStreamPicker = nil
        }
    }

    private func loadStreams(query: String) async {
        isLoading = true
        errorMessage = nil
        do {
            var found = try await appState.prehrajClient.search(query: query, limit: 48)
            // If title+year returned 0, retry with bare title without year!
            if found.isEmpty {
                let strippedYear = query.replacingOccurrences(of: #"\s*\b(19|20)\d{2}\b"#, with: "", options: .regularExpression)
                if strippedYear != query && !strippedYear.isEmpty {
                    found = try await appState.prehrajClient.search(query: strippedYear, limit: 48)
                }
            }
            streams = found
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    private func launchStream(_ stream: PrehrajToStreamItem) {
        isResolvingPlayback = true
        errorMessage = nil
        Task {
            do {
                try await appState.playPrehrajStream(
                    stream,
                    customDisplayTitle: context.displayTitle,
                    customPoster: context.posterURL
                )
            } catch {
                errorMessage = error.localizedDescription
                isResolvingPlayback = false
            }
        }
    }
}

// MARK: - Kodi Series Seasons & Episodes Picker Overlay

public struct SeriesEpisodesOverlayView: View {
    @Environment(AppState.self) private var appState
    public let seriesTitle: CatalogMediaTitle

    @State private var episodes: [CatalogEpisode] = []
    @State private var selectedSeason: Int = 1
    @State private var isLoading: Bool = true

    public init(seriesTitle: CatalogMediaTitle) {
        self.seriesTitle = seriesTitle
    }

    private var seasons: [Int] {
        Array(Set(episodes.map(\.season))).sorted()
    }

    private var seasonEpisodes: [CatalogEpisode] {
        episodes.filter { $0.season == selectedSeason }
    }

    public var body: some View {
        ZStack {
            Color.black.opacity(0.90).ignoresSafeArea()

            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Výber série a epizódy • Prehraj.to")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(BrandTheme.accentCyan)
                        Text(seriesTitle.name)
                            .font(.system(size: 36, weight: .bold))
                            .foregroundStyle(.white)
                    }

                    Spacer()

                    Button {
                        appState.toggleCatalogFavorite(seriesTitle)
                    } label: {
                        Label(
                            appState.isCatalogFavorite(seriesTitle) ? "V Mojom zozname" : "Uložiť seriál",
                            systemImage: appState.isCatalogFavorite(seriesTitle) ? "star.fill" : "star"
                        )
                    }
                    .buttonStyle(LiquidGlassPillButtonStyle(isSelected: appState.isCatalogFavorite(seriesTitle)))

                    Button {
                        appState.activeSeriesEpisodesTitle = nil
                    } label: {
                        Label("Späť", systemImage: "xmark")
                    }
                    .buttonStyle(LiquidGlassPillButtonStyle())
                }
                .focusSection()

                if isLoading {
                    Spacer()
                    HStack {
                        Spacer()
                        ProgressView("Načítavam zoznam sérií a epizód…")
                            .tint(BrandTheme.accentViolet)
                        Spacer()
                    }
                    Spacer()
                } else if episodes.isEmpty {
                    Spacer()
                    VStack(spacing: 16) {
                        Text("Epizódy nie sú v databáze rozdelené — vyhľadať priamo celý seriál na Prehraj.to?")
                            .foregroundStyle(.white.opacity(0.75))
                        Button("Vyhľadať streamy pre \(seriesTitle.name)") {
                            let target = seriesTitle
                            appState.activeSeriesEpisodesTitle = nil
                            appState.openStreamPicker(for: target)
                        }
                        .buttonStyle(LiquidGlassPillButtonStyle(prominentViolet: true))
                    }
                    .frame(maxWidth: .infinity)
                    Spacer()
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(seasons, id: \.self) { s in
                                CategoryFilterPill(title: "Séria \(s)", isSelected: selectedSeason == s) {
                                    selectedSeason = s
                                }
                            }
                        }
                        .padding(.vertical, 6)
                    }
                    .focusSection()

                    ScrollView(.vertical, showsIndicators: false) {
                        LazyVStack(spacing: 12) {
                            ForEach(seasonEpisodes) { ep in
                                Button {
                                    let show = seriesTitle
                                    appState.activeSeriesEpisodesTitle = nil
                                    appState.openStreamPicker(for: show, episode: ep)
                                } label: {
                                    HStack(spacing: 18) {
                                        Text(ep.codeLabel)
                                            .font(.system(size: 18, weight: .heavy, design: .monospaced))
                                            .foregroundStyle(BrandTheme.accentCyan)
                                            .frame(width: 96, alignment: .leading)

                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(ep.name)
                                                .font(.system(size: 19, weight: .bold))
                                                .foregroundStyle(.white)
                                                .lineLimit(1)
                                            if let overview = ep.overview, !overview.isEmpty {
                                                Text(overview)
                                                    .font(.system(size: 14))
                                                    .foregroundStyle(.white.opacity(0.62))
                                                    .lineLimit(1)
                                            }
                                        }

                                        Spacer()

                                        Label("Vybrať stream", systemImage: "play.fill")
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(BrandTheme.accentViolet)
                                    }
                                }
                                .buttonStyle(LiquidGlassPillButtonStyle(horizontalPadding: 22, verticalPadding: 15))
                            }
                        }
                        .padding(.vertical, 8)
                    }
                    .focusSection()
                }
            }
            .padding(48)
            .frame(maxWidth: 1440, maxHeight: 900)
            .background(LiquidGlassBackground(cornerRadius: 32))
            .padding(40)
        }
        .task {
            let (_, fetched) = await appState.cinemetaClient.fetchSeriesEpisodes(imdbID: seriesTitle.id)
            self.episodes = fetched
            if let firstSeason = fetched.first?.season {
                self.selectedSeason = firstSeason
            }
            self.isLoading = false
        }
        .onExitCommand {
            appState.activeSeriesEpisodesTitle = nil
        }
    }
}
