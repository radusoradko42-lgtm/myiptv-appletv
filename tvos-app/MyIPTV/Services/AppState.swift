import Foundation
import Observation

@Observable
@MainActor
public final class AppState {
    // Navigation & Ambient UI State
    public var selectedTab: MainTab = .home
    public var skippedInitialXtreamLogin: Bool = false
    public var ambientBackdropURL: String? = nil
    public var searchQuery: String = ""
    public var selectedLiveCategory: String = "All"

    // Multi-Profile & Xtream Live TV Providers (NO VOD / Series!)
    public var profiles: [UserProfile]
    public var activeProfile: UserProfile
    public var providers: [XtreamProviderAccount] = []
    public var unlockedCategoriesInSession: Set<String> = []

    // Live TV Catalog & EPG
    public var liveCategories: [MediaCategory] = []
    public var liveChannels: [MediaItem] = []
    public var epgByStreamID: [Int: [EPGProgram]] = [:]

    // Prehraj.to Account, History, Search & Kodi Stream Picker State
    public var prehrajAccount = PrehrajToAccount()
    public var prehrajWatchedHistory: [PrehrajToStreamItem] = []
    public var prehrajSearchHistory: [String] = []
    public var savedCatalogFavorites: [CatalogMediaTitle] = []
    public var trendingMoviesCatalog: [CatalogMediaTitle] = []
    public var trendingSeriesCatalog: [CatalogMediaTitle] = []

    // Active Kodi Stream Picker Request ("Vyber stream")
    public struct StreamPickerContext: Identifiable, Hashable {
        public let id = UUID()
        public var displayTitle: String
        public var searchQuery: String
        public var posterURL: String?
        public var backdropURL: String?
    }
    public var activeStreamPicker: StreamPickerContext?
    public var activeSeriesEpisodesTitle: CatalogMediaTitle?

    // User Library & Playback State
    public var continueWatching: [WatchProgress] = []
    public var watchlistIDs: Set<String> = []
    public var preferKSPlayerEngine: Bool = true
    public var isSyncing: Bool = false
    public var syncStatusMessage: String = ""
    public var lastSyncError: String?

    // Custom Liquid Glass Overlays
    public var activePlaybackRequest: PlaybackRequest?
    public var showProfileOverlay: Bool = false
    public var showSettingsOverlay: Bool = false
    public var showSearchOverlay: Bool = false

    // Services
    public let pairingServer = RemotePairingServer()
    public let prehrajClient = PrehrajToClient()
    public let cinemetaClient = CinemetaCatalogClient()
    private let xtreamClient = XtreamClient()
    private let storageKey = "sk.myiptv.cleanState.v3"

    public struct SubtitleTrackItem: Hashable, Sendable {
        public let url: URL
        public let lang: String
    }

    public struct PlaybackRequest: Identifiable, Hashable {
        public let id = UUID()
        public let item: MediaItem
        public let streamURL: URL
        public let fallbackHLSURL: URL?
        public let startPositionSeconds: Double
        public let catchupProgram: EPGProgram?
        public let externalSubtitles: [SubtitleTrackItem]
        public let sourceBadge: String
    }

    public init() {
        let defaultProfile = UserProfile(name: "Hlavný", avatarInitial: "H")
        let kidsProfile = UserProfile(name: "Deti", avatarInitial: "D", accentHex: "#38BDF8", isKidsProfile: true)
        self.profiles = [defaultProfile, kidsProfile]
        self.activeProfile = defaultProfile

        loadPersistedState()
        setupPairingCallback()

        Task {
            if prehrajAccount.isConfigured {
                await prehrajClient.updateCredentials(email: prehrajAccount.email, password: prehrajAccount.password)
                _ = try? await refreshPrehrajPremiumStatus()
            }
            await loadInitialPrehrajCatalogs()
        }

        if hasConfiguredProviders {
            Task { await syncAllEnabledProviders() }
        } else {
            pairingServer.start()
        }
    }

    public var hasConfiguredProviders: Bool {
        !providers.isEmpty
    }

    public var shouldShowInitialLogin: Bool {
        !hasConfiguredProviders && !skippedInitialXtreamLogin
    }

    public var enabledProviderIDs: Set<UUID> {
        Set(providers.filter(\.isEnabled).map(\.id))
    }

    // MARK: - Live TV & Sports Filtering (Zero Xtream VOD!)

    public var liveCategoryNames: [String] {
        let names = liveCategories
            .filter { enabledProviderIDs.contains($0.providerID) && (!$0.isAdultOrRestricted || unlockedCategoriesInSession.contains($0.rawCategoryID)) }
            .map(\.name)
        var seen = Set<String>()
        let unique = names.filter { seen.insert($0).inserted }
        return ["All"] + unique
    }

    public var visibleLiveChannels: [MediaItem] {
        let restrictedRawIDs = Set(liveCategories.filter { $0.isAdultOrRestricted && !unlockedCategoriesInSession.contains($0.rawCategoryID) }.map(\.rawCategoryID))
        return liveChannels.filter { item in
            guard enabledProviderIDs.contains(item.providerID) else { return false }
            if restrictedRawIDs.contains(item.categoryID) { return false }
            if selectedLiveCategory != "All" && !item.genres.contains(selectedLiveCategory) {
                return false
            }
            return true
        }
    }

    public var sportsLiveChannels: [MediaItem] {
        let sportKeywords = ["sport", "šport", "f1", "ufc", "hokej", "hockey", "football", "futbal", "tenis", "premier", "arena", "nova sport", "canal+", "eurosport", "jojsport", "stvr šport"]
        return liveChannels.filter { item in
            guard enabledProviderIDs.contains(item.providerID) else { return false }
            let haystack = ([item.title] + item.genres).joined(separator: " ").lowercased()
            return sportKeywords.contains { haystack.contains($0) }
        }
    }

    // MARK: - Prehraj.to Premium Login, Catalogs & Stream Launching

    public func loadInitialPrehrajCatalogs() async {
        async let movies = cinemetaClient.fetchCatalog(type: "movie", catalogID: "top")
        async let series = cinemetaClient.fetchCatalog(type: "series", catalogID: "top")
        self.trendingMoviesCatalog = await movies
        self.trendingSeriesCatalog = await series
        if ambientBackdropURL == nil {
            ambientBackdropURL = trendingMoviesCatalog.first?.background ?? trendingMoviesCatalog.first?.poster
        }
    }

    @discardableResult
    public func loginPrehrajTo(email: String, password: String) async throws -> (isPremium: Bool, daysLeft: Int) {
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let status = try await prehrajClient.loginAndCheckPremium(email: cleanEmail, password: password)
        self.prehrajAccount = PrehrajToAccount(
            email: cleanEmail,
            password: password,
            isPremium: status.isPremium,
            premiumDaysLeft: status.daysLeft,
            lastVerifiedAt: Date()
        )
        persistState()
        return status
    }

    public func logoutPrehrajTo() async {
        await prehrajClient.updateCredentials(email: "", password: "")
        self.prehrajAccount = PrehrajToAccount()
        persistState()
    }

    @discardableResult
    public func refreshPrehrajPremiumStatus() async throws -> (isPremium: Bool, daysLeft: Int) {
        guard prehrajAccount.isConfigured else { return (false, 0) }
        return try await loginPrehrajTo(email: prehrajAccount.email, password: prehrajAccount.password)
    }

    public func openStreamPicker(for title: CatalogMediaTitle, episode: CatalogEpisode? = nil) {
        let query: String
        let display: String
        if let episode {
            query = "\(title.name) \(episode.codeLabel)"
            display = "\(title.name) • \(episode.codeLabel) – \(episode.name)"
        } else if let year = title.year, !year.isEmpty {
            query = "\(title.name) \(year)"
            display = "\(title.name) (\(year))"
        } else {
            query = title.name
            display = title.name
        }
        activeStreamPicker = StreamPickerContext(
            displayTitle: display,
            searchQuery: query,
            posterURL: title.poster,
            backdropURL: title.background ?? title.poster
        )
    }

    public func recordPrehrajSearchQuery(_ query: String) {
        let clean = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        prehrajSearchHistory.removeAll { $0.caseInsensitiveCompare(clean) == .orderedSame }
        prehrajSearchHistory.insert(clean, at: 0)
        if prehrajSearchHistory.count > 12 {
            prehrajSearchHistory = Array(prehrajSearchHistory.prefix(12))
        }
        persistState()
    }

    public func toggleCatalogFavorite(_ title: CatalogMediaTitle) {
        if let idx = savedCatalogFavorites.firstIndex(where: { $0.id == title.id }) {
            savedCatalogFavorites.remove(at: idx)
        } else {
            savedCatalogFavorites.insert(title, at: 0)
        }
        persistState()
    }

    public func isCatalogFavorite(_ title: CatalogMediaTitle) -> Bool {
        savedCatalogFavorites.contains { $0.id == title.id }
    }

    public func playPrehrajStream(_ stream: PrehrajToStreamItem, customDisplayTitle: String? = nil, customPoster: String? = nil) async throws {
        let resolved = try await prehrajClient.resolveStream(for: stream)

        // Save to Kodi-style Prehraj.to watched history
        prehrajWatchedHistory.removeAll { $0.hash == stream.hash }
        prehrajWatchedHistory.insert(stream, at: 0)
        if prehrajWatchedHistory.count > 40 {
            prehrajWatchedHistory = Array(prehrajWatchedHistory.prefix(40))
        }
        persistState()

        var mediaItem = stream.asPlayableMediaItem()
        if let customDisplayTitle, !customDisplayTitle.isEmpty {
            mediaItem.title = customDisplayTitle
        }
        if let customPoster {
            mediaItem.posterURL = customPoster
        }

        let startPos = continueWatching.first(where: { $0.mediaItem.id == mediaItem.id })?.positionSeconds ?? 0
        let subs = resolved.subtitles.map { SubtitleTrackItem(url: $0.url, lang: $0.lang) }
        let badge = resolved.isOriginalPremiumFile ? "Prehraj.to PREMIUM Originál" : "Prehraj.to Stream"

        activeStreamPicker = nil
        activePlaybackRequest = PlaybackRequest(
            item: mediaItem,
            streamURL: resolved.streamURL,
            fallbackHLSURL: resolved.streamURL,
            startPositionSeconds: startPos,
            catchupProgram: nil,
            externalSubtitles: subs,
            sourceBadge: badge
        )
    }

    // MARK: - Live TV & Resume Playback

    public func play(_ item: MediaItem, resumePosition: Double? = nil, catchupProgram: EPGProgram? = nil) {
        if item.kind == .prehrajTo, let ref = item.prehrajToRef {
            // Re-resolve signed CDN URL from ref "pt:vid:slug:hash"
            let parts = ref.split(separator: ":", omittingEmptySubsequences: false).map(String.init)
            if parts.count >= 4 {
                let dummyStream = PrehrajToStreamItem(
                    videoID: parts[1],
                    slug: parts[2],
                    hash: parts[3],
                    title: item.title,
                    sizeBytes: 0,
                    formattedSize: "",
                    durationSeconds: (item.durationMinutes ?? 120) * 60,
                    isHDFlag: true
                )
                Task {
                    if let resolved = try? await prehrajClient.resolveStream(for: dummyStream) {
                        let startPos = resumePosition ?? (continueWatching.first(where: { $0.mediaItem.id == item.id })?.positionSeconds ?? 0)
                        let subs = resolved.subtitles.map { SubtitleTrackItem(url: $0.url, lang: $0.lang) }
                        activePlaybackRequest = PlaybackRequest(
                            item: item,
                            streamURL: resolved.streamURL,
                            fallbackHLSURL: resolved.streamURL,
                            startPositionSeconds: startPos,
                            catchupProgram: nil,
                            externalSubtitles: subs,
                            sourceBadge: resolved.isOriginalPremiumFile ? "Prehraj.to PREMIUM" : "Prehraj.to"
                        )
                    }
                }
            }
            return
        }

        guard let account = providers.first(where: { $0.id == item.providerID }) ?? providers.first else { return }
        let startPos: Double = resumePosition ?? 0

        if let program = catchupProgram,
           let catchupURL = XtreamClient.buildCatchupURL(program: program, account: account, useHLS: !preferKSPlayerEngine) {
            let hlsFallback = XtreamClient.buildCatchupURL(program: program, account: account, useHLS: true)
            activePlaybackRequest = PlaybackRequest(
                item: item,
                streamURL: catchupURL,
                fallbackHLSURL: hlsFallback,
                startPositionSeconds: 0,
                catchupProgram: program,
                externalSubtitles: [],
                sourceBadge: "TV Archív • \(account.displayName)"
            )
            return
        }

        guard let primaryURL = XtreamClient.buildPlaybackURL(for: item, account: account, forceHLSFallback: !preferKSPlayerEngine) else {
            return
        }
        let fallbackURL = XtreamClient.buildPlaybackURL(for: item, account: account, forceHLSFallback: true)
        activePlaybackRequest = PlaybackRequest(
            item: item,
            streamURL: primaryURL,
            fallbackHLSURL: fallbackURL,
            startPositionSeconds: startPos,
            catchupProgram: nil,
            externalSubtitles: [],
            sourceBadge: account.displayName
        )
    }

    public func updatePlaybackProgress(for item: MediaItem, positionSeconds: Double, durationSeconds: Double) {
        guard item.kind == .prehrajTo else { return }
        continueWatching.removeAll { $0.mediaItem.id == item.id }
        if positionSeconds > 25 && positionSeconds < durationSeconds * 0.96 {
            let entry = WatchProgress(
                mediaItem: item,
                positionSeconds: positionSeconds,
                durationSeconds: durationSeconds,
                updatedAt: Date()
            )
            continueWatching.insert(entry, at: 0)
        }
        persistState()
    }

    // MARK: - Xtream Live TV Login & Sync (Exclusively Live Channels!)

    public func loginAndSyncNewProvider(
        displayName: String,
        serverURL: String,
        username: String,
        password: String,
        m3uLink: String = "",
        preferMPEGTS: Bool = true
    ) async throws {
        var resolvedServer = XtreamCredentialsParser.normalizeServerURL(serverURL)
        var resolvedUser = username.trimmingCharacters(in: .whitespacesAndNewlines)
        var resolvedPass = password.trimmingCharacters(in: .whitespacesAndNewlines)

        if let parsed = XtreamCredentialsParser.parseM3ULink(m3uLink.isEmpty ? serverURL : m3uLink) {
            resolvedServer = parsed.serverURL
            if resolvedUser.isEmpty { resolvedUser = parsed.username }
            if resolvedPass.isEmpty { resolvedPass = parsed.password }
        }

        guard !resolvedServer.isEmpty, !resolvedUser.isEmpty, !resolvedPass.isEmpty else {
            throw XtreamError.invalidCredentials
        }

        isSyncing = true
        lastSyncError = nil
        syncStatusMessage = "Overujem Xtream účet a sťahujem iba Live TV stanice…"

        let hostTitle = URL(string: resolvedServer)?.host ?? "Xtream Live TV"
        var account = XtreamProviderAccount(
            displayName: displayName.trimmingCharacters(in: .whitespaces).isEmpty ? hostTitle : displayName,
            serverURL: resolvedServer,
            username: resolvedUser,
            password: resolvedPass,
            preferMPEGTSForLive: preferMPEGTS,
            isEnabled: true
        )

        do {
            let auth = try await xtreamClient.authenticate(account: account)
            if let expRaw = auth.userInfo?.expDate?.value, let expEpoch = TimeInterval(expRaw) {
                account.expirationDate = Date(timeIntervalSince1970: expEpoch)
            }
            account.maxConnections = auth.userInfo?.maxConnections?.value
            account.activeConnections = auth.userInfo?.activeCons?.value

            providers.removeAll { $0.serverURL == account.serverURL && $0.username == account.username }
            providers.insert(account, at: 0)
            persistState()

            await syncAllEnabledProviders()
            showSettingsOverlay = false
        } catch {
            isSyncing = false
            syncStatusMessage = ""
            lastSyncError = error.localizedDescription
            throw error
        }
    }

    public func removeProvider(_ provider: XtreamProviderAccount) {
        providers.removeAll { $0.id == provider.id }
        liveCategories.removeAll { $0.providerID == provider.id }
        liveChannels.removeAll { $0.providerID == provider.id }
        persistState()
    }

    public func syncAllEnabledProviders() async {
        let activeAccounts = providers.filter(\.isEnabled)
        guard !activeAccounts.isEmpty else {
            liveCategories = []
            liveChannels = []
            return
        }

        isSyncing = true
        lastSyncError = nil
        syncStatusMessage = "Načítavam živé TV kanály (bez VOD balastu)…"

        var allLiveCats: [MediaCategory] = []
        var allLive: [MediaItem] = []

        for account in activeAccounts {
            do {
                let (lCats, lItems) = try await xtreamClient.fetchLiveCatalog(account: account)
                allLiveCats.append(contentsOf: lCats)
                allLive.append(contentsOf: lItems)
            } catch {
                lastSyncError = "\(account.displayName): \(error.localizedDescription)"
            }
        }

        self.liveCategories = allLiveCats
        self.liveChannels = allLive
        self.isSyncing = false
        self.syncStatusMessage = ""
        persistState()
    }

    public func loadEPGIfNeeded(for channel: MediaItem) async {
        if epgByStreamID[channel.streamID] != nil { return }
        guard let account = providers.first(where: { $0.id == channel.providerID }) else { return }
        if let programs = try? await xtreamClient.fetchChannelEPG(account: account, streamID: channel.streamID),
           !programs.isEmpty {
            epgByStreamID[channel.streamID] = programs
        }
    }

    // MARK: - QR Pairing Handler (Handles BOTH Xtream Live TV AND Prehraj.to Premium!)

    private func setupPairingCallback() {
        pairingServer.onCredentialsReceived = { [weak self] payload in
            guard let self else { return .failure(XtreamError.invalidCredentials) }

            if payload.mode == "prehrajto" {
                do {
                    let status = try await self.loginPrehrajTo(email: payload.prehrajEmail, password: payload.prehrajPassword)
                    let msg = status.isPremium
                        ? "Prehraj.to PREMIUM prihlásené! (Zostáva \(status.daysLeft) dní)"
                        : "Prehraj.to účet prihlásený (režim bez aktívneho Premium)."
                    return .success(msg)
                } catch {
                    return .failure(error)
                }
            }

            do {
                try await self.loginAndSyncNewProvider(
                    displayName: payload.displayName,
                    serverURL: payload.serverURL,
                    username: payload.username,
                    password: payload.password,
                    m3uLink: payload.m3uURL,
                    preferMPEGTS: true
                )
                return .success("Prihlásené! Načítaných \(self.liveChannels.count) živých TV staníc.")
            } catch {
                return .failure(error)
            }
        }
    }

    // MARK: - Persistence

    private struct PersistedSnapshot: Codable {
        var providers: [XtreamProviderAccount]
        var prehrajAccount: PrehrajToAccount
        var prehrajWatchedHistory: [PrehrajToStreamItem]
        var prehrajSearchHistory: [String]
        var savedCatalogFavorites: [CatalogMediaTitle]
        var continueWatching: [WatchProgress]
        var preferKSPlayerEngine: Bool
    }

    public func persistState() {
        let snapshot = PersistedSnapshot(
            providers: providers,
            prehrajAccount: prehrajAccount,
            prehrajWatchedHistory: prehrajWatchedHistory,
            prehrajSearchHistory: prehrajSearchHistory,
            savedCatalogFavorites: savedCatalogFavorites,
            continueWatching: continueWatching,
            preferKSPlayerEngine: preferKSPlayerEngine
        )
        if let data = try? JSONEncoder().encode(snapshot) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    private func loadPersistedState() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let snapshot = try? JSONDecoder().decode(PersistedSnapshot.self, from: data) else { return }
        self.providers = snapshot.providers
        self.prehrajAccount = snapshot.prehrajAccount
        self.prehrajWatchedHistory = snapshot.prehrajWatchedHistory
        self.prehrajSearchHistory = snapshot.prehrajSearchHistory
        self.savedCatalogFavorites = snapshot.savedCatalogFavorites
        self.continueWatching = snapshot.continueWatching
        self.preferKSPlayerEngine = snapshot.preferKSPlayerEngine
    }
}
