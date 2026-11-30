import Foundation

// MARK: - Smart Xtream / M3U Credentials Parser

public enum XtreamCredentialsParser {
    public struct ParsedCredentials: Sendable {
        public var serverURL: String
        public var username: String
        public var password: String
    }

    /// Parses a full M3U URL like `http://host:8080/get.php?username=abc&password=123`
    public static func parseM3ULink(_ rawLink: String) -> ParsedCredentials? {
        let trimmed = rawLink.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let withScheme = trimmed.contains("://") ? trimmed : "http://\(trimmed)"
        guard let comps = URLComponents(string: withScheme),
              let scheme = comps.scheme,
              let host = comps.host else { return nil }

        let portPart = comps.port.map { ":\($0)" } ?? ""
        let origin = "\(scheme)://\(host)\(portPart)"
        let queryItems = comps.queryItems ?? []
        let user = queryItems.first(where: { $0.name.lowercased() == "username" })?.value ?? ""
        let pass = queryItems.first(where: { $0.name.lowercased() == "password" })?.value ?? ""
        guard !user.isEmpty, !pass.isEmpty else { return nil }
        return ParsedCredentials(serverURL: origin, username: user, password: pass)
    }

    /// Normalizes user-entered server URL (`server.tv:8080` -> `http://server.tv:8080`)
    public static func normalizeServerURL(_ raw: String) -> String {
        var s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !s.isEmpty else { return "" }
        if !s.lowercased().hasPrefix("http://") && !s.lowercased().hasPrefix("https://") {
            s = "http://\(s)"
        }
        if let comps = URLComponents(string: s), let scheme = comps.scheme, let host = comps.host {
            let portPart = comps.port.map { ":\($0)" } ?? ""
            let cleanPath = comps.path
                .replacingOccurrences(of: "/player_api.php", with: "")
                .replacingOccurrences(of: "/get.php", with: "")
                .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            return cleanPath.isEmpty ? "\(scheme)://\(host)\(portPart)" : "\(scheme)://\(host)\(portPart)/\(cleanPath)"
        }
        return s.trimmingCharacters(in: CharacterSet(charactersIn: "/ "))
    }
}

// MARK: - Resilient Xtream Codes DTOs (Handles String/Int/Null quirks across all Xtream panels)

public struct FlexibleString: Decodable, Hashable, Sendable {
    public let value: String

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let str = try? container.decode(String.self) {
            self.value = str
        } else if let intVal = try? container.decode(Int.self) {
            self.value = String(intVal)
        } else if let dblVal = try? container.decode(Double.self) {
            self.value = String(dblVal)
        } else {
            self.value = ""
        }
    }
}

public struct FlexibleStringArray: Decodable, Hashable, Sendable {
    public let values: [String]

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let arr = try? container.decode([String].self) {
            self.values = arr.filter { !$0.isEmpty }
        } else if let single = try? container.decode(String.self), !single.isEmpty {
            self.values = [single]
        } else {
            self.values = []
        }
    }
}

public struct FlexibleInt: Decodable, Hashable, Sendable {
    public let value: Int

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let intVal = try? container.decode(Int.self) {
            self.value = intVal
        } else if let strVal = try? container.decode(String.self), let parsed = Int(strVal.trimmingCharacters(in: .whitespaces)) {
            self.value = parsed
        } else if let dblVal = try? container.decode(Double.self) {
            self.value = Int(dblVal)
        } else {
            self.value = 0
        }
    }
}

public struct FlexibleDouble: Decodable, Hashable, Sendable {
    public let value: Double

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let dblVal = try? container.decode(Double.self) {
            self.value = dblVal
        } else if let intVal = try? container.decode(Int.self) {
            self.value = Double(intVal)
        } else if let strVal = try? container.decode(String.self),
                  let parsed = Double(strVal.replacingOccurrences(of: ",", with: ".").trimmingCharacters(in: .whitespaces)) {
            self.value = parsed
        } else {
            self.value = 0
        }
    }
}

public struct XtreamAuthResponse: Decodable, Sendable {
    public let userInfo: UserInfo?

    enum CodingKeys: String, CodingKey {
        case userInfo = "user_info"
    }

    public struct UserInfo: Decodable, Sendable {
        public let username: FlexibleString?
        public let status: FlexibleString?
        public let auth: FlexibleInt?
        public let expDate: FlexibleString?
        public let activeCons: FlexibleInt?
        public let maxConnections: FlexibleInt?

        enum CodingKeys: String, CodingKey {
            case username, status, auth
            case expDate = "exp_date"
            case activeCons = "active_cons"
            case maxConnections = "max_connections"
        }
    }
}

struct XtreamCategoryDTO: Decodable {
    let categoryID: FlexibleString
    let categoryName: FlexibleString

    enum CodingKeys: String, CodingKey {
        case categoryID = "category_id"
        case categoryName = "category_name"
    }
}

struct XtreamLiveStreamDTO: Decodable {
    let streamID: FlexibleInt?
    let name: FlexibleString?
    let streamIcon: FlexibleString?
    let epgChannelID: FlexibleString?
    let categoryID: FlexibleString?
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
    let streamID: FlexibleInt?
    let name: FlexibleString?
    let streamIcon: FlexibleString?
    let rating: FlexibleDouble?
    let added: FlexibleString?
    let categoryID: FlexibleString?
    let containerExtension: FlexibleString?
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
    let seriesID: FlexibleInt?
    let name: FlexibleString?
    let cover: FlexibleString?
    let plot: FlexibleString?
    let cast: FlexibleString?
    let director: FlexibleString?
    let genre: FlexibleString?
    let releaseDate: FlexibleString?
    let rating: FlexibleDouble?
    let categoryID: FlexibleString?
    let backdropPath: FlexibleStringArray?
    let youtubeTrailer: FlexibleString?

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
    let epgListings: [XtreamEPGItemDTO]?

    enum CodingKeys: String, CodingKey {
        case epgListings = "epg_listings"
    }
}

struct XtreamEPGItemDTO: Decodable {
    let id: FlexibleString?
    let title: FlexibleString?
    let description: FlexibleString?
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

public enum XtreamError: LocalizedError {
    case invalidServerURL
    case invalidCredentials
    case badHTTPStatus(Int)

    public var errorDescription: String? {
        switch self {
        case .invalidServerURL:
            return "Neplatná adresa Xtream servera. Skontrolujte URL (napr. http://server.tv:8080)."
        case .invalidCredentials:
            return "Prihlásenie zlyhalo — nesprávne meno, heslo alebo exspirovaný účet."
        case .badHTTPStatus(let code):
            return "Xtream server vrátil chybu HTTP \(code)."
        }
    }
}

// MARK: - Xtream Codes Client Actor

public actor XtreamClient {
    private let session: URLSession

    public init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 90
        config.httpAdditionalHeaders = [
            "User-Agent": "IPTVSmartersPro/1.1.1 (AppleTV; tvOS 17.0)",
            "Accept": "application/json, */*"
        ]
        self.session = URLSession(configuration: config)
    }

    public func authenticate(account: XtreamProviderAccount) async throws -> XtreamAuthResponse {
        let data = try await fetchRaw(account: account, action: nil)
        let decoded = try JSONDecoder().decode(XtreamAuthResponse.self, from: data)
        if let authFlag = decoded.userInfo?.auth?.value, authFlag == 0 {
            throw XtreamError.invalidCredentials
        }
        if let status = decoded.userInfo?.status?.value.lowercased(),
           !status.isEmpty && status != "active" && status != "trial" {
            throw XtreamError.invalidCredentials
        }
        return decoded
    }

    public func fetchLiveCatalog(account: XtreamProviderAccount) async throws -> ([MediaCategory], [MediaItem]) {
        async let categoriesData = fetchRaw(account: account, action: "get_live_categories")
        async let streamsData = fetchRaw(account: account, action: "get_live_streams")

        let catDTOs = (try? JSONDecoder().decode([XtreamCategoryDTO].self, from: try await categoriesData)) ?? []
        let streamDTOs = (try? JSONDecoder().decode([XtreamLiveStreamDTO].self, from: try await streamsData)) ?? []

        let categories = catDTOs.compactMap { dto -> MediaCategory? in
            let name = dto.categoryName.value.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty else { return nil }
            return MediaCategory(
                providerID: account.id,
                rawCategoryID: dto.categoryID.value,
                name: name,
                kind: .live,
                isAdultOrRestricted: Self.detectRestrictedCategory(name)
            )
        }

        let catLookup = Dictionary(uniqueKeysWithValues: categories.map { ($0.rawCategoryID, $0.name) })
        let items: [MediaItem] = streamDTOs.compactMap { dto in
            guard let id = dto.streamID?.value, id > 0 else { return nil }
            let rawName = dto.name?.value.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            guard !rawName.isEmpty else { return nil }
            let rawCat = dto.categoryID?.value ?? "all"
            let catName = catLookup[rawCat] ?? "Live TV"
            let icon = dto.streamIcon?.value
            return MediaItem(
                providerID: account.id,
                providerName: account.displayName,
                streamID: id,
                kind: .live,
                title: rawName,
                genres: [catName],
                categoryID: rawCat,
                synopsis: "\(catName) • \(account.displayName)",
                posterURL: icon?.isEmpty == false ? icon : nil,
                backdropURL: icon?.isEmpty == false ? icon : nil,
                containerExtension: account.preferMPEGTSForLive ? "ts" : "m3u8",
                tvArchiveEnabled: (dto.tvArchive?.value ?? 0) == 1,
                tvArchiveDurationDays: dto.tvArchiveDuration?.value ?? 0,
                epgChannelID: dto.epgChannelID?.value
            )
        }

        return (categories, items)
    }

    public func fetchVODCatalog(account: XtreamProviderAccount) async throws -> ([MediaCategory], [MediaItem]) {
        async let categoriesData = fetchRaw(account: account, action: "get_vod_categories")
        async let streamsData = fetchRaw(account: account, action: "get_vod_streams")

        let catDTOs = (try? JSONDecoder().decode([XtreamCategoryDTO].self, from: try await categoriesData)) ?? []
        let streamDTOs = (try? JSONDecoder().decode([XtreamVODStreamDTO].self, from: try await streamsData)) ?? []

        let categories = catDTOs.compactMap { dto -> MediaCategory? in
            let name = dto.categoryName.value.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty else { return nil }
            return MediaCategory(
                providerID: account.id,
                rawCategoryID: dto.categoryID.value,
                name: name,
                kind: .movie,
                isAdultOrRestricted: Self.detectRestrictedCategory(name)
            )
        }

        let catLookup = Dictionary(uniqueKeysWithValues: categories.map { ($0.rawCategoryID, $0.name) })
        let items: [MediaItem] = streamDTOs.compactMap { dto in
            guard let id = dto.streamID?.value, id > 0 else { return nil }
            let rawName = dto.name?.value.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            guard !rawName.isEmpty else { return nil }
            let (cleanTitle, extractedYear) = Self.extractYear(from: rawName)
            let rawCat = dto.categoryID?.value ?? "all"
            let catName = catLookup[rawCat] ?? "Movies"
            let icon = dto.streamIcon?.value
            let ext = dto.containerExtension?.value
            return MediaItem(
                providerID: account.id,
                providerName: account.displayName,
                streamID: id,
                kind: .movie,
                title: cleanTitle,
                year: extractedYear,
                genres: [catName],
                categoryID: rawCat,
                synopsis: catName,
                posterURL: icon?.isEmpty == false ? icon : nil,
                backdropURL: icon?.isEmpty == false ? icon : nil,
                rating: dto.rating?.value,
                containerExtension: (ext?.isEmpty == false) ? ext! : "mp4",
                tmdbID: dto.tmdbID?.value,
                addedTimestamp: Double(dto.added?.value ?? "") ?? 0
            )
        }

        return (categories, items)
    }

    public func fetchSeriesCatalog(account: XtreamProviderAccount) async throws -> ([MediaCategory], [MediaItem]) {
        async let categoriesData = fetchRaw(account: account, action: "get_series_categories")
        async let seriesData = fetchRaw(account: account, action: "get_series")

        let catDTOs = (try? JSONDecoder().decode([XtreamCategoryDTO].self, from: try await categoriesData)) ?? []
        let seriesDTOs = (try? JSONDecoder().decode([XtreamSeriesDTO].self, from: try await seriesData)) ?? []

        let categories = catDTOs.compactMap { dto -> MediaCategory? in
            let name = dto.categoryName.value.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty else { return nil }
            return MediaCategory(
                providerID: account.id,
                rawCategoryID: dto.categoryID.value,
                name: name,
                kind: .series,
                isAdultOrRestricted: Self.detectRestrictedCategory(name)
            )
        }

        let catLookup = Dictionary(uniqueKeysWithValues: categories.map { ($0.rawCategoryID, $0.name) })
        let items: [MediaItem] = seriesDTOs.compactMap { dto in
            guard let id = dto.seriesID?.value, id > 0 else { return nil }
            let rawName = dto.name?.value.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            guard !rawName.isEmpty else { return nil }
            let rawCat = dto.categoryID?.value ?? "all"
            let catName = catLookup[rawCat] ?? "Series"
            let parsedGenres = dto.genre?.value
                .split(separator: ",")
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty } ?? []
            let genres = parsedGenres.isEmpty ? [catName] : parsedGenres
            let releaseStr = dto.releaseDate?.value ?? ""
            let year = releaseStr.count >= 4 ? String(releaseStr.prefix(4)) : nil
            let cover = dto.cover?.value
            let backdrop = dto.backdropPath?.values.first ?? cover

            return MediaItem(
                providerID: account.id,
                providerName: account.displayName,
                streamID: id,
                kind: .series,
                title: rawName,
                year: year,
                genres: [catName] + genres.filter { $0 != catName },
                categoryID: rawCat,
                synopsis: dto.plot?.value ?? "",
                posterURL: cover?.isEmpty == false ? cover : nil,
                backdropURL: backdrop?.isEmpty == false ? backdrop : nil,
                rating: dto.rating?.value,
                cast: dto.cast?.value.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) } ?? [],
                director: dto.director?.value,
                trailerYouTubeKey: dto.youtubeTrailer?.value
            )
        }

        return (categories, items)
    }

    // Fetch first playable episode when user hits Play on a Series
    public func fetchFirstSeriesEpisodeID(account: XtreamProviderAccount, seriesID: Int) async throws -> (Int, String)? {
        let data = try await fetchRaw(
            account: account,
            action: "get_series_info",
            extraQuery: [URLQueryItem(name: "series_id", value: String(seriesID))]
        )
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let episodesDict = json["episodes"] as? [String: Any] else {
            return nil
        }
        let sortedSeasonKeys = episodesDict.keys.sorted { (Int($0) ?? 999) < (Int($1) ?? 999) }
        for key in sortedSeasonKeys {
            if let epList = episodesDict[key] as? [[String: Any]], let firstEp = epList.first {
                let rawID = firstEp["id"]
                let epID = (rawID as? Int) ?? Int((rawID as? String) ?? "") ?? 0
                let ext = (firstEp["container_extension"] as? String) ?? "mp4"
                if epID > 0 { return (epID, ext) }
            }
        }
        return nil
    }

    public func fetchChannelEPG(account: XtreamProviderAccount, streamID: Int) async throws -> [EPGProgram] {
        let data = try await fetchRaw(
            account: account,
            action: "get_simple_data_table",
            extraQuery: [URLQueryItem(name: "stream_id", value: String(streamID))]
        )
        let wrapper = try JSONDecoder().decode(XtreamEPGWrapperDTO.self, from: data)
        return (wrapper.epgListings ?? []).compactMap { item in
            guard let start = item.startTimestamp?.value,
                  let stop = item.stopTimestamp?.value,
                  start > 0, stop > start else { return nil }
            return EPGProgram(
                id: item.id?.value.isEmpty == false ? item.id!.value : "\(streamID)_\(start)",
                channelStreamID: streamID,
                title: Self.decodeBase64IfPossible(item.title?.value ?? "Program"),
                descriptionText: Self.decodeBase64IfPossible(item.description?.value ?? ""),
                startDate: Date(timeIntervalSince1970: TimeInterval(start)),
                endDate: Date(timeIntervalSince1970: TimeInterval(stop)),
                hasArchive: (item.hasArchive?.value ?? 0) == 1
            )
        }
    }

    // MARK: Stream URL Builders

    public nonisolated static func buildPlaybackURL(
        for item: MediaItem,
        account: XtreamProviderAccount,
        forceHLSFallback: Bool = false
    ) -> URL? {
        let base = XtreamCredentialsParser.normalizeServerURL(account.serverURL)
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
        let base = XtreamCredentialsParser.normalizeServerURL(account.serverURL)
        let u = account.username.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? account.username
        let p = account.password.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? account.password
        return URL(string: "\(base)/timeshift/\(u)/\(p)/\(program.durationMinutes)/\(startStamp)/\(program.channelStreamID).\(ext)")
    }

    // MARK: Helpers

    private func buildAPIURL(
        account: XtreamProviderAccount,
        action: String?,
        extraQuery: [URLQueryItem] = []
    ) throws -> URL {
        let normalized = XtreamCredentialsParser.normalizeServerURL(account.serverURL)
        guard !normalized.isEmpty, var components = URLComponents(string: "\(normalized)/player_api.php") else {
            throw XtreamError.invalidServerURL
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
        guard let url = components.url else { throw XtreamError.invalidServerURL }
        return url
    }

    private func fetchRaw(
        account: XtreamProviderAccount,
        action: String?,
        extraQuery: [URLQueryItem] = []
    ) async throws -> Data {
        let url = try buildAPIURL(account: account, action: action, extraQuery: extraQuery)
        let (data, response) = try await session.data(from: url)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            if http.statusCode == 401 || http.statusCode == 403 {
                throw XtreamError.invalidCredentials
            }
            throw XtreamError.badHTTPStatus(http.statusCode)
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
