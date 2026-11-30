import SwiftUI

// MARK: - Rich 4K Media Detail Sheet (TMDB Enriched + Resume + Watchlist)

public struct MediaDetailModalView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State public var item: MediaItem

    public init(item: MediaItem) {
        self._item = State(initialValue: item)
    }

    public var body: some View {
        ZStack {
            ArtworkImageView(urlString: item.backdropURL ?? item.posterURL)
                .ignoresSafeArea()
                .overlay(Color.black.opacity(0.74))
                .blur(radius: 18)

            HStack(alignment: .top, spacing: 52) {
                ArtworkImageView(urlString: item.posterURL)
                    .frame(width: 340, height: 500)
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
                    .shadow(radius: 28)

                VStack(alignment: .leading, spacing: 20) {
                    HStack(spacing: 12) {
                        Text(item.providerName)
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 6)
                            .background(BrandTheme.accentViolet.opacity(0.28), in: Capsule())

                        if let rating = item.rating, rating > 0 {
                            Label(String(format: "%.1f TMDB", rating), systemImage: "star.fill")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.yellow)
                        }

                        Text(item.containerExtension.uppercased())
                            .font(.caption.monospaced().bold())
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color.white.opacity(0.12), in: Capsule())
                    }

                    Text(item.title)
                        .font(.system(size: 52, weight: .bold))
                        .foregroundStyle(.white)

                    HStack(spacing: 18) {
                        if let year = item.year { Text(year) }
                        if let dur = item.formattedDuration { Text(dur) }
                        Text(item.genres.joined(separator: " • "))
                    }
                    .font(.title3)
                    .foregroundStyle(.white.opacity(0.74))

                    Text(item.synopsis.isEmpty ? "Popis titulu sa automaticky dopĺňa z Xtream servera a TMDB API." : item.synopsis)
                        .font(.body)
                        .foregroundStyle(.white.opacity(0.86))
                        .lineLimit(5)
                        .frame(maxWidth: 780, alignment: .leading)

                    if !item.cast.isEmpty {
                        Text("Hrajú: \(item.cast.joined(separator: ", "))")
                            .font(.callout)
                            .foregroundStyle(.white.opacity(0.64))
                    }

                    let savedProgress = appState.continueWatching.first(where: { $0.mediaItem.id == item.id })

                    HStack(spacing: 18) {
                        Button {
                            dismiss()
                            appState.play(item, resumePosition: savedProgress?.positionSeconds)
                        } label: {
                            Label(
                                savedProgress != nil ? "Pokračovať (\(savedProgress!.remainingLabel))" : "Prehrať teraz",
                                systemImage: "play.fill"
                            )
                            .font(.headline)
                            .padding(.horizontal, 34)
                            .padding(.vertical, 16)
                            .background(BrandTheme.accentViolet, in: Capsule())
                        }
                        .buttonStyle(.plain)

                        if savedProgress != nil {
                            Button {
                                dismiss()
                                appState.play(item, resumePosition: 0)
                            } label: {
                                Label("Od začiatku", systemImage: "arrow.counterclockwise")
                                    .font(.headline)
                                    .padding(.horizontal, 26)
                                    .padding(.vertical, 16)
                                    .background(Color.white.opacity(0.12), in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }

                        Button {
                            appState.toggleWatchlist(item)
                        } label: {
                            Label(
                                appState.isInWatchlist(item) ? "Vo Watchliste" : "Pridať (+)",
                                systemImage: appState.isInWatchlist(item) ? "checkmark" : "plus"
                            )
                            .font(.headline)
                            .padding(.horizontal, 26)
                            .padding(.vertical, 16)
                            .background(Color.white.opacity(0.12), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.top, 12)
                }

                Spacer()
            }
            .padding(70)
        }
        .task {
            item = await appState.enrichWithTMDBIfConfigured(item)
        }
    }
}

// MARK: - Multi-Provider Xtream Settings, TMDB & Profile Manager

public struct SettingsAndProvidersSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var name: String = ""
    @State private var serverURL: String = ""
    @State private var username: String = ""
    @State private var password: String = ""
    @State private var preferTS: Bool = true

    public init() {}

    public var body: some View {
        @Bindable var bindableState = appState

        NavigationStack {
            Form {
                Section("Pripojené Xtream Codes účty (Multi-Provider)") {
                    ForEach($bindableState.providers) { $provider in
                        HStack {
                            Toggle(isOn: $provider.isEnabled) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(provider.displayName)
                                        .font(.headline)
                                    Text("\(provider.serverURL) • používateľ: \(provider.username)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }

                    Button {
                        Task { await appState.syncAllEnabledProviders() }
                    } label: {
                        Label(
                            appState.isSyncing ? "Synchronizujem všetky playlisty…" : "Synchronizovať katalóg a EPG teraz",
                            systemImage: "arrow.triangle.2.circlepath"
                        )
                    }
                }

                Section("Pridať nový Xtream Codes server") {
                    TextField("Názov poskytovateľa (napr. Môj IPTV 4K)", text: $name)
                    TextField("Server URL (napr. http://line.provider.tv:8080)", text: $serverURL)
                    TextField("Používateľské meno (Username)", text: $username)
                    SecureField("Heslo (Password)", text: $password)
                    Toggle("Preferovať MPEG-TS (.ts) pre Live TV cez KSPlayer", isOn: $preferTS)

                    Button("Uložiť a načítať kanály + VOD") {
                        guard !serverURL.isEmpty, !username.isEmpty else { return }
                        let account = XtreamProviderAccount(
                            displayName: name.isEmpty ? "Xtream Provider" : name,
                            serverURL: serverURL,
                            username: username,
                            password: password,
                            preferMPEGTSForLive: preferTS
                        )
                        Task {
                            await appState.addAndSyncProvider(account)
                            name = ""; serverURL = ""; username = ""; password = ""
                        }
                    }
                }

                Section("Prehrávač a TMDB 4K metadáta") {
                    Toggle("Primárny engine: KSPlayer (FFmpeg HW .ts / MKV / DTS)", isOn: $bindableState.preferKSPlayerEngine)
                    TextField("TMDB API kľúč (voliteľné pre SK popisy, 4K pozadia a hercov)", text: $bindableState.tmdbAPIKey)
                }
            }
            .navigationTitle("Nastavenia • myiptv.")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Hotovo") {
                        appState.persistState()
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Profile Switcher & Search Sheets

public struct ProfileSwitcherSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    public init() {}

    public var body: some View {
        VStack(spacing: 36) {
            Text("Kto pozerá myiptv.?")
                .font(.largeTitle.bold())

            HStack(spacing: 40) {
                ForEach(appState.profiles) { profile in
                    Button {
                        appState.activeProfile = profile
                        appState.unlockedCategoriesInSession.removeAll()
                        dismiss()
                    } label: {
                        VStack(spacing: 14) {
                            Text(profile.avatarInitial)
                                .font(.system(size: 48, weight: .bold))
                                .frame(width: 130, height: 130)
                                .background(BrandTheme.accentViolet.opacity(0.30), in: Circle())
                                .overlay(
                                    Circle().strokeBorder(
                                        appState.activeProfile.id == profile.id ? BrandTheme.accentViolet : Color.white.opacity(0.2),
                                        lineWidth: 3
                                    )
                                )
                            Text(profile.name)
                                .font(.title3.weight(.semibold))
                            if profile.isKidsProfile {
                                Text("Detský filter")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(60)
    }
}

public struct GlobalSearchSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    public init() {}

    public var body: some View {
        @Bindable var bindableState = appState
        let query = appState.searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let matches = (appState.movies + appState.series + appState.liveChannels).filter { item in
            guard !query.isEmpty else { return true }
            return item.title.lowercased().contains(query) || item.genres.joined(separator: " ").lowercased().contains(query)
        }

        NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 245), spacing: 26)], spacing: 34) {
                    ForEach(matches) { item in
                        MoviePosterCardView(item: item)
                    }
                }
                .padding(50)
            }
            .searchable(text: $bindableState.searchQuery, prompt: "Hľadať filmy, seriály, živé TV stanice alebo hercov…")
            .navigationTitle("Vyhľadávanie")
        }
    }
}
