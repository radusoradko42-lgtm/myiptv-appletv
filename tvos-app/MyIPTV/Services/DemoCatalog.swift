import Foundation

public enum DemoCatalog {
    public static let demoProviderA = XtreamProviderAccount(
        id: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
        displayName: "Skylink / SK-CZ Ultra HD",
        serverURL: "http://demo.myiptv.local:8080",
        username: "samuel_uhd",
        password: "demo_password",
        preferMPEGTSForLive: true,
        isEnabled: true,
        expirationDate: Calendar.current.date(byAdding: .day, value: 245, to: Date()),
        maxConnections: 4,
        activeConnections: 1
    )

    public static let demoProviderB = XtreamProviderAccount(
        id: UUID(uuidString: "22222222-2222-2222-2222-222222222222")!,
        displayName: "CinemaPlus VOD 4K",
        serverURL: "http://vod.myiptv.local:8080",
        username: "samuel_cinema",
        password: "demo_password",
        preferMPEGTSForLive: false,
        isEnabled: true,
        expirationDate: Calendar.current.date(byAdding: .day, value: 180, to: Date()),
        maxConnections: 2,
        activeConnections: 0
    )

    public static let movies: [MediaItem] = [
        MediaItem(
            providerID: demoProviderB.id,
            providerName: demoProviderB.displayName,
            streamID: 1001,
            kind: .movie,
            title: "Saltmere",
            year: "2024",
            durationMinutes: 167,
            genres: ["Science fiction", "Adventure"],
            categoryID: "scifi",
            synopsis: "A quiet coastal town, a missing lighthouse keeper and a summer that changes everything. Two sisters follow the trail through the dunes until the sea gives up its secret.",
            posterURL: "asset://saltmere",
            backdropURL: "asset://saltmere",
            rating: 8.7,
            containerExtension: "mkv",
            cast: ["Clara Vance", "Elena Rostova", "Marcus Hale", "Jonas Lind"]
        ),
        MediaItem(
            providerID: demoProviderB.id,
            providerName: demoProviderB.displayName,
            streamID: 1002,
            kind: .movie,
            title: "Halcyon Drift",
            year: "2014",
            durationMinutes: 138,
            genres: ["Adventure", "Science fiction"],
            categoryID: "adventure",
            synopsis: "Beneath the emerald curtains of the high Arctic aurora, a research icebreaker intercepts an acoustic signal pulsing from a trench charted by no human expedition.",
            posterURL: "asset://halcyon_drift",
            backdropURL: "asset://halcyon_drift",
            rating: 8.3,
            containerExtension: "mkv",
            cast: ["Soren Mikkelsen", "Freja Holm", "David Chen"]
        ),
        MediaItem(
            providerID: demoProviderB.id,
            providerName: demoProviderB.displayName,
            streamID: 1003,
            kind: .movie,
            title: "Emberline",
            year: "2023",
            durationMinutes: 152,
            genres: ["Drama", "Action"],
            categoryID: "drama",
            synopsis: "One last armored night express must cross the Caldera Viaduct before the valley collapses. Inside carriage four, two strangers guard a ledger that can topple an empire.",
            posterURL: "asset://emberline",
            backdropURL: "asset://emberline",
            rating: 8.5,
            containerExtension: "mp4",
            cast: ["Viktor Kováč", "Miriam Bell", "Arthur Pendelton"]
        ),
        MediaItem(
            providerID: demoProviderA.id,
            providerName: demoProviderA.displayName,
            streamID: 1004,
            kind: .movie,
            title: "Aster & Vale",
            year: "2024",
            durationMinutes: 114,
            genres: ["Animation", "Adventure"],
            categoryID: "animation",
            synopsis: "High above the cloud sea, a young wind-cartographer and a clockwork fox leap across drifting sakura archipelagos to relight the dormant sky beacons.",
            posterURL: "asset://aster_vale",
            backdropURL: "asset://aster_vale",
            rating: 8.9,
            containerExtension: "mkv",
            cast: ["Hana Sato", "Leo Novak", "Mina Park"]
        ),
        MediaItem(
            providerID: demoProviderA.id,
            providerName: demoProviderA.displayName,
            streamID: 1005,
            kind: .movie,
            title: "Kestrel Bay",
            year: "2022",
            durationMinutes: 126,
            genres: ["Action", "Adventure"],
            categoryID: "action",
            synopsis: "A bush pilot running supply drops across uncharted coral archipelagos stumbles onto a sunken courier plane—and the syndicate willing to burn paradise to recover it.",
            posterURL: "asset://kestrel_bay",
            backdropURL: "asset://kestrel_bay",
            rating: 7.9,
            containerExtension: "mp4",
            cast: ["Liam Mercer", "Sofia Reyes", "Noah Vance"]
        ),
        MediaItem(
            providerID: demoProviderB.id,
            providerName: demoProviderB.displayName,
            streamID: 1006,
            kind: .movie,
            title: "Cinderfall",
            year: "2024",
            durationMinutes: 141,
            genres: ["Action", "Drama"],
            categoryID: "action",
            synopsis: "As Mount Vespera awakens above the harbor of Porto Nero, a marine rescue captain defies evacuation orders to reach three families trapped beyond the lava breakwater.",
            posterURL: "asset://cinderfall",
            backdropURL: "asset://cinderfall",
            rating: 8.1,
            containerExtension: "mkv",
            cast: ["Matteo Conti", "Lucia Ferri", "Roman Král"]
        )
    ]

    public static let series: [MediaItem] = [
        MediaItem(
            providerID: demoProviderB.id,
            providerName: demoProviderB.displayName,
            streamID: 2001,
            kind: .series,
            title: "Northern Beacon",
            year: "2024",
            durationMinutes: 54,
            genres: ["Science fiction", "Drama"],
            categoryID: "scifi",
            synopsis: "Eight-part anthology following coastal observatories around the North Atlantic after synchronized tidal anomalies.",
            posterURL: "asset://saltmere",
            backdropURL: "asset://saltmere",
            rating: 8.8
        ),
        MediaItem(
            providerID: demoProviderA.id,
            providerName: demoProviderA.displayName,
            streamID: 2002,
            kind: .series,
            title: "Polaris Expedition",
            year: "2023",
            durationMinutes: 58,
            genres: ["Adventure", "Drama"],
            categoryID: "adventure",
            synopsis: "Deep-winter survival drama aboard an international Arctic research station cut off from satellite link.",
            posterURL: "asset://halcyon_drift",
            backdropURL: "asset://halcyon_drift",
            rating: 8.6
        ),
        MediaItem(
            providerID: demoProviderB.id,
            providerName: demoProviderB.displayName,
            streamID: 2003,
            kind: .series,
            title: "Iron Ridge Chronicles",
            year: "2024",
            durationMinutes: 50,
            genres: ["Action", "Drama"],
            categoryID: "drama",
            synopsis: "Transcontinental railway detectives navigate espionage, frontier politics, and volcanic terrain.",
            posterURL: "asset://emberline",
            backdropURL: "asset://emberline",
            rating: 8.4
        ),
        MediaItem(
            providerID: demoProviderA.id,
            providerName: demoProviderA.displayName,
            streamID: 2004,
            kind: .series,
            title: "Skyward Isles",
            year: "2024",
            durationMinutes: 26,
            genres: ["Animation", "Adventure"],
            categoryID: "animation",
            synopsis: "Serialized fantasy adventure across twelve floating botanical kingdoms.",
            posterURL: "asset://aster_vale",
            backdropURL: "asset://aster_vale",
            rating: 9.0
        )
    ]

    public static let liveChannels: [MediaItem] = [
        MediaItem(
            providerID: demoProviderA.id,
            providerName: demoProviderA.displayName,
            streamID: 3001,
            kind: .live,
            title: "Jednotka HD",
            genres: ["SK & CZ"],
            categoryID: "sk_cz",
            synopsis: "STVR Jednotka • 1080p50 HEVC • 7-dňový TV Archív",
            posterURL: "asset://saltmere",
            backdropURL: "asset://saltmere",
            containerExtension: "ts",
            tvArchiveEnabled: true,
            tvArchiveDurationDays: 7,
            epgChannelID: "jednotka.sk"
        ),
        MediaItem(
            providerID: demoProviderA.id,
            providerName: demoProviderA.displayName,
            streamID: 3002,
            kind: .live,
            title: "Markíza UHD",
            genres: ["SK & CZ"],
            categoryID: "sk_cz",
            synopsis: "TV Markíza • 4K HDR • Dolby Audio • 7-dňový TV Archív",
            posterURL: "asset://kestrel_bay",
            backdropURL: "asset://kestrel_bay",
            containerExtension: "ts",
            tvArchiveEnabled: true,
            tvArchiveDurationDays: 7,
            epgChannelID: "markiza.sk"
        ),
        MediaItem(
            providerID: demoProviderA.id,
            providerName: demoProviderA.displayName,
            streamID: 3003,
            kind: .live,
            title: "ČT1 HD",
            genres: ["SK & CZ"],
            categoryID: "sk_cz",
            synopsis: "Česká televize 1 • 1080p50 • 7-dňový TV Archív",
            posterURL: "asset://emberline",
            backdropURL: "asset://emberline",
            containerExtension: "ts",
            tvArchiveEnabled: true,
            tvArchiveDurationDays: 7,
            epgChannelID: "ct1.cz"
        ),
        MediaItem(
            providerID: demoProviderA.id,
            providerName: demoProviderA.displayName,
            streamID: 3004,
            kind: .live,
            title: "Canal+ Sport 1 UHD",
            genres: ["Sports", "Football"],
            categoryID: "sports",
            synopsis: "Premier League • Live 4K 50fps • Multi-Audio",
            posterURL: "asset://cinderfall",
            backdropURL: "asset://cinderfall",
            containerExtension: "ts",
            tvArchiveEnabled: true,
            tvArchiveDurationDays: 3,
            epgChannelID: "canalplussport.sk"
        ),
        MediaItem(
            providerID: demoProviderA.id,
            providerName: demoProviderA.displayName,
            streamID: 3005,
            kind: .live,
            title: "Nova Sport 5 F1 HD",
            genres: ["Sports", "Motorsport"],
            categoryID: "sports",
            synopsis: "Formula 1 World Championship • Pitlane & Onboard Feeds",
            posterURL: "asset://halcyon_drift",
            backdropURL: "asset://halcyon_drift",
            containerExtension: "ts",
            tvArchiveEnabled: true,
            tvArchiveDurationDays: 5,
            epgChannelID: "novasport5.cz"
        ),
        MediaItem(
            providerID: demoProviderB.id,
            providerName: demoProviderB.displayName,
            streamID: 3006,
            kind: .live,
            title: "FilmBox Arthouse 4K",
            genres: ["Movies", "Documentary"],
            categoryID: "movies_live",
            synopsis: "24/7 Curated World Cinema in 4K",
            posterURL: "asset://aster_vale",
            backdropURL: "asset://aster_vale",
            containerExtension: "m3u8",
            tvArchiveEnabled: true,
            tvArchiveDurationDays: 7,
            epgChannelID: "filmbox.sk"
        ),
        MediaItem(
            providerID: demoProviderB.id,
            providerName: demoProviderB.displayName,
            streamID: 3099,
            kind: .live,
            title: "Late Night Vault 18+",
            genres: ["18+ Restricted"],
            categoryID: "adult_locked",
            synopsis: "Chránené rodičovským PIN kódom (predvolený PIN: 1234).",
            posterURL: "asset://cinderfall",
            backdropURL: "asset://cinderfall",
            containerExtension: "ts",
            tvArchiveEnabled: false,
            tvArchiveDurationDays: 0
        )
    ]

    public static func sampleEPG(for streamID: Int, now: Date = Date()) -> [EPGProgram] {
        let cal = Calendar.current
        let currentHour = cal.date(from: cal.dateComponents([.year, .month, .day, .hour], from: now)) ?? now

        let titlesByChannel: [Int: [String]] = [
            3001: ["Ranné správy STVR", "Dokument: Tajomstvá pobrežia", "Správy o 19:00", "Saltmere: Cesta k majáku", "Nočný filmový klub"],
            3002: ["Teleráno Špeciál", "Kestrel Bay (Premiéra)", "Televízne noviny", "Extrémne premeny", "Cinderfall"],
            3004: ["Premier League Klasik (Archív)", "Štúdio Matchday Live", "LIVE: Arsenal vs. Liverpool (4K)", "Pozápasová analýza", "PL Highlights"],
            3005: ["GP Monaka – Voľný tréning", "F1 Paddock Insider", "LIVE: Kvalifikácia Formula 1", "Debriefing jazdcov", "Archív F1 Legendy"]
        ]
        let list = titlesByChannel[streamID] ?? [
            "Skorý blok (TV Archív)",
            "Predchádzajúci program (Catch-up)",
            "Práve sa vysiela • NAŽIVO",
            "Nasleduje o chvíľu",
            "Večerný hlavný program"
        ]

        return (-2...2).map { offset in
            let start = currentHour.addingTimeInterval(Double(offset) * 3600)
            let end = start.addingTimeInterval(3600)
            let idx = offset + 2
            return EPGProgram(
                id: "\(streamID)_slot_\(offset)",
                channelStreamID: streamID,
                title: list[idx],
                descriptionText: offset < 0
                    ? "Dostupné v TV Archíve (Timeshift Catch-up) – spustite od začiatku jedným kliknutím."
                    : (offset == 0 ? "Práve prebiehajúce živé vysielanie s možnosťou pretočenia na začiatok." : "Naplánované vysielanie v EPG sprievodcovi."),
                startDate: start,
                endDate: end,
                hasArchive: offset <= 0
            )
        }
    }

    public static let initialContinueWatching: [WatchProgress] = [
        WatchProgress(mediaItem: movies[0], positionSeconds: 6240, durationSeconds: 10020), // Saltmere: 1 h 03 min left
        WatchProgress(mediaItem: movies[3], positionSeconds: 5340, durationSeconds: 6840),  // Aster & Vale: 25 min left
        WatchProgress(mediaItem: movies[2], positionSeconds: 1680, durationSeconds: 9120),  // Emberline: 2 h 04 min left
        WatchProgress(mediaItem: movies[1], positionSeconds: 2940, durationSeconds: 8280),  // Halcyon Drift: 1 h 29 min left
        WatchProgress(mediaItem: movies[5], positionSeconds: 1560, durationSeconds: 8460)   // Cinderfall: 1 h 55 min left
    ]
}
