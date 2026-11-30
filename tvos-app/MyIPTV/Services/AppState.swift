import Foundation
import Observation

@Observable
@MainActor
public final class AppState {
    // Navigation & Ambient UI State
    public var selectedTab: MainTab = .home
    public var ambientBackdropURL: String? = "asset://saltmere"
    public var searchQuery: String = ""
    public var sortOption: SortOption = .alphabetical
    public var selectedMovieCategory: String = "All"
    public var selectedSeriesCategory: String = "All"
    public var selectedLiveCategory: String = "All"

    // Multi-Profile & Multi-Provider State
    public var profiles: [UserProfile]
    public var activeProfile: UserProfile
    public var providers: [XtreamProviderAccount]
    public var unlockedCategoriesInSession: Set<String> = []

    // Catalog State
    public var movies: [MediaItem] = []
    public var series: [MediaItem] = []
    public var liveChannels: [MediaItem] = []
    public var epgByStreamID: [Int: [EPGProgram]] = [:]

    // User Library & Sync Settings
    public var continueWatching: [WatchProgress] = []
    public var watchlistIDs: Set<String> = []
    public var tmdbAPIKey: String = ""
    public var preferKSPlayerEngine: Bool = true
    public var isSyncing: Bool = false
    public var lastSyncError: String?

    // Active Presentation Modals
    public var activeDetailItem: MediaItem?
    public var activePlaybackRequest: PlaybackRequest?
    public var showProfileSwitcher: Bool = false
    public var showSettingsSheet: Bool = false
    public var showSearchSheet: Bool = false

    private let xtreamClient = XtreamClient()
    private let tmdbClient = TMDBClient()
    private let storageKey = "sk.myiptv.persistedState.v1"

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
            name: "Samuel",
            avatarInitial: "S",
            accentHex: "#7C5CFF",
            isKidsProfile: false,
            parentalPin: "1234",
            lockedCategoryIDs: ["adult_locked"]
        )
        let kidsProfile = UserProfile(
            name: "Deti",
            avatarInitial: "D",
            accentHex: "#38BDF8",
            isKidsProfile: true,
            parentalPin: "1234",
            lockedCategoryIDs: ["adult_locked", "action", "drama"]
        )

        self.profiles = [defaultProfile, kidsProfile]
        self.activeProfile = defaultProfile
        self.providers = [DemoCatalog.demoProviderA, DemoCatalog.demoProviderB]
        self.movies = DemoCatalog.movies
        self.series = DemoCatalog.series
        self.liveChannels = DemoCatalog.liveChannels
        self.continueWatching = DemoCatalog.initialContinueWatching
        self.watchlistIDs = [DemoCatalog.movies[2].id, DemoCatalog.movies[3].id]

        for ch in DemoCatalog.liveChannels {
            self.epgByStreamID[ch.streamID] = DemoCatalog.sampleEPG(for: ch.streamID)
        }

        loadPersistedState()
    }

    // MARK: - Computed Filtered Collections

    public var enabledProviderIDs: Set<UUID> {
        Set(providers.filter(\.isEnabled).map(\.id))
    }

    public var visibleMovies: [MediaItem] {
        filterAndSort(items: movies, selectedGenre: selectedMovieCategory)
    }

    public var visibleSeries: [MediaItem] {
        filterAndSort(items: series, selectedGenre: selectedSeriesCategory)
    }

    public var visibleLiveChannels: [MediaItem] {
        liveChannels.filter { item in
            guard enabledProviderIDs.contains(item.providerID) else { return false }
            if isCategoryLocked(item.categoryID) { return false }
            if selectedLiveCategory != "All" && !item.genres.contains(selectedLiveCategory) {
                return false
            }
            return true
        }
    }

    public var sportsLiveAndVOD: [MediaItem] {
        let sportKeywords = ["sport", "šport", "football", "motorsport", "f1", "hokej", "tenis", "ufc"]
        let all = liveChannels + movies
        return all.filter { item in
            guard enabledProviderIDs.contains(item.providerID) else { return false }
            let haystack = ([item.title] + item.genres).joined(separator: " ").lowercased()
            return sportKeywords.contains { haystack.contains($0) }
        }
    }

    public var watchlistItems: [MediaItem] {
        (movies + series + liveChannels).filter { watchlistIDs.contains($0.id) }
    }

    public var movieGenrePills: [String] {
        ["All", "Action", "Adventure", "Drama", "Science fiction", "Animation"]
    }

    // MARK: - Parental Lock

    public func isCategoryLocked(_ categoryID: String) -> Bool {
        if activeProfile.isKidsProfile && (categoryID == "adult_locked" || categoryID == "action") {
            return !unlockedCategoriesInSession.contains(categoryID)
        }
        if activeProfile.lockedCategoryIDs.contains(categoryID) || categoryID == "adult_locked" {
            return !unlockedCategoriesInSession.contains(categoryID)
        }
        return false
    }

    public func unlockCategory(_ categoryID: String, enteredPIN: String) -> Bool {
        let expected = activeProfile.parentalPin ?? "1234"
        guard enteredPIN == expected else { return false }
        unlockedCategoriesInSession.insert(categoryID)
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
        if positionSeconds > 30 && positionSeconds < durationSeconds * 0.96 {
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

    // MARK: - Playback Launching (Live, VOD, Catch-up Timeshift)

    public func play(_ item: MediaItem, resumePosition: Double? = nil, catchupProgram: EPGProgram? = nil) {
        let account = providers.first(where: { $0.id == item.providerID }) ?? DemoCatalog.demoProviderA
        let startPos: Double = resumePosition ?? (continueWatching.first(where: { $0.mediaItem.id == item.id })?.positionSeconds ?? 0)

        // Demo fallback stream (Apple 4K HLS bipbop / Tears of Steel) when using built-in demo host
        if account.serverURL.contains(".myiptv.local") {
            let demoStream = URL(string: "https://devstreaming-cdn.apple.com/videos/streaming/examples/adv_dv_atmos/main.m3u8")!
            activePlaybackRequest = PlaybackRequest(
                item: item,
                streamURL: demoStream,
                fallbackHLSURL: demoStream,
                startPositionSeconds: catchupProgram != nil ? 0 : startPos,
                catchupProgram: catchupProgram
            )
            return
        }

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

    // MARK: - Real Xtream Codes Multi-Provider Sync & TMDB Enrichment

    public func addAndSyncProvider(_ account: XtreamProviderAccount) async {
        providers.append(account)
        persistState()
        await syncAllEnabledProviders()
    }

    public func syncAllEnabledProviders() async {
        let realProviders = providers.filter { $0.isEnabled && !$0.serverURL.contains(".myiptv.local") }
        guard !realProviders.isEmpty else { return }

        isSyncing = true
        lastSyncError = nil

        var aggregatedMovies: [MediaItem] = DemoCatalog.movies
        var aggregatedSeries: [MediaItem] = DemoCatalog.series
        var aggregatedLive: [MediaItem] = DemoCatalog.liveChannels

        for index in providers.indices {
            let account = providers[index]
            guard account.isEnabled, !account.serverURL.contains(".myiptv.local") else { continue }
            do {
                let auth = try await xtreamClient.authenticate(account: account)
                if let expRaw = auth.userInfo.expDate, let expEpoch = TimeInterval(expRaw) {
                    providers[index].expirationDate = Date(timeIntervalSince1970: expEpoch)
                }
                providers[index].maxConnections = auth.userInfo.maxConnections?.value
                providers[index].activeConnections = auth.userInfo.activeCons?.value

                async let liveFetch = xtreamClient.fetchLiveCatalog(account: account)
                async let vodFetch = xtreamClient.fetchVODCatalog(account: account)
                async let seriesFetch = xtreamClient.fetchSeriesCatalog(account: account)

                let (_, liveItems) = try await liveFetch
                let (_, vodItems) = try await vodFetch
                let (_, serItems) = try await seriesFetch

                aggregatedLive.insert(contentsOf: liveItems, at: 0)
                aggregatedMovies.insert(contentsOf: vodItems, at: 0)
                aggregatedSeries.insert(contentsOf: serItems, at: 0)
            } catch {
                lastSyncError = "Chyba synchronizácie (\(account.displayName)): \(error.localizedDescription)"
            }
        }

        self.liveChannels = aggregatedLive
        self.movies = aggregatedMovies
        self.series = aggregatedSeries
        self.isSyncing = false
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
        guard let account = providers.first(where: { $0.id == channel.providerID }),
              !account.serverURL.contains(".myiptv.local") else { return }
        if let programs = try? await xtreamClient.fetchChannelEPG(account: account, streamID: channel.streamID),
           !programs.isEmpty {
            epgByStreamID[channel.streamID] = programs
        }
    }

    // MARK: - Helpers & Persistence

    private func filterAndSort(items: [MediaItem], selectedGenre: String) -> [MediaItem] {
        let filtered = items.filter { item in
            guard enabledProviderIDs.contains(item.providerID) else { return false }
            if isCategoryLocked(item.categoryID) { return false }
            if selectedGenre != "All" {
                let matchesGenre = item.genres.contains { $0.caseInsensitiveCompare(selectedGenre) == .orderedSame }
                if !matchesGenre { return false }
            }
            if !searchQuery.trimmingCharacters(in: .whitespaces).isEmpty {
                let q = searchQuery.lowercased()
                let inTitle = item.title.lowercased().contains(q)
                let inCast = item.cast.joined(separator: " ").lowercased().contains(q)
                if !inTitle && !inCast { return false }
            }
            return true
        }

        switch sortOption {
        case .alphabetical:
            return filtered.sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
        case .recentlyAdded:
            return filtered.sorted { $0.addedTimestamp > $1.addedTimestamp }
        case .topRated:
            return filtered.sorted { ($0.rating ?? 0) > ($1.rating ?? 0) }
        case .releaseYear:
            return filtered.sorted { ($0.year ?? "0") > ($1.year ?? "0") }
        }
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
