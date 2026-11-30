import Foundation

// MARK: - Navigation & Browse Options

public enum MainTab: String, CaseIterable, Identifiable, Codable {
    case home = "Home"
    case liveTV = "Live TV"
    case movies = "Movies"
    case series = "Series"
    case sports = "Sports"
    case library = "Library"

    public var id: String { rawValue }

    public var localizedTitle: String {
        switch self {
        case .home: return "Home"
        case .liveTV: return "Live TV"
        case .movies: return "Movies"
        case .series: return "Series"
        case .sports: return "Sports"
        case .library: return "Library"
        }
    }
}

public enum SortOption: String, CaseIterable, Identifiable, Codable {
    case alphabetical = "A-Z"
    case recentlyAdded = "Recently Added"
    case topRated = "Rating"
    case releaseYear = "Year"

    public var id: String { rawValue }
}

// MARK: - Multi-Provider & User Profile

public struct UserProfile: Identifiable, Codable, Hashable {
    public var id: UUID
    public var name: String
    public var avatarInitial: String
    public var accentHex: String
    public var isKidsProfile: Bool
    public var parentalPin: String?
    public var lockedCategoryIDs: Set<String>

    public init(
        id: UUID = UUID(),
        name: String,
        avatarInitial: String,
        accentHex: String = "#7C5CFF",
        isKidsProfile: Bool = false,
        parentalPin: String? = "1234",
        lockedCategoryIDs: Set<String> = []
    ) {
        self.id = id
        self.name = name
        self.avatarInitial = avatarInitial
        self.accentHex = accentHex
        self.isKidsProfile = isKidsProfile
        self.parentalPin = parentalPin
        self.lockedCategoryIDs = lockedCategoryIDs
    }
}

public struct XtreamProviderAccount: Identifiable, Codable, Hashable {
    public var id: UUID
    public var displayName: String
    public var serverURL: String
    public var username: String
    public var password: String
    public var preferMPEGTSForLive: Bool
    public var isEnabled: Bool
    public var expirationDate: Date?
    public var maxConnections: Int?
    public var activeConnections: Int?

    public init(
        id: UUID = UUID(),
        displayName: String,
        serverURL: String,
        username: String,
        password: String,
        preferMPEGTSForLive: Bool = true,
        isEnabled: Bool = true,
        expirationDate: Date? = nil,
        maxConnections: Int? = nil,
        activeConnections: Int? = nil
    ) {
        self.id = id
        self.displayName = displayName
        self.serverURL = serverURL.trimmingCharacters(in: CharacterSet(charactersIn: "/ "))
        self.username = username
        self.password = password
        self.preferMPEGTSForLive = preferMPEGTSForLive
        self.isEnabled = isEnabled
        self.expirationDate = expirationDate
        self.maxConnections = maxConnections
        self.activeConnections = activeConnections
    }
}

// MARK: - Media Domain Models

public enum MediaKind: String, Codable, Hashable {
    case live
    case movie
    case series
    case episode
    case catchup
}

public struct MediaCategory: Identifiable, Codable, Hashable {
    public let id: String
    public let providerID: UUID
    public let rawCategoryID: String
    public let name: String
    public let kind: MediaKind
    public let isAdultOrRestricted: Bool

    public init(
        providerID: UUID,
        rawCategoryID: String,
        name: String,
        kind: MediaKind,
        isAdultOrRestricted: Bool = false
    ) {
        self.id = "\(providerID.uuidString)_\(kind.rawValue)_\(rawCategoryID)"
        self.providerID = providerID
        self.rawCategoryID = rawCategoryID
        self.name = name
        self.kind = kind
        self.isAdultOrRestricted = isAdultOrRestricted
    }
}

public struct MediaItem: Identifiable, Codable, Hashable {
    public let id: String
    public let providerID: UUID
    public let providerName: String
    public let streamID: Int
    public let kind: MediaKind
    public var title: String
    public var year: String?
    public var durationMinutes: Int?
    public var genres: [String]
    public var categoryID: String
    public var synopsis: String
    public var posterURL: String?
    public var backdropURL: String?
    public var rating: Double?
    public var containerExtension: String
    public var tmdbID: Int?
    public var cast: [String]
    public var director: String?
    public var trailerYouTubeKey: String?
    public var addedTimestamp: TimeInterval
    public var tvArchiveEnabled: Bool
    public var tvArchiveDurationDays: Int
    public var epgChannelID: String?

    public init(
        providerID: UUID,
        providerName: String,
        streamID: Int,
        kind: MediaKind,
        title: String,
        year: String? = nil,
        durationMinutes: Int? = nil,
        genres: [String] = [],
        categoryID: String = "all",
        synopsis: String = "",
        posterURL: String? = nil,
        backdropURL: String? = nil,
        rating: Double? = nil,
        containerExtension: String = "mp4",
        tmdbID: Int? = nil,
        cast: [String] = [],
        director: String? = nil,
        trailerYouTubeKey: String? = nil,
        addedTimestamp: TimeInterval = Date().timeIntervalSince1970,
        tvArchiveEnabled: Bool = false,
        tvArchiveDurationDays: Int = 0,
        epgChannelID: String? = nil
    ) {
        self.id = "\(providerID.uuidString)_\(kind.rawValue)_\(streamID)"
        self.providerID = providerID
        self.providerName = providerName
        self.streamID = streamID
        self.kind = kind
        self.title = title
        self.year = year
        self.durationMinutes = durationMinutes
        self.genres = genres
        self.categoryID = categoryID
        self.synopsis = synopsis
        self.posterURL = posterURL
        self.backdropURL = backdropURL
        self.rating = rating
        self.containerExtension = containerExtension
        self.tmdbID = tmdbID
        self.cast = cast
        self.director = director
        self.trailerYouTubeKey = trailerYouTubeKey
        self.addedTimestamp = addedTimestamp
        self.tvArchiveEnabled = tvArchiveEnabled
        self.tvArchiveDurationDays = tvArchiveDurationDays
        self.epgChannelID = epgChannelID
    }

    public var formattedDuration: String? {
        guard let mins = durationMinutes, mins > 0 else { return nil }
        let h = mins / 60
        let m = mins % 60
        return h > 0 ? "\(h) h \(String(format: "%02d", m)) min" : "\(m) min"
    }

    public var indexLetter: String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let first = trimmed.first else { return "#" }
        let upper = String(first).folding(options: .diacriticInsensitive, locale: .current).uppercased()
        if let char = upper.first, char.isLetter && char.isASCII {
            return String(char)
        }
        return "#"
    }
}

public struct SeriesEpisode: Identifiable, Codable, Hashable {
    public let id: String
    public let episodeNum: Int
    public let seasonNum: Int
    public let title: String
    public let synopsis: String
    public let durationMinutes: Int
    public let containerExtension: String
    public let stillURL: String?
    public let streamID: Int

    public init(
        id: String,
        episodeNum: Int,
        seasonNum: Int,
        title: String,
        synopsis: String,
        durationMinutes: Int,
        containerExtension: String = "mkv",
        stillURL: String? = nil,
        streamID: Int
    ) {
        self.id = id
        self.episodeNum = episodeNum
        self.seasonNum = seasonNum
        self.title = title
        self.synopsis = synopsis
        self.durationMinutes = durationMinutes
        self.containerExtension = containerExtension
        self.stillURL = stillURL
        self.streamID = streamID
    }
}

// MARK: - EPG & Catch-up (TV Archive)

public struct EPGProgram: Identifiable, Codable, Hashable {
    public let id: String
    public let channelStreamID: Int
    public let title: String
    public let descriptionText: String
    public let startDate: Date
    public let endDate: Date
    public let hasArchive: Bool

    public init(
        id: String = UUID().uuidString,
        channelStreamID: Int,
        title: String,
        descriptionText: String = "",
        startDate: Date,
        endDate: Date,
        hasArchive: Bool = false
    ) {
        self.id = id
        self.channelStreamID = channelStreamID
        self.title = title
        self.descriptionText = descriptionText
        self.startDate = startDate
        self.endDate = endDate
        self.hasArchive = hasArchive
    }

    public var isCurrentlyAiring: Bool {
        let now = Date()
        return now >= startDate && now < endDate
    }

    public var isPastCatchupAvailable: Bool {
        hasArchive && endDate <= Date()
    }

    public var liveProgress: Double {
        let total = endDate.timeIntervalSince(startDate)
        guard total > 0 else { return 0 }
        let elapsed = Date().timeIntervalSince(startDate)
        return min(max(elapsed / total, 0), 1)
    }

    public var durationMinutes: Int {
        max(1, Int(endDate.timeIntervalSince(startDate) / 60))
    }
}

// MARK: - Playback Progress ("Continue watching")

public struct WatchProgress: Identifiable, Codable, Hashable {
    public var id: String { mediaItem.id }
    public var mediaItem: MediaItem
    public var positionSeconds: Double
    public var durationSeconds: Double
    public var updatedAt: Date

    public init(mediaItem: MediaItem, positionSeconds: Double, durationSeconds: Double, updatedAt: Date = Date()) {
        self.mediaItem = mediaItem
        self.positionSeconds = positionSeconds
        self.durationSeconds = max(1, durationSeconds)
        self.updatedAt = updatedAt
    }

    public var progressFraction: Double {
        min(max(positionSeconds / durationSeconds, 0.02), 0.98)
    }

    public var remainingLabel: String {
        let remainingSec = max(0, Int(durationSeconds - positionSeconds))
        let mins = remainingSec / 60
        let h = mins / 60
        let m = mins % 60
        if h > 0 {
            return "\(h) h \(String(format: "%02d", m)) min left"
        }
        return "\(max(1, m)) min left"
    }
}
