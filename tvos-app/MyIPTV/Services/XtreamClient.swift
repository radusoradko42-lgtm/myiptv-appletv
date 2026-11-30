import Foundation

// MARK: - Smart Xtream / M3U Credentials Parser

public enum XtreamCredentialsParser {
    public struct ParsedCredentials: Sendable {
        public var serverURL: String
        public var username: String
        public var password: String
    }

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

// MARK: - Resilient Xtream Codes DTOs (Live TV & EPG Only — Zero VOD / Series Overhead!)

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

// MARK: - Xtream Codes Client Actor (Exclusively Live TV, Sports & EPG / Catch-up)

public actor XtreamClient {
    private let session: URLSession

    public init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 60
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

    public nonisolated static func buildPlaybackURL(
        for item: MediaItem,
        account: XtreamProviderAccount,
        forceHLSFallback: Bool = false
    ) -> URL? {
        let base = XtreamCredentialsParser.normalizeServerURL(account.serverURL)
        let u = account.username.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? account.username
        let p = account.password.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? account.password
        let ext = (!forceHLSFallback && account.preferMPEGTSForLive) ? "ts" : "m3u8"
        return URL(string: "\(base)/live/\(u)/\(p)/\(item.streamID).\(ext)")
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
}
