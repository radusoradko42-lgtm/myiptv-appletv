import Foundation

// MARK: - Native Swift Prehraj.to Client (Supports Official v2 JSON API + Premium CDN + Free HTML Fallback)

public enum PrehrajToError: LocalizedError {
    case invalidCredentials
    case rateLimited
    case streamNotFound
    case networkFailure(String)

    public var errorDescription: String? {
        switch self {
        case .invalidCredentials:
            return "Prihlásenie na Prehraj.to zlyhalo — skontrolujte e-mail a heslo."
        case .rateLimited:
            return "Prehraj.to dočasne obmedzil počet dopytov (HTTP 429). Prihláste sa cez Premium účet pre neobmedzené API."
        case .streamNotFound:
            return "Nepodarilo sa získať priamy stream zo súboru na Prehraj.to."
        case .networkFailure(let detail):
            return "Chyba spojenia s Prehraj.to: \(detail)"
        }
    }
}

public struct ResolvedPrehrajToPlayback: Sendable {
    public let streamURL: URL
    public let subtitles: [(url: URL, lang: String)]
    public let isOriginalPremiumFile: Bool
}

private final class NoRedirectSessionDelegate: NSObject, URLSessionTaskDelegate, Sendable {
    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest,
        completionHandler: @escaping (URLRequest?) -> Void
    ) {
        completionHandler(nil)
    }
}

public actor PrehrajToClient {
    private let webBase = "https://prehraj.to"
    private let apiBase = "https://prehrajto.cz/api/v2"
    private let userAgent = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36"

    private let standardSession: URLSession
    private let noRedirectSession: URLSession

    private var cookieJar: [String: String] = [:]
    private var configuredEmail: String = ""
    private var configuredPassword: String = ""

    public init() {
        let stdConfig = URLSessionConfiguration.ephemeral
        stdConfig.timeoutIntervalForRequest = 22
        stdConfig.httpShouldSetCookies = false
        self.standardSession = URLSession(configuration: stdConfig)

        let noRedirConfig = URLSessionConfiguration.ephemeral
        noRedirConfig.timeoutIntervalForRequest = 20
        noRedirConfig.httpShouldSetCookies = false
        self.noRedirectSession = URLSession(configuration: noRedirConfig, delegate: NoRedirectSessionDelegate(), delegateQueue: nil)
    }

    public func updateCredentials(email: String, password: String) {
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleanEmail != configuredEmail || password != configuredPassword {
            cookieJar.removeAll()
        }
        self.configuredEmail = cleanEmail
        self.configuredPassword = password
    }

    // MARK: - Premium Login & Account Verification

    public func loginAndCheckPremium(email: String, password: String) async throws -> (isPremium: Bool, daysLeft: Int) {
        updateCredentials(email: email, password: password)
        cookieJar.removeAll()

        guard !configuredEmail.isEmpty, !configuredPassword.isEmpty else {
            throw PrehrajToError.invalidCredentials
        }

        // 1. Seed initial session cookies on GET /
        _ = try await performWebRequest(path: "/", method: "GET", body: nil, extraHeaders: [:], allowRedirects: true)

        // 2. Submit AJAX login form to obtain `access_token` & `refresh_token` cookies
        let formFields: [(String, String)] = [
            ("email", configuredEmail),
            ("password", configuredPassword),
            ("remember_login", "on"),
            ("login", "Přihlásit se"),
            ("_do", "loginDialog-login-loginForm-submit")
        ]
        let encodedBody = Self.formEncode(formFields).data(using: .utf8)

        _ = try await performWebRequest(
            path: "/?frm=loginDialog-login-loginForm",
            method: "POST",
            body: encodedBody,
            extraHeaders: [
                "X-Requested-With": "XMLHttpRequest",
                "Accept": "application/json",
                "Content-Type": "application/x-www-form-urlencoded"
            ],
            allowRedirects: true
        )

        // Fallback form endpoint if needed
        if cookieJar["access_token"] == nil {
            let fallbackFields: [(String, String)] = [
                ("email", configuredEmail),
                ("password", configuredPassword),
                ("_do", "homepageLoginForm-loginForm-submit"),
                ("login", "Přihlásit se")
            ]
            _ = try await performWebRequest(
                path: "/?frm=homepageLoginForm-loginForm",
                method: "POST",
                body: Self.formEncode(fallbackFields).data(using: .utf8),
                extraHeaders: ["Content-Type": "application/x-www-form-urlencoded"],
                allowRedirects: true
            )
        }

        guard cookieJar["access_token"] != nil else {
            cookieJar.removeAll()
            throw PrehrajToError.invalidCredentials
        }

        // 3. Check /profil for active PREMIUM status & remaining days
        let (profileData, _) = try await performWebRequest(path: "/profil", method: "GET", body: nil, extraHeaders: [:], allowRedirects: true)
        let profileHTML = String(decoding: profileData, as: UTF8.self)
        let days = Self.extractPremiumDays(from: profileHTML)
        let hasPremiumWord = profileHTML.contains("PREMIUM") && (days > 0 || profileHTML.contains("Vyprší za") || profileHTML.contains("Aktivní"))
        return (hasPremiumWord, days)
    }

    // MARK: - Search Videos (JSON API v2 when logged in, HTML scraping when Free)

    public func search(query: String, limit: Int = 48) async throws -> [PrehrajToStreamItem] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }

        var results = try await performSingleSearch(phrase: trimmed, limit: limit)

        // Fallback without diacritics if exact query returned nothing
        if results.isEmpty {
            let folded = trimmed.folding(options: .diacriticInsensitive, locale: Locale(identifier: "cs_CZ"))
            if folded != trimmed {
                results = (try? await performSingleSearch(phrase: folded, limit: limit)) ?? []
            }
        }
        return results
    }

    private func performSingleSearch(phrase: String, limit: Int) async throws -> [PrehrajToStreamItem] {
        if !configuredEmail.isEmpty && !configuredPassword.isEmpty {
            if let apiItems = try? await searchViaJSONAPI(phrase: phrase, limit: limit), !apiItems.isEmpty {
                return apiItems
            }
        }
        return try await searchViaHTML(phrase: phrase)
    }

    private func searchViaJSONAPI(phrase: String, limit: Int) async throws -> [PrehrajToStreamItem] {
        var collected: [PrehrajToStreamItem] = []
        var seenHashes = Set<String>()
        var offset = 0
        let perPage = 32

        for _ in 0..<2 {
            let payload = try await callJSONAPI(
                path: "videos/search",
                queryItems: [
                    URLQueryItem(name: "phrase", value: phrase),
                    URLQueryItem(name: "limit", value: String(perPage)),
                    URLQueryItem(name: "offset", value: String(offset))
                ]
            )
            guard let dataArray = payload["data"] as? [[String: Any]], !dataArray.isEmpty else {
                break
            }
            for obj in dataArray {
                guard let hash = obj["hash"] as? String, !hash.isEmpty, !seenHashes.contains(hash) else { continue }
                seenHashes.insert(hash)
                let vid: String
                if let intID = obj["id"] as? Int { vid = String(intID) }
                else if let strID = obj["id"] as? String { vid = strID }
                else { vid = "" }

                let slug = (obj["slug"] as? String) ?? ""
                let name = (obj["name"] as? String) ?? slug
                let size = Self.int64FromAny(obj["size"])
                let duration = Int(Self.int64FromAny(obj["length"]))
                let hd = (obj["hd"] as? Bool) ?? false

                collected.append(
                    PrehrajToStreamItem(
                        videoID: vid,
                        slug: slug,
                        hash: hash,
                        title: name,
                        sizeBytes: size,
                        formattedSize: Self.humanFileSize(size),
                        durationSeconds: duration,
                        isHDFlag: hd
                    )
                )
            }
            if dataArray.count < perPage || collected.count >= limit { break }
            offset += dataArray.count
        }
        return Array(collected.prefix(limit))
    }

    private func searchViaHTML(phrase: String) async throws -> [PrehrajToStreamItem] {
        let encoded = phrase.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? phrase
        let (data, _) = try await performWebRequest(path: "/hledej/\(encoded)", method: "GET", body: nil, extraHeaders: [:], allowRedirects: true)
        let html = String(decoding: data, as: UTF8.self)
        return Self.parseHTMLSearchListing(html)
    }

    // MARK: - Resolve Direct Stream URL & Subtitles

    public func resolveStream(for item: PrehrajToStreamItem) async throws -> ResolvedPrehrajToPlayback {
        let hasAccount = !configuredEmail.isEmpty && !configuredPassword.isEmpty

        // 1. Official JSON API download link (Original untouched MKV/MP4/4K/5.1 on Premium CDN)
        if hasAccount && !item.videoID.isEmpty {
            if let payload = try? await callJSONAPI(path: "videos/\(item.videoID)/download", queryItems: []),
               let dataDict = payload["data"] as? [String: Any],
               let dlLink = dataDict["download_link"] as? String,
               let url = URL(string: dlLink) {
                let subs = (try? await fetchAPISubtitles(videoID: item.videoID)) ?? []
                return ResolvedPrehrajToPlayback(streamURL: url, subtitles: subs, isOriginalPremiumFile: true)
            }
        }

        let pagePath = "/\(item.slug)/\(item.hash)"

        // 2. HTML `?do=download` 302 Location redirect to `premiumcdn.net` (Premium account fallback)
        if hasAccount {
            let _ = try? await ensureValidSession()
            if let (_, http) = try? await performWebRequest(
                path: "\(pagePath)?do=download",
                method: "GET",
                body: nil,
                extraHeaders: [:],
                allowRedirects: false
            ),
            let loc = http.value(forHTTPHeaderField: "Location"),
            loc.contains("premiumcdn"),
            let url = URL(string: loc) {
                return ResolvedPrehrajToPlayback(streamURL: url, subtitles: [], isOriginalPremiumFile: true)
            }
        }

        // 3. Free / Transcoded HTML video sources (`videos.push({ src: "...", res: "1080" })`)
        let (pageData, _) = try await performWebRequest(path: pagePath, method: "GET", body: nil, extraHeaders: [:], allowRedirects: true)
        let pageHTML = String(decoding: pageData, as: UTF8.self)
        let sources = Self.parseHTMLPlayerSources(pageHTML)
        guard let best = sources.max(by: { $0.resolution < $1.resolution }),
              let bestURL = URL(string: best.url) else {
            throw PrehrajToError.streamNotFound
        }
        let subs = Self.parseHTMLSubtitles(pageHTML)
        return ResolvedPrehrajToPlayback(streamURL: bestURL, subtitles: subs, isOriginalPremiumFile: false)
    }

    private func fetchAPISubtitles(videoID: String) async throws -> [(url: URL, lang: String)] {
        let payload = try await callJSONAPI(path: "videos/\(videoID)", queryItems: [])
        guard let dataDict = payload["data"] as? [String: Any],
              let subsArr = dataDict["subtitles"] as? [[String: Any]] else {
            return []
        }
        return subsArr.compactMap { sub in
            guard let rawURL = sub["cdnUrl"] as? String, let url = URL(string: rawURL) else { return nil }
            let lang = String(((sub["language"] as? String) ?? "SUB").uppercased().prefix(3))
            return (url, lang)
        }
    }

    // MARK: - Authenticated JSON API v2 Caller & JWT Refresh

    private func callJSONAPI(path: String, queryItems: [URLQueryItem]) async throws -> [String: Any] {
        for forceRefresh in [false, true] {
            let token = try await validBearerToken(forceRefresh: forceRefresh)
            var comps = URLComponents(string: "\(apiBase)/\(path)")!
            if !queryItems.isEmpty { comps.queryItems = queryItems }

            var req = URLRequest(url: comps.url!)
            req.setValue(userAgent, forHTTPHeaderField: "User-Agent")
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            req.setValue("application/json", forHTTPHeaderField: "Accept")
            if !cookieJar.isEmpty {
                req.setValue(cookieHeaderString(), forHTTPHeaderField: "Cookie")
            }

            let (data, response) = try await standardSession.data(for: req)
            if let http = response as? HTTPURLResponse {
                if http.statusCode == 429 { throw PrehrajToError.rateLimited }
                if http.statusCode == 401 && !forceRefresh { continue }
            }

            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                if (json["status"] as? String) == "ok", let payload = json["payload"] as? [String: Any] {
                    return payload
                }
                if (json["code"] as? Int) == 401 && !forceRefresh { continue }
            }
        }
        throw PrehrajToError.invalidCredentials
    }

    private func ensureValidSession() async throws {
        if cookieJar["access_token"] == nil {
            _ = try await loginAndCheckPremium(email: configuredEmail, password: configuredPassword)
        }
    }

    private func validBearerToken(forceRefresh: Bool) async throws -> String {
        if !forceRefresh, let token = cookieJar["access_token"], !Self.isJWTExpired(token) {
            return token
        }
        // Try silent refresh via GET / using refresh_token cookie
        if cookieJar["refresh_token"] != nil {
            _ = try? await performWebRequest(path: "/", method: "GET", body: nil, extraHeaders: [:], allowRedirects: true)
            if let refreshed = cookieJar["access_token"], !Self.isJWTExpired(refreshed) {
                return refreshed
            }
        }
        _ = try await loginAndCheckPremium(email: configuredEmail, password: configuredPassword)
        guard let token = cookieJar["access_token"] else {
            throw PrehrajToError.invalidCredentials
        }
        return token
    }

    // MARK: - Low-Level Web HTTP & Cookie Jar

    private func performWebRequest(
        path: String,
        method: String,
        body: Data?,
        extraHeaders: [String: String],
        allowRedirects: Bool
    ) async throws -> (Data, HTTPURLResponse) {
        let fullURLString = path.hasPrefix("http") ? path : "\(webBase)\(path)"
        guard let url = URL(string: fullURLString) else {
            throw PrehrajToError.networkFailure("Neplatná URL")
        }

        var req = URLRequest(url: url)
        req.httpMethod = method
        req.httpBody = body
        req.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        req.setValue("sk,cs;q=0.9,en;q=0.8", forHTTPHeaderField: "Accept-Language")
        if !cookieJar.isEmpty {
            req.setValue(cookieHeaderString(), forHTTPHeaderField: "Cookie")
        }
        for (k, v) in extraHeaders {
            req.setValue(v, forHTTPHeaderField: k)
        }

        let activeSession = allowRedirects ? standardSession : noRedirectSession
        let (data, response) = try await activeSession.data(for: req)
        guard let http = response as? HTTPURLResponse else {
            throw PrehrajToError.networkFailure("Neplatná HTTP odpoveď")
        }
        if http.statusCode == 429 {
            throw PrehrajToError.rateLimited
        }

        captureCookies(from: http, url: url)
        return (data, http)
    }

    private func captureCookies(from response: HTTPURLResponse, url: URL) {
        var headerMap: [String: String] = [:]
        for (k, v) in response.allHeaderFields {
            if let ks = k as? String, let vs = v as? String {
                headerMap[ks] = vs
            }
        }
        let cookies = HTTPCookie.cookies(withResponseHeaderFields: headerMap, for: url)
        for c in cookies {
            if c.value.isEmpty {
                cookieJar.removeValue(forKey: c.name)
            } else {
                cookieJar[c.name] = c.value
            }
        }
    }

    private func cookieHeaderString() -> String {
        cookieJar.map { "\($0.key)=\($0.value)" }.joined(separator: "; ")
    }

    // MARK: - Static HTML & Regex Parsers

    private nonisolated static func parseHTMLSearchListing(_ html: String) -> [PrehrajToStreamItem] {
        let itemPattern = #"data-video-id="(\d+)">\s*<a class="video[^"]*"\s*href="/([^/"]+)/([0-9a-f]+)"\s*title="([^"]*)"([\s\S]*?)</a>"#
        guard let regex = try? NSRegularExpression(pattern: itemPattern) else { return [] }
        let nsRange = NSRange(html.startIndex..., in: html)
        let matches = regex.matches(in: html, range: nsRange)

        var items: [PrehrajToStreamItem] = []
        for m in matches {
            guard let idRange = Range(m.range(at: 1), in: html),
                  let slugRange = Range(m.range(at: 2), in: html),
                  let hashRange = Range(m.range(at: 3), in: html),
                  let titleRange = Range(m.range(at: 4), in: html),
                  let bodyRange = Range(m.range(at: 5), in: html) else { continue }

            let vid = String(html[idRange])
            let slug = String(html[slugRange])
            let hash = String(html[hashRange])
            let rawTitle = decodeHTMLEntities(String(html[titleRange]))
            let body = String(html[bodyRange])

            let durStr = firstRegexCapture(#"video__tag--time[^"]*">\s*([^<]+)"#, in: body) ?? ""
            let sizeStr = firstRegexCapture(#"video__tag--size[^"]*">\s*([^<]+)"#, in: body) ?? ""
            let qualStr = firstRegexCapture(#"format__text[^"]*">\s*([^<]+)"#, in: body) ?? ""

            let parsedBytes = parseSizeToBytes(sizeStr)
            let cleanSize = sizeStr.trimmingCharacters(in: .whitespacesAndNewlines)

            items.append(
                PrehrajToStreamItem(
                    videoID: vid,
                    slug: slug,
                    hash: hash,
                    title: rawTitle,
                    sizeBytes: parsedBytes,
                    formattedSize: cleanSize.isEmpty ? humanFileSize(parsedBytes) : cleanSize,
                    durationSeconds: parseDurationSeconds(durStr),
                    isHDFlag: qualStr.trimmingCharacters(in: .whitespacesAndNewlines).uppercased() == "HD"
                )
            )
        }
        return items
    }

    private nonisolated static func parseHTMLPlayerSources(_ html: String) -> [(resolution: Int, url: String)] {
        let pattern = #"videos\.push\(\{\s*src:\s*["']([^"']+)["'][\s\S]*?res:\s*['"](\d+)['"]"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let matches = regex.matches(in: html, range: NSRange(html.startIndex..., in: html))
        return matches.compactMap { m in
            guard let uRange = Range(m.range(at: 1), in: html),
                  let rRange = Range(m.range(at: 2), in: html),
                  let res = Int(html[rRange]) else { return nil }
            let cleanURL = String(html[uRange]).replacingOccurrences(of: "\\/", with: "/")
            return (res, cleanURL)
        }
    }

    private nonisolated static func parseHTMLSubtitles(_ html: String) -> [(url: URL, lang: String)] {
        guard let block = firstRegexCapture(#"var\s+tracks\s*=\s*\[([\s\S]*?)\]\s*;"#, in: html) else { return [] }
        var out: [(URL, String)] = []
        var seen = Set<String>()
        for chunk in block.components(separatedBy: "}") {
            guard let rawFile = firstRegexCapture(#"(?:file|src):\s*["']([^"']+\.(?:vtt|srt)[^"']*)["']"#, in: chunk),
                  let url = URL(string: rawFile) else { continue }
            let baseKey = rawFile.components(separatedBy: "?").first ?? rawFile
            guard seen.insert(baseKey).inserted else { continue }
            let lang = (firstRegexCapture(#"(?:srclang|label):\s*["']([A-Za-z]{2,4})"#, in: chunk) ?? "SUB").uppercased()
            out.append((url, String(lang.prefix(3))))
        }
        return out
    }

    private nonisolated static func extractPremiumDays(from html: String) -> Int {
        if let d = firstRegexCapture(#"PREMIUM\s*(?:<[^>]*>\s*)*(\d+)\s*dn"#, in: html), let val = Int(d) {
            return val
        }
        if let d = firstRegexCapture(#"Vyprší za\s*</?[^>]*>?\s*(\d+)"#, in: html), let val = Int(d) {
            return val
        }
        return 0
    }

    private nonisolated static func firstRegexCapture(_ pattern: String, in text: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let range = Range(match.range(at: 1), in: text) else {
            return nil
        }
        return String(text[range])
    }

    private nonisolated static func parseDurationSeconds(_ text: String) -> Int {
        let parts = text.trimmingCharacters(in: .whitespacesAndNewlines).split(separator: ":").compactMap { Int($0) }
        if parts.count == 3 { return parts[0] * 3600 + parts[1] * 60 + parts[2] }
        if parts.count == 2 { return parts[0] * 60 + parts[1] }
        return 0
    }

    private nonisolated static func parseSizeToBytes(_ text: String) -> Int64 {
        let pattern = #"([\d.,]+)\s*([KMGT]?)i?B"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
              let m = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let numR = Range(m.range(at: 1), in: text),
              let unitR = Range(m.range(at: 2), in: text) else { return 0 }
        let numStr = String(text[numR]).replacingOccurrences(of: ",", with: ".")
        guard let val = Double(numStr) else { return 0 }
        let unit = String(text[unitR]).uppercased()
        let mult: Double
        switch unit {
        case "K": mult = 1024
        case "M": mult = 1024 * 1024
        case "G": mult = 1024 * 1024 * 1024
        case "T": mult = 1024 * 1024 * 1024 * 1024
        default: mult = 1
        }
        return Int64(val * mult)
    }

    private nonisolated static func humanFileSize(_ bytes: Int64) -> String {
        guard bytes > 0 else { return "" }
        let gb = Double(bytes) / (1024 * 1024 * 1024)
        if gb >= 1.0 { return String(format: "%.2f GB", gb) }
        let mb = Double(bytes) / (1024 * 1024)
        return String(format: "%.0f MB", mb)
    }

    private nonisolated static func int64FromAny(_ any: Any?) -> Int64 {
        if let i = any as? Int64 { return i }
        if let i = any as? Int { return Int64(i) }
        if let d = any as? Double { return Int64(d) }
        if let s = any as? String, let i = Int64(s) { return i }
        return 0
    }

    private nonisolated static func isJWTExpired(_ token: String) -> Bool {
        let parts = token.split(separator: ".")
        guard parts.count >= 2 else { return true }
        var b64 = String(parts[1])
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        while b64.count % 4 != 0 { b64.append("=") }
        guard let data = Data(base64Encoded: b64),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let exp = obj["exp"] as? Double else {
            return true
        }
        return Date().timeIntervalSince1970 + 60 >= exp
    }

    private nonisolated static func formEncode(_ pairs: [(String, String)]) -> String {
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._*")
        return pairs.map { k, v in
            let ek = k.addingPercentEncoding(withAllowedCharacters: allowed) ?? k
            let ev = v.addingPercentEncoding(withAllowedCharacters: allowed) ?? v
            return "\(ek)=\(ev)"
        }.joined(separator: "&")
    }

    private nonisolated static func decodeHTMLEntities(_ text: String) -> String {
        text.replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&#039;", with: "'")
            .replacingOccurrences(of: "&apos;", with: "'")
            .replacingOccurrences(of: "&lt;", with: "<")
            .replacingOccurrences(of: "&gt;", with: ">")
    }
}
