import SwiftUI

// MARK: - Dark Smoked Liquid Glass Settings & Accounts Manager (Xtream Live TV + Prehraj.to Premium)

public struct SettingsAndProvidersOverlayView: View {
    @Environment(AppState.self) private var appState
    @State private var showAddAccountView: Bool = false
    @State private var ptEmail: String = ""
    @State private var ptPassword: String = ""
    @State private var ptMessage: String?
    @State private var isCheckingPT: Bool = false

    public init() {}

    public var body: some View {
        if showAddAccountView {
            XtreamLoginView(showCancelButton: true) {
                showAddAccountView = false
            }
            .onExitCommand {
                showAddAccountView = false
            }
        } else {
            ZStack {
                Color.black.opacity(0.90).ignoresSafeArea()

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 26) {
                        // Top Header
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Nastavenia • Live TV & Prehraj.to")
                                    .font(.system(size: 38, weight: .bold))
                                    .foregroundStyle(.white)
                                Text("Správa Live TV (bez VOD balastu), Prehraj.to Premium a prehrávača")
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

                        // 1. Prehraj.to Premium Account Card
                        VStack(alignment: .leading, spacing: 16) {
                            HStack {
                                Label("Prehraj.to Premium účet", systemImage: "crown.fill")
                                    .font(.title3.bold())
                                    .foregroundStyle(Color(red: 0.98, green: 0.78, blue: 0.30))

                                Spacer()

                                if appState.prehrajAccount.isPremium {
                                    Text("👑 PREMIUM AKTÍVNE (\(appState.prehrajAccount.premiumDaysLeft) dní)")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(.green)
                                }
                            }

                            HStack(spacing: 16) {
                                TextField("Prehraj.to E-mail", text: $ptEmail)
                                    .keyboardType(.emailAddress)
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled(true)
                                    .environment(\.colorScheme, .dark)

                                SecureField("Prehraj.to Heslo", text: $ptPassword)
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled(true)
                                    .environment(\.colorScheme, .dark)

                                Button {
                                    isCheckingPT = true
                                    ptMessage = nil
                                    Task {
                                        do {
                                            let res = try await appState.loginPrehrajTo(email: ptEmail, password: ptPassword)
                                            ptMessage = res.isPremium
                                                ? "Prihlásené! PREMIUM aktívne (\(res.daysLeft) dní)."
                                                : "Prihlásené (účet bez aktívneho Premium)."
                                        } catch {
                                            ptMessage = error.localizedDescription
                                        }
                                        isCheckingPT = false
                                    }
                                } label: {
                                    Text(isCheckingPT ? "Overujem…" : "Uložiť účet")
                                        .font(.callout.weight(.bold))
                                }
                                .buttonStyle(LiquidGlassPillButtonStyle(prominentViolet: true))
                            }

                            if let ptMessage {
                                Text(ptMessage)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(ptMessage.contains("Prihlásené") ? .green : .orange)
                            }
                        }
                        .padding(28)
                        .background(LiquidGlassBackground(cornerRadius: 26))
                        .focusSection()

                        // 2. Connected Xtream Live TV Accounts Card
                        VStack(alignment: .leading, spacing: 18) {
                            HStack {
                                Text("Pripojené Xtream účty (iba Live TV stanice)")
                                    .font(.title3.bold())
                                    .foregroundStyle(.white)

                                Spacer()

                                Button {
                                    showAddAccountView = true
                                } label: {
                                    Label("Pridať Live TV účet (QR / URL)", systemImage: "plus.circle.fill")
                                        .font(.callout.weight(.bold))
                                }
                                .buttonStyle(LiquidGlassPillButtonStyle(prominentViolet: true, horizontalPadding: 22, verticalPadding: 11))

                                if !appState.providers.isEmpty {
                                    Button {
                                        Task { await appState.syncAllEnabledProviders() }
                                    } label: {
                                        Label(appState.isSyncing ? "Synchronizujem…" : "Obnoviť stanice", systemImage: "arrow.clockwise")
                                            .font(.callout.weight(.semibold))
                                    }
                                    .buttonStyle(LiquidGlassPillButtonStyle(horizontalPadding: 22, verticalPadding: 11))
                                }
                            }

                            if appState.providers.isEmpty {
                                Text("Zatiaľ nie je pridaný žiadny Xtream Live TV účet.")
                                    .foregroundStyle(.white.opacity(0.58))
                            } else {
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
                        }
                        .padding(28)
                        .background(LiquidGlassBackground(cornerRadius: 26))
                        .focusSection()

                        // 3. Video Engine Card
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Video Engine prehrávača")
                                .font(.title3.bold())
                                .foregroundStyle(.white)

                            HStack(spacing: 18) {
                                Button {
                                    appState.preferKSPlayerEngine = true
                                    appState.persistState()
                                } label: {
                                    Label("Primárny engine: TVVLCKit HW (.ts / MKV / AC3 / Titulky)", systemImage: appState.preferKSPlayerEngine ? "checkmark.circle.fill" : "circle")
                                }
                                .buttonStyle(LiquidGlassPillButtonStyle(isSelected: appState.preferKSPlayerEngine))

                                Button {
                                    appState.preferKSPlayerEngine = false
                                    appState.persistState()
                                } label: {
                                    Label("Primárny engine: Apple AVKit (MP4 / HLS)", systemImage: !appState.preferKSPlayerEngine ? "checkmark.circle.fill" : "circle")
                                }
                                .buttonStyle(LiquidGlassPillButtonStyle(isSelected: !appState.preferKSPlayerEngine))
                            }
                        }
                        .padding(28)
                        .background(LiquidGlassBackground(cornerRadius: 26))
                        .focusSection()
                    }
                    .padding(56)
                    .frame(maxWidth: 1440)
                }
            }
            .onAppear {
                if ptEmail.isEmpty { ptEmail = appState.prehrajAccount.email }
            }
            .onExitCommand {
                appState.persistState()
                appState.showSettingsOverlay = false
            }
        }
    }
}

// MARK: - Profile Switcher & Global Search (Live TV + Prehraj.to!)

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
    @State private var prehrajHits: [PrehrajToStreamItem] = []
    @State private var isSearchingPrehraj: Bool = false

    private let liveColumns = Array(repeating: GridItem(.flexible(), spacing: 22), count: 4)

    public init() {}

    public var body: some View {
        @Bindable var bindableState = appState
        let q = appState.searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        let liveMatches = Array(appState.liveChannels.filter {
            !q.isEmpty && $0.title.localizedCaseInsensitiveContains(q)
        }.prefix(16))

        ZStack {
            Color.black.opacity(0.93).ignoresSafeArea()

            VStack(alignment: .leading, spacing: 22) {
                HStack(spacing: 16) {
                    TextField("Hľadať TV stanicu alebo film / seriál na Prehraj.to…", text: $bindableState.searchQuery)
                        .environment(\.colorScheme, .dark)
                        .onSubmit {
                            searchPrehrajNow(q)
                        }

                    Button {
                        searchPrehrajNow(q)
                    } label: {
                        Label("Hľadať na Prehraj.to", systemImage: "magnifyingglass")
                    }
                    .buttonStyle(LiquidGlassPillButtonStyle(prominentViolet: true))

                    Button("Zavrieť") {
                        appState.showSearchOverlay = false
                    }
                    .buttonStyle(LiquidGlassPillButtonStyle())
                }
                .focusSection()

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 28) {
                        if !liveMatches.isEmpty {
                            VStack(alignment: .leading, spacing: 14) {
                                Text("Živé TV stanice (\(liveMatches.count))")
                                    .font(.title3.bold())
                                    .foregroundStyle(.white)

                                LazyVGrid(columns: liveColumns, spacing: 20) {
                                    ForEach(liveMatches) { ch in
                                        LiveChannelQuickCard(channel: ch)
                                    }
                                }
                            }
                            .focusSection()
                        }

                        if isSearchingPrehraj {
                            HStack(spacing: 12) {
                                ProgressView().tint(BrandTheme.accentViolet)
                                Text("Hľadám súbory na Prehraj.to…")
                                    .foregroundStyle(.white.opacity(0.8))
                            }
                        } else if !prehrajHits.isEmpty {
                            VStack(alignment: .leading, spacing: 14) {
                                Text("Výsledky z Prehraj.to (\(prehrajHits.count))")
                                    .font(.title3.bold())
                                    .foregroundStyle(.white)

                                LazyVStack(spacing: 12) {
                                    ForEach(prehrajHits) { stream in
                                        KodiTwoLineStreamRowButton(
                                            stream: stream,
                                            isPremiumAccount: appState.prehrajAccount.isPremium
                                        ) {
                                            appState.showSearchOverlay = false
                                            Task { try? await appState.playPrehrajStream(stream) }
                                        }
                                    }
                                }
                            }
                            .focusSection()
                        }
                    }
                    .padding(.vertical, 12)
                }
            }
            .padding(56)
        }
        .onExitCommand {
            appState.showSearchOverlay = false
        }
    }

    private func searchPrehrajNow(_ q: String) {
        guard !q.isEmpty else { return }
        isSearchingPrehraj = true
        Task {
            prehrajHits = (try? await appState.prehrajClient.search(query: q, limit: 32)) ?? []
            isSearchingPrehraj = false
        }
    }
}
