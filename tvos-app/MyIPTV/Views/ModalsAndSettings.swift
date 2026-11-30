import SwiftUI

// MARK: - Dark Smoked Liquid Glass Detail Overlay (Zero White tvOS System Sheets)

public struct MediaDetailOverlayView: View {
    @Environment(AppState.self) private var appState
    @State public var item: MediaItem

    public init(item: MediaItem) {
        self._item = State(initialValue: item)
    }

    public var body: some View {
        ZStack {
            Color.black.opacity(0.86).ignoresSafeArea()

            ArtworkImageView(urlString: item.backdropURL ?? item.posterURL)
                .ignoresSafeArea()
                .opacity(0.28)
                .blur(radius: 26)

            HStack(alignment: .top, spacing: 48) {
                ArtworkImageView(urlString: item.posterURL)
                    .frame(width: 320, height: 470)
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.22), lineWidth: 1.2)
                    )
                    .shadow(color: .black.opacity(0.65), radius: 28)

                VStack(alignment: .leading, spacing: 18) {
                    HStack(spacing: 12) {
                        Text(item.providerName)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(BrandTheme.accentCyan)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 6)
                            .background(BrandTheme.accentCyan.opacity(0.16), in: Capsule())

                        if let rating = item.rating, rating > 0 {
                            Label(String(format: "%.1f TMDB", rating), systemImage: "star.fill")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.yellow)
                        }

                        Text(item.containerExtension.uppercased())
                            .font(.caption.monospaced().bold())
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color.white.opacity(0.10), in: Capsule())

                        Spacer()

                        Button {
                            appState.activeDetailItem = nil
                        } label: {
                            Label("Zavrieť", systemImage: "xmark")
                                .font(.callout.weight(.semibold))
                        }
                        .buttonStyle(LiquidGlassPillButtonStyle(horizontalPadding: 20, verticalPadding: 10))
                    }

                    Text(item.title)
                        .font(.system(size: 46, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(2)

                    HStack(spacing: 18) {
                        if let year = item.year { Text(year) }
                        if let dur = item.formattedDuration { Text(dur) }
                        Text(item.genres.joined(separator: " • "))
                    }
                    .font(.title3)
                    .foregroundStyle(.white.opacity(0.72))

                    Text(item.synopsis.isEmpty ? "Žiadny dodatočný popis (zadaj TMDB API kľúč v Nastaveniach pre automatické 4K metadáta)." : item.synopsis)
                        .font(.body)
                        .foregroundStyle(.white.opacity(0.84))
                        .lineLimit(5)
                        .frame(maxWidth: 780, alignment: .leading)

                    if !item.cast.isEmpty {
                        Text("Hrajú: \(item.cast.joined(separator: ", "))")
                            .font(.callout)
                            .foregroundStyle(.white.opacity(0.60))
                            .lineLimit(2)
                    }

                    let savedProgress = appState.continueWatching.first(where: { $0.mediaItem.id == item.id })

                    HStack(spacing: 16) {
                        Button {
                            let target = item
                            appState.activeDetailItem = nil
                            appState.play(target, resumePosition: savedProgress?.positionSeconds)
                        } label: {
                            Label(
                                savedProgress != nil ? "Pokračovať (\(savedProgress!.remainingLabel))" : "Prehrať teraz",
                                systemImage: "play.fill"
                            )
                            .font(.headline)
                        }
                        .buttonStyle(LiquidGlassPillButtonStyle(prominentViolet: true, horizontalPadding: 32, verticalPadding: 15))

                        if savedProgress != nil {
                            Button {
                                let target = item
                                appState.activeDetailItem = nil
                                appState.play(target, resumePosition: 0)
                            } label: {
                                Label("Od začiatku", systemImage: "arrow.counterclockwise")
                                    .font(.headline)
                            }
                            .buttonStyle(LiquidGlassPillButtonStyle(horizontalPadding: 24, verticalPadding: 15))
                        }

                        Button {
                            appState.toggleWatchlist(item)
                        } label: {
                            Label(
                                appState.isInWatchlist(item) ? "Vo Watchliste" : "Pridať (+)",
                                systemImage: appState.isInWatchlist(item) ? "checkmark" : "plus"
                            )
                            .font(.headline)
                        }
                        .buttonStyle(LiquidGlassPillButtonStyle(isSelected: appState.isInWatchlist(item), horizontalPadding: 24, verticalPadding: 15))
                    }
                    .padding(.top, 10)
                    .focusSection()
                }
            }
            .padding(54)
            .frame(maxWidth: 1460)
            .background(LiquidGlassBackground(cornerRadius: 32))
            .padding(50)
        }
        .onExitCommand {
            appState.activeDetailItem = nil
        }
        .task {
            item = await appState.enrichWithTMDBIfConfigured(item)
        }
    }
}

// MARK: - Dark Smoked Liquid Glass Settings & Xtream Accounts Manager (Zero White Form/List!)

public struct SettingsAndProvidersOverlayView: View {
    @Environment(AppState.self) private var appState
    @State private var showAddAccountView: Bool = false

    public init() {}

    public var body: some View {
        @Bindable var bindableState = appState

        if showAddAccountView {
            XtreamLoginView(showCancelButton: true) {
                showAddAccountView = false
            }
            .onExitCommand {
                showAddAccountView = false
            }
        } else {
            ZStack {
                Color.black.opacity(0.88).ignoresSafeArea()

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 28) {
                        // Top Header
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Nastavenia & Xtream Účty")
                                    .font(.system(size: 38, weight: .bold))
                                    .foregroundStyle(.white)
                                Text("Správa HTTP / HTTPS playlistov, prehrávača a TMDB metadát")
                                    .font(.callout)
                                    .foregroundStyle(.white.opacity(0.6))
                            }

                            Spacer()

                            Button {
                                appState.persistState()
                                appState.showSettingsOverlay = false
                            } label: {
                                Label("Hotovo", systemImage: "checkmark")
                                    .font(.headline)
                            }
                            .buttonStyle(LiquidGlassPillButtonStyle(prominentViolet: true))
                        }
                        .focusSection()

                        // Connected Xtream Accounts Card
                        VStack(alignment: .leading, spacing: 18) {
                            HStack {
                                Text("Pripojené Xtream Codes účty")
                                    .font(.title3.bold())
                                    .foregroundStyle(.white)

                                Spacer()

                                Button {
                                    showAddAccountView = true
                                } label: {
                                    Label("Pridať účet (QR / URL)", systemImage: "plus.circle.fill")
                                        .font(.callout.weight(.bold))
                                }
                                .buttonStyle(LiquidGlassPillButtonStyle(prominentViolet: true, horizontalPadding: 22, verticalPadding: 11))

                                Button {
                                    Task { await appState.syncAllEnabledProviders() }
                                } label: {
                                    Label(appState.isSyncing ? "Synchronizujem…" : "Obnoviť playlist", systemImage: "arrow.clockwise")
                                        .font(.callout.weight(.semibold))
                                }
                                .buttonStyle(LiquidGlassPillButtonStyle(horizontalPadding: 22, verticalPadding: 11))
                            }

                            ForEach(appState.providers) { provider in
                                HStack(spacing: 18) {
                                    Circle()
                                        .fill(provider.isEnabled ? Color.green : Color.gray)
                                        .frame(width: 12, height: 12)

                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(provider.displayName)
                                            .font(.headline)
                                            .foregroundStyle(.white)
                                        Text("\(provider.serverURL) • používateľ: \(provider.username)")
                                            .font(.caption)
                                            .foregroundStyle(.white.opacity(0.62))
                                    }

                                    Spacer()

                                    Button {
                                        if let idx = appState.providers.firstIndex(where: { $0.id == provider.id }) {
                                            appState.providers[idx].isEnabled.toggle()
                                            appState.persistState()
                                            Task { await appState.syncAllEnabledProviders() }
                                        }
                                    } label: {
                                        Text(provider.isEnabled ? "Aktívny" : "Vypnutý")
                                            .font(.caption.weight(.bold))
                                    }
                                    .buttonStyle(LiquidGlassPillButtonStyle(isSelected: provider.isEnabled, horizontalPadding: 18, verticalPadding: 9))

                                    Button {
                                        appState.removeProvider(provider)
                                    } label: {
                                        Image(systemName: "trash")
                                            .foregroundStyle(Color(red: 1.0, green: 0.45, blue: 0.45))
                                    }
                                    .buttonStyle(LiquidGlassPillButtonStyle(horizontalPadding: 16, verticalPadding: 9))
                                }
                                .padding(20)
                                .background(LiquidGlassBackground(cornerRadius: 18))
                            }
                        }
                        .padding(30)
                        .background(LiquidGlassBackground(cornerRadius: 26))
                        .focusSection()

                        // Video Engine & TMDB Card
                        VStack(alignment: .leading, spacing: 18) {
                            Text("Prehrávač a TMDB 4K metadáta")
                                .font(.title3.bold())
                                .foregroundStyle(.white)

                            HStack(spacing: 18) {
                                Button {
                                    appState.preferKSPlayerEngine = true
                                    appState.persistState()
                                } label: {
                                    Label("Primárny engine: TVVLCKit HW (.ts / MKV / AC3)", systemImage: appState.preferKSPlayerEngine ? "checkmark.circle.fill" : "circle")
                                }
                                .buttonStyle(LiquidGlassPillButtonStyle(isSelected: appState.preferKSPlayerEngine))

                                Button {
                                    appState.preferKSPlayerEngine = false
                                    appState.persistState()
                                } label: {
                                    Label("Primárny engine: Apple AVKit (HLS .m3u8)", systemImage: !appState.preferKSPlayerEngine ? "checkmark.circle.fill" : "circle")
                                }
                                .buttonStyle(LiquidGlassPillButtonStyle(isSelected: !appState.preferKSPlayerEngine))
                            }

                            VStack(alignment: .leading, spacing: 8) {
                                Text("TMDB API Key (voliteľné pre 4K pozadia a SK popisy)")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.white.opacity(0.68))

                                TextField("Zadaj TMDB v3 API Key…", text: $bindableState.tmdbAPIKey)
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled(true)
                                    .environment(\.colorScheme, .dark)
                            }
                        }
                        .padding(30)
                        .background(LiquidGlassBackground(cornerRadius: 26))
                        .focusSection()
                    }
                    .padding(60)
                    .frame(maxWidth: 1420)
                }
            }
            .onExitCommand {
                appState.persistState()
                appState.showSettingsOverlay = false
            }
        }
    }
}

// MARK: - Profile Switcher & Global Search Liquid Glass Overlays

public struct ProfileSwitcherOverlayView: View {
    @Environment(AppState.self) private var appState

    public init() {}

    public var body: some View {
        ZStack {
            Color.black.opacity(0.88).ignoresSafeArea()

            VStack(spacing: 34) {
                Text("Kto pozerá myiptv.?")
                    .font(.system(size: 40, weight: .bold))
                    .foregroundStyle(.white)

                HStack(spacing: 36) {
                    ForEach(appState.profiles) { profile in
                        Button {
                            appState.activeProfile = profile
                            appState.unlockedCategoriesInSession.removeAll()
                            appState.showProfileOverlay = false
                        } label: {
                            VStack(spacing: 14) {
                                Text(profile.avatarInitial)
                                    .font(.system(size: 44, weight: .bold))
                                    .frame(width: 110, height: 110)
                                    .background(BrandTheme.accentViolet.opacity(0.28), in: Circle())
                                Text(profile.name)
                                    .font(.title3.weight(.semibold))
                                Text(profile.isKidsProfile ? "Detský filter" : "Plný prístup")
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.6))
                            }
                            .padding(24)
                        }
                        .buttonStyle(LiquidGlassPillButtonStyle(isSelected: appState.activeProfile.id == profile.id, horizontalPadding: 26, verticalPadding: 18))
                    }
                }

                Button("Zavrieť") {
                    appState.showProfileOverlay = false
                }
                .buttonStyle(LiquidGlassPillButtonStyle())
            }
            .padding(56)
            .background(LiquidGlassBackground(cornerRadius: 32))
        }
        .onExitCommand {
            appState.showProfileOverlay = false
        }
    }
}

public struct GlobalSearchOverlayView: View {
    @Environment(AppState.self) private var appState
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 26), count: 5)

    public init() {}

    public var body: some View {
        @Bindable var bindableState = appState
        let q = appState.searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let matches = Array((appState.liveChannels + appState.movies + appState.series).filter { item in
            guard !q.isEmpty else { return false }
            return item.title.lowercased().contains(q)
        }.prefix(60))

        ZStack {
            Color.black.opacity(0.92).ignoresSafeArea()

            VStack(alignment: .leading, spacing: 26) {
                HStack(spacing: 20) {
                    TextField("Hľadať TV stanicu, film alebo seriál…", text: $bindableState.searchQuery)
                        .environment(\.colorScheme, .dark)

                    Button("Zavrieť") {
                        appState.showSearchOverlay = false
                    }
                    .buttonStyle(LiquidGlassPillButtonStyle())
                }
                .focusSection()

                if q.isEmpty {
                    Text("Zadaj názov hľadanej TV stanice, filmu alebo seriálu.")
                        .foregroundStyle(.white.opacity(0.55))
                        .padding(.top, 30)
                } else if matches.isEmpty {
                    Text("Nenašli sa žiadne výsledky pre „\(appState.searchQuery)“.")
                        .foregroundStyle(.white.opacity(0.65))
                        .padding(.top, 30)
                } else {
                    ScrollView(.vertical, showsIndicators: false) {
                        LazyVGrid(columns: columns, spacing: 34) {
                            ForEach(matches) { item in
                                MoviePosterCardView(item: item)
                            }
                        }
                        .padding(.vertical, 16)
                    }
                    .focusSection()
                }
                Spacer()
            }
            .padding(60)
        }
        .onExitCommand {
            appState.showSearchOverlay = false
        }
    }
}
