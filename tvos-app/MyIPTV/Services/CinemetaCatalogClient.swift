import Foundation

// MARK: - Zero-Key Kodi Style Movie & Series Catalog Client (Cinemeta + Optional CS/SK TMDB Localization)

public actor CinemetaCatalogClient {
    private let baseURL = "https://v3-cinemeta.strem.io"
    private let session: URLSession
    private var catalogCache: [String: [CatalogMediaTitle]] = [:]

    public init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 18
        self.session = URLSession(configuration: config)
    }

    public func fetchCatalog(
        type: String,           // "movie" or "series"
        catalogID: String = "top", // "top" or "imdbRating"
        genre: String? = nil
    ) async -> [CatalogMediaTitle] {
        let cacheKey = "\(type)_\(catalogID)_\(genre ?? "all")"
        if let cached = catalogCache[cacheKey], !cached.isEmpty {
            return cached
        }

        let urlString: String
        if let genre, !genre.isEmpty {
            let encoded = genre.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? genre
            urlString = "\(baseURL)/catalog/\(type)/\(catalogID)/genre=\(encoded).json"
        } else {
            urlString = "\(baseURL)/catalog/\(type)/\(catalogID).json"
        }

        guard let url = URL(string: urlString),
              let (data, _) = try? await session.data(from: url),
              let wrapper = try? JSONDecoder().decode(CinemetaCatalogWrapper.self, from: data) else {
            return []
        }

        let mapped = wrapper.metas.map { dto in
            CatalogMediaTitle(
                id: dto.id,
                type: dto.type ?? type,
                name: dto.name,
                originalName: dto.name,
                year: dto.releaseInfo.map { String($0.prefix(4)) },
                poster: dto.poster,
                background: dto.background ?? dto.poster,
                imdbRating: dto.imdbRating,
                genres: dto.genres ?? [],
                descriptionText: dto.description
            )
        }
        catalogCache[cacheKey] = mapped
        return mapped
    }

    public func searchTitles(type: String, query: String) async -> [CatalogMediaTitle] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }
        let encoded = trimmed.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? trimmed
        guard let url = URL(string: "\(baseURL)/catalog/\(type)/top/search=\(encoded).json"),
              let (data, _) = try? await session.data(from: url),
              let wrapper = try? JSONDecoder().decode(CinemetaCatalogWrapper.self, from: data) else {
            return []
        }
        return wrapper.metas.map { dto in
            CatalogMediaTitle(
                id: dto.id,
                type: dto.type ?? type,
                name: dto.name,
                originalName: dto.name,
                year: dto.releaseInfo.map { String($0.prefix(4)) },
                poster: dto.poster,
                background: dto.background ?? dto.poster,
                imdbRating: dto.imdbRating,
                genres: dto.genres ?? [],
                descriptionText: dto.description
            )
        }
    }

    public func fetchSeriesEpisodes(imdbID: String) async -> (title: CatalogMediaTitle?, episodes: [CatalogEpisode]) {
        guard let url = URL(string: "\(baseURL)/meta/series/\(imdbID).json"),
              let (data, _) = try? await session.data(from: url),
              let wrapper = try? JSONDecoder().decode(CinemetaMetaWrapper.self, from: data),
              let meta = wrapper.meta else {
            return (nil, [])
        }

        let seriesTitle = CatalogMediaTitle(
            id: meta.id,
            type: "series",
            name: meta.name,
            originalName: meta.name,
            year: meta.releaseInfo.map { String($0.prefix(4)) },
            poster: meta.poster,
            background: meta.background ?? meta.poster,
            imdbRating: meta.imdbRating,
            genres: meta.genres ?? [],
            descriptionText: meta.description
        )

        let episodes: [CatalogEpisode] = (meta.videos ?? []).compactMap { v in
            guard let s = v.season, let e = v.episode ?? v.number, s > 0, e > 0 else { return nil }
            return CatalogEpisode(
                id: v.id ?? "\(imdbID)_s\(s)e\(e)",
                season: s,
                episode: e,
                name: v.name ?? v.title ?? "Epizóda \(e)",
                overview: v.overview ?? v.description,
                thumbnail: v.thumbnail,
                released: v.released.map { String($0.prefix(10)) }
            )
        }
        .sorted {
            if $0.season != $1.season { return $0.season < $1.season }
            return $0.episode < $1.episode
        }

        return (seriesTitle, episodes)
    }
}

private struct CinemetaCatalogWrapper: Decodable {
    let metas: [CinemetaItemDTO]
}

private struct CinemetaMetaWrapper: Decodable {
    let meta: CinemetaItemDTO?
}

private struct CinemetaItemDTO: Decodable {
    struct VideoDTO: Decodable {
        let id: String?
        let name: String?
        let title: String?
        let season: Int?
        let episode: Int?
        let number: Int?
        let overview: String?
        let description: String?
        let thumbnail: String?
        let released: String?
    }

    let id: String
    let type: String?
    let name: String
    let releaseInfo: String?
    let poster: String?
    let background: String?
    let imdbRating: String?
    let genres: [String]?
    let description: String?
    let videos: [VideoDTO]?
}
