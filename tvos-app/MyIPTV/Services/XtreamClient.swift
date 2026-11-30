import Foundation

// MARK: - Xtream Codes API Raw DTOs

public struct XtreamAuthResponse: Decodable {
    public let userInfo: UserInfo
    public let serverInfo: ServerInfo?

    enum CodingKeys: String, CodingKey {
        case userInfo = "user_info"
        case serverInfo = "server_info"
    }

    public struct UserInfo: Decodable {
        public let username: String?
        public let status: String?
        public let expDate: String?
        public let activeCons: FlexibleInt?
        public let maxConnections: FlexibleInt?

        enum CodingKeys: String, CodingKey {
            case username, status
            case expDate = "exp_date"
            case activeCons = "active_cons"
            case maxConnections = "max_connections"
        }
    }

    public struct ServerInfo: Decodable {
        public let url: String?
        public let port: String?
        public let httpsPort: String?
        public let serverProtocol: String?
        public let timezone: String?

        enum CodingKeys: String, CodingKey {
            case url, port, timezone
            case httpsPort = "https_port"
            case serverProtocol = "server_protocol"
        }
    }
}

public struct FlexibleInt: Decodable, Hashable {
    public let value: Int

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let intVal = try? container.decode(Int.self) {
            self.value = intVal
        } else if let strVal = try? container.decode(String.self), let parsed = Int(strVal) {
            self.value = parsed
        } else {
            self.value = 0
        }
    }
}

public struct FlexibleDouble: Decodable, Hashable {
    public let value: Double

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let dblVal = try? container.decode(Double.self) {
            self.value = dblVal
        } else if let strVal = try? container.decode(String.self), let parsed = Double(strVal) {
            self.value = parsed
        } else {
            self.value = 0
        }
    }
}

struct XtreamCategoryDTO: Decodable {
    let categoryID: String
    let categoryName: String

    enum CodingKeys: String, CodingKey {
        case categoryID = "category_id"
        case categoryName = "category_name"
    }
}

struct XtreamLiveStreamDTO: Decodable {
    let streamID: FlexibleInt
    let name: String
    let streamIcon: String?
    let epgChannelID: String?
    let categoryID: String?
    let tvArchive: FlexibleInt?
    let tvArchiveDuration: FlexibleInt?

    enum CodingKeys: String, CodingKey {
        case name
        case streamID = "stream_id"
        case streamIcon = "stream_icon"
        case epgChannelID = "epg_channel_id"
        case categoryID = "category_id"
        case tvArchive = "tv_archive"
        case tvArchiveDuration = "tv_archive_duration"
    }
}

struct XtreamVODStreamDTO: Decodable {
    let streamID: FlexibleInt
    let name: String
    let streamIcon: String?
    let rating: FlexibleDouble?
    let added: String?
    let categoryID: String?
    let containerExtension: String?
    let tmdbID: FlexibleInt?

    enum CodingKeys: String, CodingKey {
        case name, rating, added
        case streamID = "stream_id"
        case streamIcon = "stream_icon"
        case categoryID = "category_id"
        case containerExtension = "container_extension"
        case tmdbID = "tmdb"
    }
}

struct XtreamSeriesDTO: Decodable {
    let seriesID: FlexibleInt
    let name: String
    let cover: String?
    let plot: String?
    let cast: String?
    let director: String?
    let genre: String?
    let releaseDate: String?
    let rating: FlexibleDouble?
    let categoryID: String?
    let backdropPath: [String]?
    let youtubeTrailer: String?

    enum CodingKeys: String, CodingKey {
        case name, cover, plot, cast, director, genre, rating
        case seriesID = "series_id"
        case releaseDate = "releaseDate"
        case categoryID = "category_id"
        case backdropPath = "backdrop_path"
        case youtubeTrailer = "youtube_trailer"
    }
}

struct XtreamEPGWrapperDTO: Decodable {
    let epgListings: [XtreamEPGItemDTO]

    enum CodingKeys: String, CodingKey {
        case epgListings = "epg_listings"
    }
}

struct XtreamEPGItemDTO: Decodable {
    let id: String?
    let title: String
    let description: String?
    let startTimestamp: FlexibleInt?
    let stopTimestamp: FlexibleInt?
    let hasArchive: FlexibleInt?

    enum CodingKeys: String, CodingKey {
        case id, title, description
        case startTimestamp = "start_timestamp"
        case stopTimestamp = "stop_timestamp"
        case hasArchive = "has_archive"
    }
}

// MARK: - Xtream Codes Client Actor

public actor XtreamClient {
    private let session: URLSession

    public init(session: URLSession = .shared) {
        self.session = session
    }

    // MARK: Authentication & Account Check

    public func authenticate(account: XtreamProviderAccount) async throws -> XtreamAuthResponse {
        let url = try buildAPIURL(account: account, action: nil)
        let (data, response) = try await session.data(from: url)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return try JSONDecoder().decode(XtreamAuthResponse.self, from: data)
    }

    // MARK: Catalog Synchronization

    public func fetchLiveCatalog(account: XtreamProviderAccount) async throws -> ([MediaCategory], [MediaItem]) {
        async let categoriesData = fetchRaw(account: account, action: "get_live_categories")
        async let streamsData = fetchRaw(account: account, action: "get_live_streams")

        let catDTOs = try JSONDecoder().decode([XtreamCategoryDTO].self, from: try await categoriesData)
        let streamDTOs = try JSONDecoder().decode([XtreamLiveStreamDTO].self, from: try await streamsData)

        let categories = catDTOs.map { dto in
            MediaCategory(
                providerID: account.id,
                rawCategoryID: dto.categoryID,
                name: dto.categoryName,
                kind: .live,
                isAdultOrRestricted: Self.detectRestrictedCategory(dto.categoryName)
            )
        }

        let catLookup = Dictionary(uniqueKeysWithValues: catDTOs.map { ($0.categoryID, $0.categoryName) })
        let items = streamDTOs.map { dto in
            let catName = dto.categoryID.flatMap { catLookup[$0] } ?? "Live TV"
            return MediaItem(
                providerID: account.id,
                providerName: account.displayName,
                streamID: dto.streamID.value,
                kind: .live,
                title: dto.name,
                genres: [catName],
                categoryID: dto.categoryID ?? "all",
                synopsis: "Live broadcast • \(account.displayName)",
                posterURL: dto.streamIcon,
                backdropURL: dto.streamIcon,
                containerExtension: account.preferMPEGTSForLive ? "ts" : "m3u8",
                tvArchiveEnabled: (dto.tvArchive?.value ?? 0) == 1,
                tvArchiveDurationDays: dto.tvArchiveDuration?.value ?? 0,
                epgChannelID: dto.epgChannelID
            )
        }

        return (categories, items)
    }

    public func fetchVODCatalog(account: XtreamProviderAccount) async throws -> ([MediaCategory], [MediaItem]) {
        async let categoriesData = fetchRaw(account: account, action: "get_vod_categories")
        async let streamsData = fetchRaw(account: account, action: "get_vod_streams")

        let catDTOs = try JSONDecoder().decode([XtreamCategoryDTO].self, from: try await categoriesData)
        let streamDTOs = try JSONDecoder().decode([XtreamVODStreamDTO].self, from: try await streamsData)

        let categories = catDTOs.map { dto in
            MediaCategory(
                providerID: account.id,
                rawCategoryID: dto.categoryID,
                name: dto.categoryName,
                kind: .movie,
                isAdultOrRestricted: Self.detectRestrictedCategory(dto.categoryName)
            )
        }

        let catLookup = Dictionary(uniqueKeysWithValues: catDTOs.map { ($0.categoryID, $0.categoryName) })
        let items = streamDTOs.map { dto in
            let (cleanTitle, extractedYear) = Self.extractYear(from: dto.name)
            let catName = dto.categoryID.flatMap { catLookup[$0] } ?? "Movies"
            return MediaItem(
                providerID: account.id,
                providerName: account.displayName,
                streamID: dto.streamID.value,
                kind: .movie,
                title: cleanTitle,
                year: extractedYear,
                genres: [catName],
                categoryID: dto.categoryID ?? "all",
                posterURL: dto.streamIcon,
                backdropURL: dto.streamIcon,
                rating: dto.rating?.value,
                containerExtension: dto.containerExtension ?? "mp4",
                tmdbID: dto.tmdbID?.value,
                addedTimestamp: Double(dto.added ?? "") ?? Date().timeIntervalSince1970
            )
        }

        return (categories, items)
    }

    public func fetchSeriesCatalog(account: XtreamProviderAccount) async throws -> ([MediaCategory], [MediaItem]) {
        async let categoriesData = fetchRaw(account: account, action: "get_series_categories")
        async let seriesData = fetchRaw(account: account, action: "get_series")

        let catDTOs = try JSONDecoder().decode([XtreamCategoryDTO].self, from: try await categoriesData)
        let seriesDTOs = try JSONDecoder().decode([XtreamSeriesDTO].self, from: try await seriesData)

        let categories = catDTOs.map { dto in
            MediaCategory(
                providerID: account.id,
                rawCategoryID: dto.categoryID,
                name: dto.categoryName,
                kind: .series,
                isAdultOrRestricted: Self.detectRestrictedCategory(dto.categoryName)
            )
        }

        let catLookup = Dictionary(uniqueKeysWithValues: catDTOs.map { ($0.categoryID, $0.categoryName) })
        let items = seriesDTOs.map { dto in
            let genres = dto.genre?
                .split(separator: ",")
                .map { $0.trimmingCharacters(in: .whitespaces) } ?? [dto.categoryID.flatMap { catLookup[$0] } ?? "Series"]
            let year = dto.releaseDate.map { String($0.prefix(4)) }
            return MediaItem(
                providerID: account.id,
                providerName: account.displayName,
                streamID: dto.seriesID.value,
                kind: .series,
                title: dto.name,
                year: year,
                genres: genres,
                categoryID: dto.categoryID ?? "all",
                synopsis: dto.plot ?? "",
                posterURL: dto.cover,
                backdropURL: dto.backdropPath?.first ?? dto.cover,
                rating: dto.rating?.value,
                cast: dto.cast?.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) } ?? [],
                director: dto.director,
                trailerYouTubeKey: dto.youtubeTrailer
            )
        }

        return (categories, items)
    }

    // MARK: EPG & Catch-up

    public func fetchChannelEPG(account: XtreamProviderAccount, streamID: Int) async throws -> [EPGProgram] {
        let data = try await fetchRaw(
            account: account,
            action: "get_simple_data_table",
            extraQuery: [URLQueryItem(name: "stream_id", value: String(streamID))]
        )
        let wrapper = try JSONDecoder().decode(XtreamEPGWrapperDTO.self, from: data)
        return wrapper.epgListings.compactMap { item in
            guard let start = item.startTimestamp?.value,
                  let stop = item.stopTimestamp?.value,
                  start > 0, stop > start else { return nil }
            return EPGProgram(
                id: item.id ?? "\(streamID)_\(start)",
                channelStreamID: streamID,
                title: Self.decodeBase64IfPossible(item.title),
                descriptionText: Self.decodeBase64IfPossible(item.description ?? ""),
                startDate: Date(timeIntervalSince1970: TimeInterval(start)),
                endDate: Date(timeIntervalSince1970: TimeInterval(stop)),
                hasArchive: (item.hasArchive?.value ?? 0) == 1
            )
        }
    }

    // MARK: Stream URL Builders (Live HLS/TS, VOD, Series, Timeshift Catch-up)

    public nonisolated static func buildPlaybackURL(
        for item: MediaItem,
        account: XtreamProviderAccount,
        forceHLSFallback: Bool = false
    ) -> URL? {
        let base = account.serverURL
        let u = account.username.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? account.username
        let p = account.password.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? account.password

        switch item.kind {
        case .live:
            let ext = (!forceHLSFallback && account.preferMPEGTSForLive) ? "ts" : "m3u8"
            return URL(string: "\(base)/live/\(u)/\(p)/\(item.streamID).\(ext)")
        case .movie:
            return URL(string: "\(base)/movie/\(u)/\(p)/\(item.streamID).\(item.containerExtension)")
        case .series, .episode:
            return URL(string: "\(base)/series/\(u)/\(p)/\(item.streamID).\(item.containerExtension)")
        case .catchup:
            return URL(string: "\(base)/live/\(u)/\(p)/\(item.streamID).m3u8")
        }
    }

    /// Builds Xtream Codes TV Archive / Catch-up timeshift URL:
    /// `{server}/timeshift/{username}/{password}/{duration_minutes}/{YYYY-MM-DD:HH-mm}/{stream_id}.ts`
    public nonisolated static func buildCatchupURL(
        program: EPGProgram,
        account: XtreamProviderAccount,
        useHLS: Bool = false
    ) -> URL? {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd:HH-mm"
        let startStamp = formatter.string(from: program.startDate)
        let ext = useHLS ? "m3u8" : "ts"
        let u = account.username.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? account.username
        let p = account.password.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? account.password
        return URL(string: "\(account.serverURL)/timeshift/\(u)/\(p)/\(program.durationMinutes)/\(startStamp)/\(program.channelStreamID).\(ext)")
    }

    // MARK: Helpers

    private func buildAPIURL(
        account: XtreamProviderAccount,
        action: String?,
        extraQuery: [URLQueryItem] = []
    ) throws -> URL {
        guard var components = URLComponents(string: "\(account.serverURL)/player_api.php") else {
            throw URLError(.badURL)
        }
        var items = [
            URLQueryItem(name: "username", value: account.username),
            URLQueryItem(name: "password", value: account.password)
        ]
        if let action {
            items.append(URLQueryItem(name: "action", value: action))
        }
        items.append(contentsOf: extraQuery)
        components.queryItems = items
        guard let url = components.url else { throw URLError(.badURL) }
        return url
    }

    private func fetchRaw(
        account: XtreamProviderAccount,
        action: String,
        extraQuery: [URLQueryItem] = []
    ) async throws -> Data {
        let url = try buildAPIURL(account: account, action: action, extraQuery: extraQuery)
        let (data, response) = try await session.data(from: url)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return data
    }

    private nonisolated static func decodeBase64IfPossible(_ input: String) -> String {
        guard !input.isEmpty,
              let data = Data(base64Encoded: input),
              let decoded = String(data: data, encoding: .utf8) else {
            return input
        }
        return decoded
    }

    private nonisolated static func detectRestrictedCategory(_ name: String) -> Bool {
        let lower = name.lowercased()
        let markers = ["18+", "xxx", "adult", "erot", "for adults"]
        return markers.contains { lower.contains($0) }
    }

    private nonisolated static func extractYear(from rawName: String) -> (String, String?) {
        let pattern = #"\s*[\(\[](\d{4})[\)\]]\s*$"#
        if let regex = try? NSRegularExpression(pattern: pattern),
           let match = regex.firstMatch(in: rawName, range: NSRange(rawName.startIndex..., in: rawName)),
           let yearRange = Range(match.range(at: 1), in: rawName),
           let fullMatchRange = Range(match.range, in: rawName) {
            let year = String(rawName[yearRange])
            var clean = rawName
            clean.removeSubrange(fullMatchRange)
            return (clean.trimmingCharacters(in: .whitespaces), year)
        }
        return (rawName, nil)
    }
}
