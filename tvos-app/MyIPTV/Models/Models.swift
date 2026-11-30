import Foundation

// MARK: - Navigation Tabs (Live TV + Sports + Kodi-style Prehraj.to + Library)

public enum MainTab: String, CaseIterable, Identifiable, Codable {
    case home = "Home"
    case liveTV = "Live TV"
    case sports = "Sports"
    case prehrajTo = "Prehraj.to"
    case library = "Library"

    public var id: String { rawValue }

    public var localizedTitle: String {
        switch self {
        case .home: return "Domov"
        case .liveTV: return "Live TV"
        case .sports: return "Šport"
        case .prehrajTo: return "Prehraj.to"
        case .library: return "Knižnica"
        }
    }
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
        accentHex: String = "#855CFF",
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

// MARK: - Prehraj.to Account & Stream Models (Kodi Addon Style)

public struct PrehrajToAccount: Codable, Hashable, Sendable {
    public var email: String
    public var password: String
    public var isPremium: Bool
    public var premiumDaysLeft: Int
    public var lastVerifiedAt: Date?

    public init(
        email: String = "",
        password: String = "",
        isPremium: Bool = false,
        premiumDaysLeft: Int = 0,
        lastVerifiedAt: Date? = nil
    ) {
        self.email = email
        self.password = password
        self.isPremium = isPremium
        self.premiumDaysLeft = premiumDaysLeft
        self.lastVerifiedAt = lastVerifiedAt
    }

    public var isConfigured: Bool {
        !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !password.isEmpty
    }
}

public enum StreamResolutionTier: String, Codable, Hashable, Sendable {
    case uhd4K = "4K"
    case fhd1080 = "1080"
    case hd720 = "720"
    case sd = "SD"

    public var topBadgeLabel: String {
        switch self {
        case .uhd4K: return "UHD"
        case .fhd1080: return "FHD"
        case .hd720: return "HD"
        case .sd: return "SD"
        }
    }
}

public struct PrehrajToStreamItem: Identifiable, Codable, Hashable, Sendable {
    public let id: String            // e.g. "pt:30598192:slug:hash" or "pt::slug:hash"
    public let videoID: String       // numeric ID when from JSON API or HTML data-video-id
    public let slug: String
    public let hash: String
    public let title: String
    public let sizeBytes: Int64
    public let formattedSize: String
    public let durationSeconds: Int
    public let isHDFlag: Bool
    public let thumbnailURL: String

    public init(
        videoID: String,
        slug: String,
        hash: String,
        title: String,
        sizeBytes: Int64,
        formattedSize: String,
        durationSeconds: Int,
        isHDFlag: Bool
    ) {
        self.id = "pt:\(videoID):\(slug):\(hash)"
        self.videoID = videoID
        self.slug = slug
        self.hash = hash
        self.title = title
        self.sizeBytes = sizeBytes
        self.formattedSize = formattedSize
        self.durationSeconds = durationSeconds
        self.isHDFlag = isHDFlag

        // Deterministic Prehraj.to CDN thumbnail URL: /h0/h1/h2/h3/h4/h5/hash/1.jpg
        let chars = Array(hash)
        if chars.count >= 6 {
            self.thumbnailURL = "https://thumb.prehrajto.cz/\(chars[0])/\(chars[1])/\(chars[2])/\(chars[3])/\(chars[4])/\(chars[5])/\(hash)/1.jpg"
        } else {
            self.thumbnailURL = ""
        }
    }

    // Parsed Kodi-style Stream Metadata Badges (Resolution, Audio Language, Codecs, Bitrate)
    public var resolutionTier: StreamResolutionTier {
        let u = title.uppercased()
        if u.contains("2160P") || u.contains("4K") || u.contains("UHD") {
            return .uhd4K
        }
        if u.contains("1080P") || u.contains("FULLHD") || u.contains("FHD") {
            return .fhd1080
        }
        if u.contains("720P") || isHDFlag {
            return .hd720
        }
        return .sd
    }

    public var detectedLanguageBadge: String {
        let u = " " + title.uppercased().replacingOccurrences(of: ".", with: " ").replacingOccurrences(of: "_", with: " ").replacingOccurrences(of: "-", with: " ") + " "
        let hasSK = u.contains(" SK ") || u.contains(" SKDAB") || u.contains(" SLOVAK") || u.contains("SK DAB")
        let hasCZ = u.contains(" CZ ") || u.contains(" CZDAB") || u.contains(" CZECH") || u.contains("CZ DAB") || u.contains(" CESK") || u.contains(" ČESK")
        let hasTIT = u.contains(" TIT ") || u.contains(" SUB ") || u.contains(" CZTIT") || u.contains(" SKTIT")

        if hasSK && hasCZ { return "SK / CZ" }
        if hasSK { return "SK" }
        if hasCZ { return "CZ" }
        if hasTIT { return "TIT" }
        return "ORIG"
    }

    public var isCzechOrSlovak: Bool {
        let badge = detectedLanguageBadge
        return badge == "SK" || badge == "CZ" || badge == "SK / CZ" || badge == "TIT"
    }

    public var detectedCodecBadges: [String] {
        let u = title.uppercased()
        var tags: [String] = []
        if u.contains("HEVC") || u.contains("X265") || u.contains("H265") || u.contains("H.265") {
            tags.append("HEVC")
        } else if u.contains("X264") || u.contains("H264") || u.contains("H.264") {
            tags.append("H.264")
        }
        if u.contains("DV") || u.contains("DOLBY.VISION") || u.contains("DOLBY VISION") {
            tags.append("Dolby Vision")
        } else if u.contains("HDR") {
            tags.append("HDR")
        }
        if u.contains("ATMOS") {
            tags.append("Atmos")
        } else if u.contains("EAC3") || u.contains("DDP") || u.contains("DD+") {
            tags.append("EAC3 5.1")
        } else if u.contains("AC3") || u.contains("5.1") {
            tags.append("AC3 5.1")
        } else if u.contains("DTS") {
            tags.append("DTS")
        } else if u.contains("AAC") {
            tags.append("AAC")
        }
        return tags
    }

    public var formattedDuration: String {
        guard durationSeconds > 0 else { return "" }
        let h = durationSeconds / 3600
        let m = (durationSeconds % 3600) / 60
        let s = durationSeconds % 60
        if h > 0 {
            return String(format: "%d:%02d:%02d", h, m, s)
        }
        return String(format: "%d:%02d", m, s)
    }

    public var formattedBitrate: String? {
        guard sizeBytes > 0 && durationSeconds > 60 else { return nil }
        let mbps = (Double(sizeBytes) * 8.0) / (Double(durationSeconds) * 1_000_000.0)
        guard mbps >= 0.2 && mbps < 150 else { return nil }
        return String(format: "%.1f Mb/s", mbps)
    }

    public func asPlayableMediaItem() -> MediaItem {
        MediaItem(
            providerID: UUID(uuidString: "99999999-9999-9999-9999-999999999999")!,
            providerName: "Prehraj.to",
            streamID: Int(videoID) ?? abs(hash.hashValue),
            kind: .prehrajTo,
            title: title,
            durationMinutes: durationSeconds > 0 ? max(1, durationSeconds / 60) : nil,
            genres: [detectedLanguageBadge, resolutionTier.rawValue],
            categoryID: "prehrajto",
            synopsis: [formattedSize, formattedBitrate, formattedDuration].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " • "),
            posterURL: thumbnailURL,
            backdropURL: thumbnailURL,
            containerExtension: "mkv",
            prehrajToRef: id
        )
    }
}

// MARK: - Kodi Catalog Title & Episode Models (Cinemeta / TMDB)

public struct CatalogMediaTitle: Identifiable, Codable, Hashable, Sendable {
    public let id: String        // IMDb ID e.g. "tt0167260"
    public let type: String      // "movie" or "series"
    public var name: String
    public var originalName: String?
    public var year: String?
    public var poster: String?
    public var background: String?
    public var imdbRating: String?
    public var genres: [String]
    public var descriptionText: String?

    public init(
        id: String,
        type: String,
        name: String,
        originalName: String? = nil,
        year: String? = nil,
        poster: String? = nil,
        background: String? = nil,
        imdbRating: String? = nil,
        genres: [String] = [],
        descriptionText: String? = nil
    ) {
        self.id = id
        self.type = type
        self.name = name
        self.originalName = originalName
        self.year = year
        self.poster = poster
        self.background = background
        self.imdbRating = imdbRating
        self.genres = genres
        self.descriptionText = descriptionText
    }
}

public struct CatalogEpisode: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let season: Int
    public let episode: Int
    public let name: String
    public let overview: String?
    public let thumbnail: String?
    public let released: String?

    public var codeLabel: String {
        String(format: "S%02dE%02d", season, episode)
    }
}

// MARK: - Live TV & Media Playback Domain Models

public enum MediaKind: String, Codable, Hashable, Sendable {
    case live
    case catchup
    case prehrajTo
}

public struct MediaCategory: Identifiable, Codable, Hashable, Sendable {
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

public struct MediaItem: Identifiable, Codable, Hashable, Sendable {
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
    public var tvArchiveEnabled: Bool
    public var tvArchiveDurationDays: Int
    public var epgChannelID: String?
    public var prehrajToRef: String?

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
        containerExtension: String = "ts",
        tvArchiveEnabled: Bool = false,
        tvArchiveDurationDays: Int = 0,
        epgChannelID: String? = nil,
        prehrajToRef: String? = nil
    ) {
        self.id = prehrajToRef ?? "\(providerID.uuidString)_\(kind.rawValue)_\(streamID)"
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
        self.tvArchiveEnabled = tvArchiveEnabled
        self.tvArchiveDurationDays = tvArchiveDurationDays
        self.epgChannelID = epgChannelID
        self.prehrajToRef = prehrajToRef
    }
}

// MARK: - EPG & Catch-up (TV Archive)

public struct EPGProgram: Identifiable, Codable, Hashable, Sendable {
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

// MARK: - Playback Progress ("Pokračovať v sledovaní")

public struct WatchProgress: Identifiable, Codable, Hashable, Sendable {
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
            return "\(h) h \(String(format: "%02d", m)) min zostáva"
        }
        return "\(max(1, m)) min zostáva"
    }
}
