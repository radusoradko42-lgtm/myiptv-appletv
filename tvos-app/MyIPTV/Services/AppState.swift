import Foundation
import Observation

@Observable
@MainActor
public final class AppState {
    // Navigation & Ambient UI State
    public var selectedTab: MainTab = .home
    public var ambientBackdropURL: String? = nil
    public var searchQuery: String = ""
    public var sortOption: SortOption = .recentlyAdded
    public var selectedMovieCategory: String = "All"
    public var selectedSeriesCategory: String = "All"
    public var selectedLiveCategory: String = "All"

    // Multi-Profile & Multi-Provider State (Zero Demo Providers!)
    public var profiles: [UserProfile]
    public var activeProfile: UserProfile
    public var providers: [XtreamProviderAccount] = []
    public var unlockedCategoriesInSession: Set<String> = []

    // Real Synced Catalog & Categories
    public var liveCategories: [MediaCategory] = []
    public var movieCategories: [MediaCategory] = []
    public var seriesCategories: [MediaCategory] = []
    public var movies: [MediaItem] = []
    public var series: [MediaItem] = []
    public var liveChannels: [MediaItem] = []
    public var epgByStreamID: [Int: [EPGProgram]] = [:]

    // User Library & Settings
    public var continueWatching: [WatchProgress] = []
    public var watchlistIDs: Set<String> = []
    public var tmdbAPIKey: String = ""
    public var preferKSPlayerEngine: Bool = true
    public var isSyncing: Bool = false
    public var syncStatusMessage: String = ""
    public var lastSyncError: String?

    // Custom Liquid Glass Full-Screen Overlays (Replaces bright white tvOS system sheets!)
    public var activeDetailItem: MediaItem?
    public var activePlaybackRequest: PlaybackRequest?
    public var showProfileOverlay: Bool = false
    public var showSettingsOverlay: Bool = false
    public var showSearchOverlay: Bool = false

    // Wi-Fi QR Pairing Server
    public let pairingServer = RemotePairingServer()

    private let xtreamClient = XtreamClient()
    private let tmdbClient = TMDBClient()
    private let storageKey = "sk.myiptv.cleanState.v2"

    public struct PlaybackRequest: Identifiable, Hashable {
        public let id = UUID()
        public let item: MediaItem
        public let streamURL: URL
        public let fallbackHLSURL: URL?
        public let startPositionSeconds: Double
        public let catchupProgram: EPGProgram?
    }

    public init() {
        let defaultProfile = UserProfile(
            name: "Hlavný",
            avatarInitial: "H",
            accentHex: "#8B5CF6",
            isKidsProfile: false,
            parentalPin: "1234",
            lockedCategoryIDs: []
        )
        let kidsProfile = UserProfile(
            name: "Deti",
            avatarInitial: "D",
            accentHex: "#38BDF8",
            isKidsProfile: true,
            parentalPin: "1234",
            lockedCategoryIDs: []
        )

        self.profiles = [defaultProfile, kidsProfile]
        self.activeProfile = defaultProfile

        loadPersistedState()
        setupPairingCallback()

        if hasConfiguredProviders {
            Task {
                await syncAllEnabledProviders()
            }
        } else {
            pairingServer.start()
        }
    }

    public var hasConfiguredProviders: Bool {
        !providers.isEmpty
    }

    public var enabledProviderIDs: Set<UUID> {
        Set(providers.filter(\.isEnabled).map(\.id))
    }

    // MARK: - Dynamic Real Provider Categories

    public var liveCategoryNames: [String] {
        let names = liveCategories
            .filter { enabledProviderIDs.contains($0.providerID) && (!isCategoryRestricted($0) || unlockedCategoriesInSession.contains($0.rawCategoryID)) }
            .map(\.name)
        return ["All"] + deduplicatePreservingOrder(names)
    }

    public var movieCategoryNames: [String] {
        let names = movieCategories
            .filter { enabledProviderIDs.contains($0.providerID) && (!isCategoryRestricted($0) || unlockedCategoriesInSession.contains($0.rawCategoryID)) }
            .map(\.name)
        return ["All"] + deduplicatePreservingOrder(names)
    }

    public var seriesCategoryNames: [String] {
        let names = seriesCategories
            .filter { enabledProviderIDs.contains($0.providerID) && (!isCategoryRestricted($0) || unlockedCategoriesInSession.contains($0.rawCategoryID)) }
            .map(\.name)
        return ["All"] + deduplicatePreservingOrder(names)
    }

    public var hasLockedRestrictedCategories: Bool {
        (liveCategories + movieCategories + seriesCategories).contains {
            $0.isAdultOrRestricted && !unlockedCategoriesInSession.contains($0.rawCategoryID)
        }
    }

    // MARK: - Filtered Collections (Capped for 60fps Siri Remote performance)

    public var visibleMovies: [MediaItem] {
        filterAndSort(items: movies, categories: movieCategories, selectedCategoryName: selectedMovieCategory)
    }

    public var visibleSeries: [MediaItem] {
        filterAndSort(items: series, categories: seriesCategories, selectedCategoryName: selectedSeriesCategory)
    }

    public var visibleLiveChannels: [MediaItem] {
        let restrictedRawIDs = Set(liveCategories.filter { isCategoryRestricted($0) && !unlockedCategoriesInSession.contains($0.rawCategoryID) }.map(\.rawCategoryID))
        return liveChannels.filter { item in
            guard enabledProviderIDs.contains(item.providerID) else { return false }
            if restrictedRawIDs.contains(item.categoryID) { return false }
            if selectedLiveCategory != "All" && !item.genres.contains(selectedLiveCategory) {
                return false
            }
            return true
        }
    }

    public var sportsLiveAndVOD: [MediaItem] {
        let sportKeywords = ["sport", "šport", "f1", "ufc", "hokej", "hockey", "football", "futbal", "tenis", "premier", "arena", "nova sport", "canal+"]
        let all = liveChannels + movies
        return Array(all.filter { item in
            guard enabledProviderIDs.contains(item.providerID) else { return false }
            let haystack = ([item.title] + item.genres).joined(separator: " ").lowercased()
            return sportKeywords.contains { haystack.contains($0) }
        }.prefix(240))
    }

    public var watchlistItems: [MediaItem] {
        (movies + series + liveChannels).filter { watchlistIDs.contains($0.id) }
    }

    // MARK: - Parental Lock

    private func isCategoryRestricted(_ cat: MediaCategory) -> Bool {
        if cat.isAdultOrRestricted { return true }
        if activeProfile.lockedCategoryIDs.contains(cat.rawCategoryID) { return true }
        return false
    }

    public func unlockRestrictedCategories(enteredPIN: String) -> Bool {
        let expected = activeProfile.parentalPin ?? "1234"
        guard enteredPIN == expected else { return false }
        for cat in (liveCategories + movieCategories + seriesCategories) where cat.isAdultOrRestricted {
            unlockedCategoriesInSession.insert(cat.rawCategoryID)
        }
        return true
    }

    // MARK: - Watchlist & Progress

    public func toggleWatchlist(_ item: MediaItem) {
        if watchlistIDs.contains(item.id) {
            watchlistIDs.remove(item.id)
        } else {
            watchlistIDs.insert(item.id)
        }
        persistState()
    }

    public func isInWatchlist(_ item: MediaItem) -> Bool {
        watchlistIDs.contains(item.id)
    }

    public func updatePlaybackProgress(for item: MediaItem, positionSeconds: Double, durationSeconds: Double) {
        guard item.kind == .movie || item.kind == .series || item.kind == .episode else { return }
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

    // MARK: - Playback Launching (Live, VOD, Series, Catch-up)

    public func play(_ item: MediaItem, resumePosition: Double? = nil, catchupProgram: EPGProgram? = nil) {
        guard let account = providers.first(where: { $0.id == item.providerID }) ?? providers.first else { return }
        let startPos: Double = resumePosition ?? (continueWatching.first(where: { $0.mediaItem.id == item.id })?.positionSeconds ?? 0)

        if item.kind == .series {
            Task {
                if let (epID, epExt) = try? await xtreamClient.fetchFirstSeriesEpisodeID(account: account, seriesID: item.streamID) {
                    var epItem = item
                    let episodeMedia = MediaItem(
                        providerID: item.providerID,
                        providerName: item.providerName,
                        streamID: epID,
                        kind: .episode,
                        title: "\(item.title) • S01E01",
                        year: item.year,
                        genres: item.genres,
                        categoryID: item.categoryID,
                        synopsis: item.synopsis,
                        posterURL: item.posterURL,
                        backdropURL: item.backdropURL,
                        containerExtension: epExt
                    )
                    _ = epItem
                    launchResolvedPlayback(item: episodeMedia, account: account, startPos: startPos, catchupProgram: nil)
                }
            }
            return
        }

        launchResolvedPlayback(item: item, account: account, startPos: startPos, catchupProgram: catchupProgram)
    }

    private func launchResolvedPlayback(
        item: MediaItem,
        account: XtreamProviderAccount,
        startPos: Double,
        catchupProgram: EPGProgram?
    ) {
        if let program = catchupProgram,
           let catchupURL = XtreamClient.buildCatchupURL(program: program, account: account, useHLS: !preferKSPlayerEngine) {
            let hlsFallback = XtreamClient.buildCatchupURL(program: program, account: account, useHLS: true)
            activePlaybackRequest = PlaybackRequest(
                item: item,
                streamURL: catchupURL,
                fallbackHLSURL: hlsFallback,
                startPositionSeconds: 0,
                catchupProgram: program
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
            catchupProgram: nil
        )
    }

    // MARK: - Smart Login & Real Xtream Multi-Provider Sync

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
        syncStatusMessage = "Overujem prihlásenie k Xtream serveru…"

        let hostTitle = URL(string: resolvedServer)?.host ?? "Xtream IPTV"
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
            pairingServer.stop()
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
        movieCategories.removeAll { $0.providerID == provider.id }
        seriesCategories.removeAll { $0.providerID == provider.id }
        liveChannels.removeAll { $0.providerID == provider.id }
        movies.removeAll { $0.providerID == provider.id }
        series.removeAll { $0.providerID == provider.id }
        persistState()
        if providers.isEmpty {
            pairingServer.start()
        }
    }

    public func syncAllEnabledProviders() async {
        let activeAccounts = providers.filter(\.isEnabled)
        guard !activeAccounts.isEmpty else {
            liveChannels = []
            movies = []
            series = []
            return
        }

        isSyncing = true
        lastSyncError = nil
        syncStatusMessage = "Načítavam živé TV kanály, filmy a seriály…"

        var allLiveCats: [MediaCategory] = []
        var allMovieCats: [MediaCategory] = []
        var allSeriesCats: [MediaCategory] = []
        var allLive: [MediaItem] = []
        var allMovies: [MediaItem] = []
        var allSeries: [MediaItem] = []

        for account in activeAccounts {
            do {
                async let liveFetch = xtreamClient.fetchLiveCatalog(account: account)
                async let vodFetch = xtreamClient.fetchVODCatalog(account: account)
                async let seriesFetch = xtreamClient.fetchSeriesCatalog(account: account)

                let (lCats, lItems) = try await liveFetch
                let (mCats, mItems) = try await vodFetch
                let (sCats, sItems) = try await seriesFetch

                allLiveCats.append(contentsOf: lCats)
                allMovieCats.append(contentsOf: mCats)
                allSeriesCats.append(contentsOf: sCats)
                allLive.append(contentsOf: lItems)
                allMovies.append(contentsOf: mItems)
                allSeries.append(contentsOf: sItems)
            } catch {
                lastSyncError = "\(account.displayName): \(error.localizedDescription)"
            }
        }

        self.liveCategories = allLiveCats
        self.movieCategories = allMovieCats
        self.seriesCategories = allSeriesCats
        self.liveChannels = allLive
        self.movies = allMovies
        self.series = allSeries
        self.ambientBackdropURL = allMovies.first?.backdropURL ?? allSeries.first?.backdropURL ?? allLive.first?.backdropURL
        self.isSyncing = false
        self.syncStatusMessage = ""
        persistState()
    }

    public func enrichWithTMDBIfConfigured(_ item: MediaItem) async -> MediaItem {
        guard !tmdbAPIKey.isEmpty else { return item }
        let enriched = await tmdbClient.enrich(item: item, apiKey: tmdbAPIKey)
        if let idx = movies.firstIndex(where: { $0.id == item.id }) {
            movies[idx] = enriched
        } else if let idx = series.firstIndex(where: { $0.id == item.id }) {
            series[idx] = enriched
        }
        return enriched
    }

    public func loadEPGIfNeeded(for channel: MediaItem) async {
        if epgByStreamID[channel.streamID] != nil { return }
        guard let account = providers.first(where: { $0.id == channel.providerID }) else { return }
        if let programs = try? await xtreamClient.fetchChannelEPG(account: account, streamID: channel.streamID),
           !programs.isEmpty {
            epgByStreamID[channel.streamID] = programs
        }
    }

    // MARK: - Pairing Server Setup

    private func setupPairingCallback() {
        pairingServer.onCredentialsReceived = { [weak self] payload in
            guard let self else { return .failure(XtreamError.invalidCredentials) }
            if !payload.tmdbKey.isEmpty {
                self.tmdbAPIKey = payload.tmdbKey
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
                let countSummary = "\(self.liveChannels.count) TV staníc • \(self.movies.count) filmov • \(self.series.count) seriálov"
                return .success("Prihlásené! Načítaných \(countSummary).")
            } catch {
                return .failure(error)
            }
        }
    }

    // MARK: - Helpers & Persistence

    private func filterAndSort(items: [MediaItem], categories: [MediaCategory], selectedCategoryName: String) -> [MediaItem] {
        let restrictedRawIDs = Set(categories.filter { isCategoryRestricted($0) && !unlockedCategoriesInSession.contains($0.rawCategoryID) }.map(\.rawCategoryID))

        let filtered = items.filter { item in
            guard enabledProviderIDs.contains(item.providerID) else { return false }
            if restrictedRawIDs.contains(item.categoryID) { return false }
            if selectedCategoryName != "All" {
                let matches = item.genres.contains { $0.caseInsensitiveCompare(selectedCategoryName) == .orderedSame }
                if !matches { return false }
            }
            if !searchQuery.trimmingCharacters(in: .whitespaces).isEmpty {
                let q = searchQuery.lowercased()
                if !item.title.lowercased().contains(q) { return false }
            }
            return true
        }

        let sorted: [MediaItem]
        switch sortOption {
        case .alphabetical:
            sorted = filtered.sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
        case .recentlyAdded:
            sorted = filtered.sorted { $0.addedTimestamp > $1.addedTimestamp }
        case .topRated:
            sorted = filtered.sorted { ($0.rating ?? 0) > ($1.rating ?? 0) }
        case .releaseYear:
            sorted = filtered.sorted { ($0.year ?? "0") > ($1.year ?? "0") }
        }
        return Array(sorted.prefix(300))
    }

    private func deduplicatePreservingOrder(_ list: [String]) -> [String] {
        var seen = Set<String>()
        return list.filter { seen.insert($0).inserted }
    }

    private struct PersistedSnapshot: Codable {
        var providers: [XtreamProviderAccount]
        var watchlistIDs: Set<String>
        var continueWatching: [WatchProgress]
        var tmdbAPIKey: String
        var preferKSPlayerEngine: Bool
    }

    public func persistState() {
        let snapshot = PersistedSnapshot(
            providers: providers,
            watchlistIDs: watchlistIDs,
            continueWatching: continueWatching,
            tmdbAPIKey: tmdbAPIKey,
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
        self.watchlistIDs = snapshot.watchlistIDs
        self.continueWatching = snapshot.continueWatching
        self.tmdbAPIKey = snapshot.tmdbAPIKey
        self.preferKSPlayerEngine = snapshot.preferKSPlayerEngine
    }
}
