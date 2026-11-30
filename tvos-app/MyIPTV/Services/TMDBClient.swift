import Foundation

// MARK: - TMDB Metadata Enrichment Service (4K Backdrops, Synopsis, Cast, Trailers)

public actor TMDBClient {
    public struct EnrichedMetadata: Sendable {
        public let overview: String?
        public let backdrop4KURL: String?
        public let posterHDURL: String?
        public let runtimeMinutes: Int?
        public let voteAverage: Double?
        public let genres: [String]
        public let cast: [String]
        public let trailerKey: String?
    }

    private var cache: [String: EnrichedMetadata] = [:]
    private let session: URLSession

    public init(session: URLSession = .shared) {
        self.session = session
    }

    public func enrich(item: MediaItem, apiKey: String, language: String = "sk-SK") async -> MediaItem {
        guard !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return item }
        let cacheKey = "\(item.kind.rawValue)_\(item.tmdbID ?? 0)_\(item.title)"
        if let cached = cache[cacheKey] {
            return apply(cached, to: item)
        }

        let endpointType = (item.kind == .series) ? "tv" : "movie"
        do {
            var resolvedID = item.tmdbID
            if resolvedID == nil || resolvedID == 0 {
                resolvedID = try await searchTMDBID(title: item.title, year: item.year, type: endpointType, apiKey: apiKey, language: language)
            }
            guard let id = resolvedID, id > 0 else { return item }

            var comps = URLComponents(string: "https://api.themoviedb.org/3/\(endpointType)/\(id)")!
            comps.queryItems = [
                URLQueryItem(name: "api_key", value: apiKey),
                URLQueryItem(name: "language", value: language),
                URLQueryItem(name: "append_to_response", value: "credits,videos")
            ]

            let (data, _) = try await session.data(from: comps.url!)
            let dto = try JSONDecoder().decode(TMDBDetailDTO.self, from: data)

            let trailer = dto.videos?.results.first(where: { $0.site == "YouTube" && $0.type == "Trailer" })?.key
            let meta = EnrichedMetadata(
                overview: dto.overview?.isEmpty == false ? dto.overview : nil,
                backdrop4KURL: dto.backdropPath.map { "https://image.tmdb.org/t/p/original\($0)" },
                posterHDURL: dto.posterPath.map { "https://image.tmdb.org/t/p/w780\($0)" },
                runtimeMinutes: dto.runtime ?? dto.episodeRunTime?.first,
                voteAverage: dto.voteAverage,
                genres: dto.genres?.map(\.name) ?? [],
                cast: Array((dto.credits?.cast.prefix(8) ?? []).map(\.name)),
                trailerKey: trailer
            )
            cache[cacheKey] = meta
            return apply(meta, to: item)
        } catch {
            return item
        }
    }

    private func searchTMDBID(title: String, year: String?, type: String, apiKey: String, language: String) async throws -> Int? {
        var comps = URLComponents(string: "https://api.themoviedb.org/3/search/\(type)")!
        var query = [
            URLQueryItem(name: "api_key", value: apiKey),
            URLQueryItem(name: "query", value: title),
            URLQueryItem(name: "language", value: language)
        ]
        if let year {
            query.append(URLQueryItem(name: type == "movie" ? "year" : "first_air_date_year", value: year))
        }
        comps.queryItems = query
        let (data, _) = try await session.data(from: comps.url!)
        let resp = try JSONDecoder().decode(TMDBSearchResponse.self, from: data)
        return resp.results.first?.id
    }

    private func apply(_ meta: EnrichedMetadata, to item: MediaItem) -> MediaItem {
        var copy = item
        if let overview = meta.overview { copy.synopsis = overview }
        if let backdrop = meta.backdrop4KURL { copy.backdropURL = backdrop }
        if let poster = meta.posterHDURL, copy.posterURL == nil { copy.posterURL = poster }
        if let runtime = meta.runtimeMinutes { copy.durationMinutes = runtime }
        if let vote = meta.voteAverage, vote > 0 { copy.rating = vote }
        if !meta.genres.isEmpty { copy.genres = meta.genres }
        if !meta.cast.isEmpty { copy.cast = meta.cast }
        if let trailer = meta.trailerKey { copy.trailerYouTubeKey = trailer }
        return copy
    }
}

private struct TMDBSearchResponse: Decodable {
    struct Item: Decodable { let id: Int }
    let results: [Item]
}

private struct TMDBDetailDTO: Decodable {
    struct Genre: Decodable { let name: String }
    struct CastMember: Decodable { let name: String }
    struct Credits: Decodable { let cast: [CastMember] }
    struct Video: Decodable { let key: String; let site: String; let type: String }
    struct Videos: Decodable { let results: [Video] }

    let overview: String?
    let backdropPath: String?
    let posterPath: String?
    let runtime: Int?
    let episodeRunTime: [Int]?
    let voteAverage: Double?
    let genres: [Genre]?
    let credits: Credits?
    let videos: Videos?

    enum CodingKeys: String, CodingKey {
        case overview, runtime, genres, credits, videos
        case backdropPath = "backdrop_path"
        case posterPath = "poster_path"
        case episodeRunTime = "episode_run_time"
        case voteAverage = "vote_average"
    }
}
