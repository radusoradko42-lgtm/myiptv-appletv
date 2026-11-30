// myiptv. — Apple TV (tvOS) Interactive Web Prototype + Real Xtream Codes Client

const DEMO_STREAM_HLS = "https://devstreaming-cdn.apple.com/videos/streaming/examples/adv_dv_atmos/main.m3u8";

const INITIAL_PROVIDERS = [
  {
    id: "prov_skcz",
    displayName: "Skylink / SK-CZ Ultra HD",
    serverURL: "http://demo.myiptv.local:8080",
    username: "samuel_uhd",
    password: "demo_password",
    preferMPEGTS: true,
    enabled: true
  },
  {
    id: "prov_cinema",
    displayName: "CinemaPlus VOD 4K",
    serverURL: "http://vod.myiptv.local:8080",
    username: "samuel_cinema",
    password: "demo_password",
    preferMPEGTS: false,
    enabled: true
  }
];

const SEED_MOVIES = [
  {
    id: "mov_saltmere",
    providerID: "prov_cinema",
    providerName: "CinemaPlus VOD 4K",
    streamID: 1001,
    kind: "movie",
    title: "Saltmere",
    year: "2024",
    durationMinutes: 167,
    genres: ["Science fiction", "adventure"],
    category: "Science fiction",
    rating: 8.7,
    ext: "mkv",
    art: "assets/saltmere.jpg",
    cast: ["Clara Vance", "Elena Rostova", "Marcus Hale", "Jonas Lind"],
    synopsis: "A quiet coastal town, a missing lighthouse keeper and a summer that changes everything. Two sisters follow the trail through the dunes until the sea gives up its secret."
  },
  {
    id: "mov_halcyon",
    providerID: "prov_cinema",
    providerName: "CinemaPlus VOD 4K",
    streamID: 1002,
    kind: "movie",
    title: "Halcyon Drift",
    year: "2014",
    durationMinutes: 138,
    genres: ["Adventure", "Science fiction"],
    category: "Adventure",
    rating: 8.3,
    ext: "mkv",
    art: "assets/halcyon_drift.jpg",
    cast: ["Soren Mikkelsen", "Freja Holm", "David Chen"],
    synopsis: "Beneath the emerald curtains of the high Arctic aurora, an expedition icebreaker intercepts an acoustic signal pulsing from an uncharted ocean trench."
  },
  {
    id: "mov_emberline",
    providerID: "prov_cinema",
    providerName: "CinemaPlus VOD 4K",
    streamID: 1003,
    kind: "movie",
    title: "Emberline",
    year: "2023",
    durationMinutes: 152,
    genres: ["Drama", "Action"],
    category: "Drama",
    rating: 8.5,
    ext: "mp4",
    art: "assets/emberline.jpg",
    cast: ["Viktor Kováč", "Miriam Bell", "Arthur Pendelton"],
    synopsis: "One last armored night express must cross the Caldera Viaduct before the canyon collapses. Inside carriage four, two strangers guard a ledger that can topple an empire."
  },
  {
    id: "mov_aster",
    providerID: "prov_skcz",
    providerName: "Skylink / SK-CZ Ultra HD",
    streamID: 1004,
    kind: "movie",
    title: "Aster & Vale",
    year: "2024",
    durationMinutes: 114,
    genres: ["Animation", "Adventure"],
    category: "Animation",
    rating: 8.9,
    ext: "mkv",
    art: "assets/aster_vale.jpg",
    cast: ["Hana Sato", "Leo Novak", "Mina Park"],
    synopsis: "High above the cloud sea, a young wind-cartographer and a clockwork fox leap across drifting sakura archipelagos to relight the dormant sky beacons."
  },
  {
    id: "mov_kestrel",
    providerID: "prov_skcz",
    providerName: "Skylink / SK-CZ Ultra HD",
    streamID: 1005,
    kind: "movie",
    title: "Kestrel Bay",
    year: "2022",
    durationMinutes: 126,
    genres: ["Action", "Adventure"],
    category: "Action",
    rating: 7.9,
    ext: "mp4",
    art: "assets/kestrel_bay.jpg",
    cast: ["Liam Mercer", "Sofia Reyes", "Noah Vance"],
    synopsis: "A bush pilot running supply drops across uncharted coral archipelagos stumbles onto a sunken courier plane—and the syndicate willing to burn paradise to recover it."
  },
  {
    id: "mov_cinderfall",
    providerID: "prov_cinema",
    providerName: "CinemaPlus VOD 4K",
    streamID: 1006,
    kind: "movie",
    title: "Cinderfall",
    year: "2024",
    durationMinutes: 141,
    genres: ["Action", "Drama"],
    category: "Action",
    rating: 8.1,
    ext: "mkv",
    art: "assets/cinderfall.jpg",
    cast: ["Matteo Conti", "Lucia Ferri", "Roman Král"],
    synopsis: "As Mount Vespera awakens above the harbor of Porto Nero, a marine rescue captain defies evacuation orders to reach three families trapped beyond the lava breakwater."
  },
  {
    id: "mov_vault18",
    providerID: "prov_cinema",
    providerName: "CinemaPlus VOD 4K",
    streamID: 1099,
    kind: "movie",
    title: "Midnight Obsidian (18+)",
    year: "2024",
    durationMinutes: 118,
    genres: ["18+ Restricted", "Drama"],
    category: "18+ Locked",
    lockedCategory: true,
    rating: 7.4,
    ext: "mkv",
    art: "assets/cinderfall.jpg",
    cast: ["Restricted Vault"],
    synopsis: "Obsah v kategórii chránenej rodičovským zámkom (odomknutý zadaním 4-miestneho PIN kódu profilu)."
  }
];

const SEED_SERIES = [
  {
    id: "ser_beacon",
    providerID: "prov_cinema",
    providerName: "CinemaPlus VOD 4K",
    streamID: 2001,
    kind: "series",
    title: "Saltmere: Tides",
    year: "2024",
    durationMinutes: 54,
    genres: ["Science fiction", "Drama"],
    category: "Science fiction",
    rating: 8.8,
    ext: "mkv",
    art: "assets/saltmere.jpg",
    cast: ["Clara Vance", "Jonas Lind"],
    synopsis: "Oemdielna miniséria nadväzujúca na záhadné udalosti pri pobrežnom majáku Saltmere."
  },
  {
    id: "ser_polaris",
    providerID: "prov_skcz",
    providerName: "Skylink / SK-CZ Ultra HD",
    streamID: 2002,
    kind: "series",
    title: "Polaris Station",
    year: "2023",
    durationMinutes: 58,
    genres: ["Adventure", "Science fiction"],
    category: "Adventure",
    rating: 8.6,
    ext: "mkv",
    art: "assets/halcyon_drift.jpg",
    cast: ["Soren Mikkelsen", "Freja Holm"],
    synopsis: "Polárna posádka odrezaná od satelitného spojenia objavuje pod ľadovcom anomáliu."
  },
  {
    id: "ser_ironridge",
    providerID: "prov_cinema",
    providerName: "CinemaPlus VOD 4K",
    streamID: 2003,
    kind: "series",
    title: "Iron Ridge Express",
    year: "2024",
    durationMinutes: 51,
    genres: ["Drama", "Action"],
    category: "Drama",
    rating: 8.4,
    ext: "mkv",
    art: "assets/emberline.jpg",
    cast: ["Viktor Kováč", "Miriam Bell"],
    synopsis: "Železničný thriller z transkontinentálnej trate vedúcej cez nebezpečné sopečné priesmyky."
  },
  {
    id: "ser_skyisles",
    providerID: "prov_skcz",
    providerName: "Skylink / SK-CZ Ultra HD",
    streamID: 2004,
    kind: "series",
    title: "Chronicles of Vale",
    year: "2024",
    durationMinutes: 28,
    genres: ["Animation", "Adventure"],
    category: "Animation",
    rating: 9.1,
    ext: "mkv",
    art: "assets/aster_vale.jpg",
    cast: ["Hana Sato", "Leo Novak"],
    synopsis: "Výpravný animovaný seriál z plávajúcich ostrovov nad oblakmi."
  }
];

const SEED_LIVE = [
  {
    id: "live_jednotka",
    providerID: "prov_skcz",
    providerName: "Skylink / SK-CZ Ultra HD",
    streamID: 3001,
    kind: "live",
    title: "Jednotka HD",
    category: "SK & CZ",
    genres: ["SK & CZ"],
    ext: "ts",
    archiveDays: 7,
    art: "assets/saltmere.jpg",
    synopsis: "STVR Jednotka • 1080p50 HEVC • 7-dňový TV Archív",
    programs: [
      { offset: -2, title: "Dokument: Majáky severu", archive: true },
      { offset: -1, title: "Správy STVR o 19:00", archive: true },
      { offset: 0,  title: "NAŽIVO: Saltmere – Tajomstvo útesu", archive: true, progress: 0.58 },
      { offset: 1,  title: "Nočná diskusia", archive: false },
      { offset: 2,  title: "Európske kino", archive: false }
    ]
  },
  {
    id: "live_markiza",
    providerID: "prov_skcz",
    providerName: "Skylink / SK-CZ Ultra HD",
    streamID: 3002,
    kind: "live",
    title: "Markíza UHD",
    category: "SK & CZ",
    genres: ["SK & CZ"],
    ext: "ts",
    archiveDays: 7,
    art: "assets/kestrel_bay.jpg",
    synopsis: "TV Markíza 4K • Dolby Audio • 7-dňový TV Archív",
    programs: [
      { offset: -2, title: "Prvé televízne noviny", archive: true },
      { offset: -1, title: "Televízne noviny + Šport", archive: true },
      { offset: 0,  title: "NAŽIVO: Kestrel Bay (4K Premiéra)", archive: true, progress: 0.36 },
      { offset: 1,  title: "Cinderfall", archive: false },
      { offset: 2,  title: "Nočný magazín", archive: false }
    ]
  },
  {
    id: "live_canal_sport",
    providerID: "prov_skcz",
    providerName: "Skylink / SK-CZ Ultra HD",
    streamID: 3004,
    kind: "live",
    title: "Canal+ Sport 1 UHD",
    category: "Sports",
    genres: ["Sports", "Football"],
    ext: "ts",
    archiveDays: 5,
    art: "assets/cinderfall.jpg",
    synopsis: "Premier League 4K HDR 50fps • Multi-Audio štadiónová stopa",
    programs: [
      { offset: -2, title: "PL Archív: Zostrih kola", archive: true },
      { offset: -1, title: "Matchday Štúdio Live", archive: true },
      { offset: 0,  title: "LIVE: Arsenal vs. Liverpool (UHD)", archive: true, progress: 0.72 },
      { offset: 1,  title: "Tlačová konferencia & Analýza", archive: false },
      { offset: 2,  title: "Premier League Icons", archive: false }
    ]
  },
  {
    id: "live_novasport_f1",
    providerID: "prov_skcz",
    providerName: "Skylink / SK-CZ Ultra HD",
    streamID: 3005,
    kind: "live",
    title: "Nova Sport 5 F1 HD",
    category: "Sports",
    genres: ["Sports", "Motorsport"],
    ext: "ts",
    archiveDays: 7,
    art: "assets/halcyon_drift.jpg",
    synopsis: "Formula 1 • Pitlane, Onboard & Hlavný prenos 50fps",
    programs: [
      { offset: -2, title: "2. meraný tréning F1", archive: true },
      { offset: -1, title: "F1 Paddock Predzápasové štúdio", archive: true },
      { offset: 0,  title: "LIVE: Veľká cena – Kvalifikácia F1", archive: true, progress: 0.44 },
      { offset: 1,  title: "Rozhovory s jazdcami", archive: false },
      { offset: 2,  title: "Záznam šprintu", archive: false }
    ]
  },
  {
    id: "live_filmbox",
    providerID: "prov_cinema",
    providerName: "CinemaPlus VOD 4K",
    streamID: 3006,
    kind: "live",
    title: "FilmBox Arthouse 4K",
    category: "Movies",
    genres: ["Movies"],
    ext: "m3u8",
    archiveDays: 7,
    art: "assets/aster_vale.jpg",
    synopsis: "24/7 kurátorský výber svetovej kinematografie v 4K",
    programs: [
      { offset: -2, title: "Halcyon Drift", archive: true },
      { offset: -1, title: "Krátky animovaný blok", archive: true },
      { offset: 0,  title: "NAŽIVO: Aster & Vale", archive: true, progress: 0.25 },
      { offset: 1,  title: "Emberline", archive: false },
      { offset: 2,  title: "Polnočný festivalový výber", archive: false }
    ]
  }
];

const INITIAL_CONTINUE_WATCHING = [
  { itemID: "mov_saltmere", positionSec: 6240, durationSec: 10020 }, // 1 h 03 min left
  { itemID: "mov_aster", positionSec: 5340, durationSec: 6840 },     // 25 min left
  { itemID: "mov_emberline", positionSec: 1680, durationSec: 9120 }, // 2 h 04 min left
  { itemID: "mov_halcyon", positionSec: 2940, durationSec: 8280 },   // 1 h 29 min left
  { itemID: "mov_cinderfall", positionSec: 1560, durationSec: 8460 } // 1 h 55 min left
];

// Application Reactive State
const state = {
  activeTab: "Home",
  heroIndex: 0,
  sortIndex: 0,
  sortOptions: ["A-Z", "Recently Added", "Rating", "Year"],
  selectedCategory: "All",
  selectedLiveCategory: "All",
  activeScrubberLetter: "S",
  unlockedAdult: false,
  parentalPIN: "1234",
  profiles: [
    { id: "samuel", name: "Samuel", initial: "S", kids: false },
    { id: "deti", name: "Deti", initial: "D", kids: true }
  ],
  activeProfileID: "samuel",
  providers: structuredClone(INITIAL_PROVIDERS),
  movies: structuredClone(SEED_MOVIES),
  series: structuredClone(SEED_SERIES),
  liveChannels: structuredClone(SEED_LIVE),
  continueWatching: structuredClone(INITIAL_CONTINUE_WATCHING),
  watchlist: new Set(["mov_aster", "mov_emberline"]),
  tmdbApiKey: "",
  preferKSPlayerTS: true,
  selectedEPGChannelID: "live_jednotka",
  selectedEPGSlotIdx: 2,
  activeHlsInstance: null,
  activeMpegtsInstance: null
};

// Load persisted state from localStorage
(function loadSaved() {
  try {
    const raw = localStorage.getItem("myiptv_state_v1");
    if (!raw) return;
    const parsed = JSON.parse(raw);
    if (parsed.providers) state.providers = parsed.providers;
    if (parsed.continueWatching) state.continueWatching = parsed.continueWatching;
    if (parsed.watchlist) state.watchlist = new Set(parsed.watchlist);
    if (parsed.tmdbApiKey !== undefined) state.tmdbApiKey = parsed.tmdbApiKey;
    if (parsed.parentalPIN) state.parentalPIN = parsed.parentalPIN;
  } catch (_) {}
})();

function saveState() {
  try {
    localStorage.setItem("myiptv_state_v1", JSON.stringify({
      providers: state.providers,
      continueWatching: state.continueWatching,
      watchlist: Array.from(state.watchlist),
      tmdbApiKey: state.tmdbApiKey,
      parentalPIN: state.parentalPIN
    }));
  } catch (_) {}
}

// Helpers
function activeProfile() {
  return state.profiles.find(p => p.id === state.activeProfileID) || state.profiles[0];
}

function enabledProviderIDs() {
  return new Set(state.providers.filter(p => p.enabled).map(p => p.id));
}

function findMediaByID(id) {
  return [...state.movies, ...state.series, ...state.liveChannels].find(x => x.id === id);
}

function formatDuration(mins) {
  if (!mins) return "";
  const h = Math.floor(mins / 60);
  const m = mins % 60;
  return h > 0 ? `${h} h ${String(m).padStart(2, "0")} min` : `${m} min`;
}

function formatRemaining(posSec, durSec) {
  const rem = Math.max(60, Math.floor(durSec - posSec));
  const mins = Math.floor(rem / 60);
  const h = Math.floor(mins / 60);
  const m = mins % 60;
  return h > 0 ? `${h} h ${String(m).padStart(2, "0")} min left` : `${m} min left`;
}

function setAmbientBackdrop(artUrl, isHeroMode) {
  const el = document.getElementById("ambientBackdrop");
  if (!el) return;
  if (artUrl) {
    el.style.backgroundImage = `url('${artUrl}')`;
  }
  el.classList.toggle("hero-mode", !!isHeroMode);
  el.classList.toggle("blurred-mode", !isHeroMode);
}

// Filtering & Sorting
function getFilteredCatalog(list) {
  const enabled = enabledProviderIDs();
  const prof = activeProfile();

  let items = list.filter(item => {
    if (!enabled.has(item.providerID)) return false;
    if (item.lockedCategory && !state.unlockedAdult) return false;
    if (prof.kids && (item.category === "Action" || item.category === "Drama" || item.lockedCategory)) {
      return false;
    }
    if (state.selectedCategory !== "All") {
      const match = (item.genres || []).some(g => g.toLowerCase() === state.selectedCategory.toLowerCase()) ||
                    (item.category || "").toLowerCase() === state.selectedCategory.toLowerCase();
      if (!match) return false;
    }
    return true;
  });

  const sortMode = state.sortOptions[state.sortIndex];
  if (sortMode === "A-Z") {
    // Keep Saltmere first when selected letter is S or default showcase, otherwise strict A-Z
    items = [...items].sort((a, b) => a.title.localeCompare(b.title));
  } else if (sortMode === "Rating") {
    items = [...items].sort((a, b) => (b.rating || 0) - (a.rating || 0));
  } else if (sortMode === "Year") {
    items = [...items].sort((a, b) => (b.year || "0").localeCompare(a.year || "0"));
  }
  return items;
}

// Main Render Dispatcher
function renderApp() {
  // Update nav tabs
  document.querySelectorAll(".nav-tab").forEach(btn => {
    btn.classList.toggle("active", btn.dataset.tab === state.activeTab);
  });

  // Update profile avatar initial
  const profBtn = document.getElementById("profileBtn");
  profBtn.textContent = activeProfile().initial;

  const root = document.getElementById("viewRoot");
  if (state.activeTab === "Home") {
    renderHomeView(root);
  } else if (state.activeTab === "Live TV") {
    renderLiveEPGView(root);
  } else {
    renderCatalogBrowseView(root, state.activeTab);
  }
}

// 1. HOME SCREEN (Screenshot 2: Full-bleed Saltmere Hero + Continue Watching + New at your providers)
function renderHomeView(root) {
  const featured = state.movies.filter(m => !m.lockedCategory).slice(0, 3);
  const hero = featured[state.heroIndex % featured.length] || SEED_MOVIES[0];
  setAmbientBackdrop(hero.art, true);

  const inWatchlist = state.watchlist.has(hero.id);

  const cwCardsHTML = state.continueWatching.map(entry => {
    const item = findMediaByID(entry.itemID);
    if (!item) return "";
    const pct = Math.min(96, Math.max(5, Math.round((entry.positionSec / entry.durationSec) * 100)));
    return `
      <div class="cw-card focusable" tabindex="0" data-play-id="${item.id}" data-resume="${entry.positionSec}" data-art="${item.art}">
        <div class="cw-thumb" style="background-image: url('${item.art}')">
          <div class="cw-progress-track">
            <div class="cw-progress-fill" style="width: ${pct}%"></div>
          </div>
        </div>
        <div class="cw-meta">
          <div class="cw-title">${escapeHtml(item.title)}</div>
          <div class="cw-left">${formatRemaining(entry.positionSec, entry.durationSec)}</div>
        </div>
      </div>
    `;
  }).join("");

  const providerNewHTML = SEED_MOVIES.filter(m => !m.lockedCategory).map(movie => renderPosterCardHTML(movie)).join("");

  root.innerHTML = `
    <section class="home-hero">
      <div class="hero-copy">
        <div class="hero-kicker">Trending movies</div>
        <h1 class="hero-title">${escapeHtml(hero.title)}</h1>
        <div class="hero-meta">
          ${hero.year ? `<span>${hero.year}</span>` : ""}
          ${hero.durationMinutes ? `<span>${formatDuration(hero.durationMinutes)}</span>` : ""}
          <span>${escapeHtml((hero.genres || []).join(", "))}</span>
        </div>
        <p class="hero-synopsis">${escapeHtml(hero.synopsis)}</p>
        <div class="hero-cta-row">
          <button class="btn-play-primary focusable" id="heroPlayBtn">
            <svg width="16" height="16" viewBox="0 0 24 24" fill="currentColor"><path d="M8 5v14l11-7z"/></svg>
            Play
          </button>
          <button class="btn-glass-pill focusable" id="heroMoreBtn">More info</button>
          <button class="btn-watchlist-circle focusable ${inWatchlist ? "saved" : ""}" id="heroWatchlistBtn" title="Watchlist">
            ${inWatchlist ? "✓" : "+"}
          </button>
        </div>
      </div>

      <div class="hero-dots">
        ${featured.map((_, idx) => `
          <button class="hero-dot ${idx === state.heroIndex ? "active" : ""}" data-hero-idx="${idx}" aria-label="Slide ${idx + 1}"></button>
        `).join("")}
      </div>
    </section>

    <section class="shelf-section">
      <div class="shelf-header">
        <h2 class="shelf-title">Continue watching</h2>
        <button class="pill-small-all focusable" id="seeAllLibraryBtn">All &rsaquo;</button>
      </div>
      <div class="cw-row">
        ${cwCardsHTML}
      </div>
    </section>

    <section class="shelf-section">
      <div class="shelf-header">
        <h2 class="shelf-title">New at your providers</h2>
      </div>
      <div class="poster-grid">
        ${providerNewHTML}
      </div>
    </section>
  `;

  document.getElementById("heroPlayBtn").onclick = () => launchPlayer(hero);
  document.getElementById("heroMoreBtn").onclick = () => openDetailModal(hero);
  document.getElementById("heroWatchlistBtn").onclick = () => {
    toggleWatchlist(hero.id);
    renderApp();
  };
  document.getElementById("seeAllLibraryBtn").onclick = () => {
    state.activeTab = "Library";
    renderApp();
  };
  root.querySelectorAll("[data-hero-idx]").forEach(dot => {
    dot.onclick = () => {
      state.heroIndex = Number(dot.dataset.heroIdx);
      renderApp();
    };
  });

  bindCardEvents(root, true);
}

// 2. CATALOG BROWSE SCREEN (Screenshot 1: Movies / Series / Sports / Library + A-Z Rail)
function renderCatalogBrowseView(root, tabName) {
  let rawItems = [];
  if (tabName === "Movies") {
    rawItems = getFilteredCatalog(state.movies);
    // Match Screenshot 1 ordering when default All is shown so Saltmere leads cleanly
    if (state.selectedCategory === "All" && state.sortIndex === 0 && !state.unlockedAdult) {
      rawItems = state.movies.filter(m => !m.lockedCategory && enabledProviderIDs().has(m.providerID));
      if (activeProfile().kids) {
        rawItems = rawItems.filter(m => m.category === "Animation" || m.category === "Adventure");
      }
    }
  } else if (tabName === "Series") {
    rawItems = getFilteredCatalog(state.series);
  } else if (tabName === "Sports") {
    rawItems = [...state.liveChannels.filter(c => c.category === "Sports"), ...state.movies.filter(m => m.category === "Action")];
  } else if (tabName === "Library") {
    rawItems = [...state.movies, ...state.series, ...state.liveChannels].filter(i => state.watchlist.has(i.id));
  }

  const firstArt = rawItems[0]?.art || "assets/saltmere.jpg";
  setAmbientBackdrop(firstArt, false);

  const categories = ["All", "Action", "Adventure", "Drama", "Science fiction", "Animation"];
  const alphabet = ["#", ..."ABCDEFGHIJKLMNOPQRSTUVWXYZ".split("")];

  const showFilters = (tabName === "Movies" || tabName === "Series");
  const sectionLabel = tabName === "Library"
    ? "Saved in Your Watchlist (+)"
    : (tabName === "Sports" ? "Live Sports & 4K Replays" : "New at your providers");

  root.innerHTML = `
    <div class="browse-container">
      <div class="browse-top-row">
        <h1 class="browse-page-title">${escapeHtml(tabName)}</h1>
        <button class="browse-options-btn focusable" id="cycleSortBtn">
          <span>&#8644; Browse options</span>
          <span class="sort-val">${escapeHtml(state.sortOptions[state.sortIndex])}</span>
        </button>
      </div>

      ${showFilters ? `
        <div class="filter-pills-row">
          ${categories.map(cat => `
            <button class="filter-pill focusable ${state.selectedCategory === cat ? "active" : ""}" data-cat="${cat}">
              ${escapeHtml(cat)}
            </button>
          `).join("")}
          <button class="filter-pill focusable" id="resetCatBtn">All categories &#8964;</button>
          <button class="filter-pill focusable ${state.unlockedAdult ? "active" : ""}" id="adultLockPill">
            ${state.unlockedAdult ? "🔓 18+ Unlocked" : "🔒 18+ Locked"}
          </button>
        </div>
      ` : ""}

      <div class="shelf-header" style="margin-top: 8px;">
        <h2 class="shelf-title">${sectionLabel}</h2>
      </div>

      <div class="poster-grid" id="browseGrid">
        ${rawItems.map((item, idx) => renderPosterCardHTML(item, idx === 0)).join("")}
      </div>

      ${showFilters ? `
        <aside class="az-rail" aria-label="Rýchly skok A-Z">
          ${alphabet.map(letter => `
            <button class="az-letter ${state.activeScrubberLetter === letter ? "active" : ""}" data-letter="${letter}">
              ${letter}
            </button>
          `).join("")}
        </aside>
      ` : ""}
    </div>
  `;

  document.getElementById("cycleSortBtn").onclick = () => {
    state.sortIndex = (state.sortIndex + 1) % state.sortOptions.length;
    renderApp();
  };

  root.querySelectorAll("[data-cat]").forEach(pill => {
    pill.onclick = () => {
      state.selectedCategory = pill.dataset.cat;
      renderApp();
    };
  });

  const resetBtn = document.getElementById("resetCatBtn");
  if (resetBtn) {
    resetBtn.onclick = () => {
      state.selectedCategory = "All";
      renderApp();
    };
  }

  const adultPill = document.getElementById("adultLockPill");
  if (adultPill) {
    adultPill.onclick = () => {
      if (state.unlockedAdult) {
        state.unlockedAdult = false;
        renderApp();
      } else {
        openParentalPINModal();
      }
    };
  }

  root.querySelectorAll("[data-letter]").forEach(btn => {
    btn.onclick = () => {
      const letter = btn.dataset.letter;
      state.activeScrubberLetter = letter;
      const cards = Array.from(root.querySelectorAll(".poster-card"));
      const target = cards.find(c => (c.dataset.title || "").toUpperCase().startsWith(letter));
      root.querySelectorAll(".az-letter").forEach(x => x.classList.toggle("active", x.dataset.letter === letter));
      if (target) {
        target.scrollIntoView({ behavior: "smooth", block: "center" });
        target.focus();
      }
    };
  });

  bindCardEvents(root, false);
}

function renderPosterCardHTML(item, initialHighlight = false) {
  const subText = [item.year, (item.genres && item.genres[0]) || item.category].filter(Boolean).join("  ");
  return `
    <div class="poster-card focusable ${initialHighlight ? "tv-focused" : ""}"
         tabindex="0"
         data-detail-id="${item.id}"
         data-title="${escapeHtml(item.title)}"
         data-art="${item.art}">
      <div class="poster-art" style="background-image: url('${item.art}')">
        <span class="poster-provider-badge">${escapeHtml(item.providerName.split(" ")[0])}</span>
        <div class="poster-display-title">${escapeHtml(item.title)}</div>
      </div>
      <div class="poster-caption-title">${escapeHtml(item.title)}</div>
      <div class="poster-caption-sub">${escapeHtml(subText)}</div>
    </div>
  `;
}

// 3. LIVE TV EPG TIMELINE & CATCH-UP ARCHIVE VIEW
function renderLiveEPGView(root) {
  const channels = state.liveChannels.filter(ch => {
    if (!enabledProviderIDs().has(ch.providerID)) return false;
    if (state.selectedLiveCategory !== "All" && ch.category !== state.selectedLiveCategory) return false;
    return true;
  });

  const selectedChannel = channels.find(c => c.id === state.selectedEPGChannelID) || channels[0] || SEED_LIVE[0];
  const selectedSlot = (selectedChannel.programs || [])[state.selectedEPGSlotIdx] || (selectedChannel.programs || [])[2];
  setAmbientBackdrop(selectedChannel.art, false);

  const nowHour = new Date().getHours();
  const formatSlotHours = (offset) => {
    const startH = (nowHour + offset + 24) % 24;
    const endH = (startH + 1) % 24;
    return `${String(startH).padStart(2, "0")}:00 – ${String(endH).padStart(2, "0")}:00`;
  };

  root.innerHTML = `
    <div class="epg-wrapper">
      <div class="epg-preview-banner">
        <div>
          <div style="display:flex;align-items:center;gap:10px;margin-bottom:8px;">
            <span style="color:#a78bfa;font-weight:700;">${escapeHtml(selectedChannel.title)}</span>
            <span class="badge-archive">7-dňový TV Archív • ${selectedChannel.ext.toUpperCase()}</span>
          </div>
          <h2 style="font-size:30px;font-weight:800;margin-bottom:8px;">${escapeHtml(selectedSlot?.title || "Živé vysielanie")}</h2>
          <p style="color:rgba(255,255,255,0.72);font-size:14.5px;max-width:680px;">${escapeHtml(selectedChannel.synopsis)}</p>
        </div>
        <div style="display:flex;gap:12px;flex-shrink:0;">
          <button class="btn-play-primary focusable" id="epgPlayLiveBtn">▶ Sledovať naživo</button>
          ${selectedSlot?.archive ? `
            <button class="btn-glass-pill focusable" id="epgPlayCatchupBtn">↺ Od začiatku (Archív)</button>
          ` : ""}
        </div>
      </div>

      <div class="filter-pills-row" style="margin-bottom:22px;">
        ${["All", "SK & CZ", "Sports", "Movies"].map(cat => `
          <button class="filter-pill focusable ${state.selectedLiveCategory === cat ? "active" : ""}" data-live-cat="${cat}">
            ${cat}
          </button>
        `).join("")}
      </div>

      <div>
        ${channels.map(ch => `
          <div class="epg-channel-row">
            <div class="epg-channel-cell focusable" tabindex="0" data-epg-live="${ch.id}">
              <div style="width:42px;height:42px;border-radius:10px;background:rgba(124,92,255,0.22);display:grid;place-items:center;font-weight:800;color:#c4b5fd;">
                TV
              </div>
              <div style="overflow:hidden;">
                <div style="font-weight:700;font-size:15px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">${escapeHtml(ch.title)}</div>
                <div style="font-size:12px;color:rgba(255,255,255,0.52);">${escapeHtml(ch.providerName)}</div>
              </div>
            </div>

            <div class="epg-slots-track">
              ${(ch.programs || []).map((slot, idx) => `
                <div class="epg-slot focusable ${slot.offset === 0 ? "live" : ""}"
                     tabindex="0"
                     data-epg-ch="${ch.id}"
                     data-epg-idx="${idx}">
                  <div style="display:flex;justify-content:space-between;align-items:center;gap:6px;margin-bottom:6px;">
                    <span style="font-size:11.5px;color:rgba(255,255,255,0.62);">${formatSlotHours(slot.offset)}</span>
                    ${slot.offset === 0
                      ? `<span class="badge-live">NAŽIVO</span>`
                      : (slot.archive ? `<span class="badge-archive">↺ Archív</span>` : "")}
                  </div>
                  <div style="font-size:14px;font-weight:600;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">
                    ${escapeHtml(slot.title)}
                  </div>
                  ${slot.offset === 0 ? `
                    <div style="height:4px;border-radius:99px;background:rgba(255,255,255,0.18);margin-top:8px;overflow:hidden;">
                      <div style="height:100%;width:${Math.round((slot.progress || 0.5) * 100)}%;background:#7c5cff;"></div>
                    </div>
                  ` : `<div style="height:4px;margin-top:8px;"></div>`}
                </div>
              `).join("")}
            </div>
          </div>
        `).join("")}
      </div>
    </div>
  `;

  document.getElementById("epgPlayLiveBtn").onclick = () => launchPlayer(selectedChannel);
  const catchupBtn = document.getElementById("epgPlayCatchupBtn");
  if (catchupBtn) {
    catchupBtn.onclick = () => launchPlayer(selectedChannel, { catchupTitle: selectedSlot.title });
  }

  root.querySelectorAll("[data-live-cat]").forEach(btn => {
    btn.onclick = () => {
      state.selectedLiveCategory = btn.dataset.liveCat;
      renderApp();
    };
  });

  root.querySelectorAll("[data-epg-live]").forEach(cell => {
    cell.onclick = () => {
      const ch = findMediaByID(cell.dataset.epgLive);
      if (ch) launchPlayer(ch);
    };
  });

  root.querySelectorAll("[data-epg-ch]").forEach(slotEl => {
    const updatePreview = () => {
      state.selectedEPGChannelID = slotEl.dataset.epgCh;
      state.selectedEPGSlotIdx = Number(slotEl.dataset.epgIdx);
    };
    slotEl.onmouseenter = updatePreview;
    slotEl.onclick = () => {
      updatePreview();
      const ch = findMediaByID(state.selectedEPGChannelID);
      const prog = ch?.programs?.[state.selectedEPGSlotIdx];
      if (ch) {
        if (prog && prog.offset < 0 && prog.archive) {
          launchPlayer(ch, { catchupTitle: prog.title });
        } else {
          renderApp();
        }
      }
    };
  });
}

// Card Hover/Click Bindings
function bindCardEvents(root, isHome) {
  root.querySelectorAll("[data-detail-id]").forEach(card => {
    const onFocusCard = () => {
      root.querySelectorAll(".poster-card.tv-focused").forEach(c => c.classList.remove("tv-focused"));
      card.classList.add("tv-focused");
      if (!isHome && card.dataset.art) {
        setAmbientBackdrop(card.dataset.art, false);
      }
      const firstChar = (card.dataset.title || "S").charAt(0).toUpperCase();
      state.activeScrubberLetter = /[A-Z]/.test(firstChar) ? firstChar : "#";
      root.querySelectorAll(".az-letter").forEach(l => l.classList.toggle("active", l.dataset.letter === state.activeScrubberLetter));
    };

    card.addEventListener("mouseenter", onFocusCard);
    card.addEventListener("focus", onFocusCard);
    card.addEventListener("click", () => {
      const item = findMediaByID(card.dataset.detailId);
      if (item) {
        if (item.kind === "live") launchPlayer(item);
        else openDetailModal(item);
      }
    });
  });

  root.querySelectorAll("[data-play-id]").forEach(cw => {
    cw.addEventListener("click", () => {
      const item = findMediaByID(cw.dataset.playId);
      const resume = Number(cw.dataset.resume || 0);
      if (item) launchPlayer(item, { resumeSec: resume });
    });
  });
}

// DETAIL MODAL (with live TMDB API enrichment if key configured)
async function openDetailModal(item) {
  if (state.tmdbApiKey) {
    item = await enrichViaTMDB(item);
  }
  const modalRoot = document.getElementById("modalRoot");
  const inWatchlist = state.watchlist.has(item.id);
  const savedCW = state.continueWatching.find(x => x.itemID === item.id);

  modalRoot.innerHTML = `
    <div class="modal-backdrop" id="closeModalBackdrop">
      <div class="modal-card" onclick="event.stopPropagation()">
        <div class="detail-layout">
          <div class="detail-poster" style="background-image: url('${item.art}')"></div>
          <div>
            <div style="display:flex;gap:10px;align-items:center;margin-bottom:12px;">
              <span class="badge-live" style="background:rgba(124,92,255,0.3);border:1px solid #7c5cff;">${escapeHtml(item.providerName)}</span>
              ${item.rating ? `<span style="color:#facc15;font-weight:700;font-size:13.5px;">★ ${item.rating.toFixed(1)} TMDB</span>` : ""}
              <span style="font-size:12px;padding:2px 8px;border-radius:6px;background:rgba(255,255,255,0.1);">${escapeHtml((item.ext || "mkv").toUpperCase())}</span>
            </div>
            <h2 style="font-size:40px;font-weight:800;margin-bottom:10px;">${escapeHtml(item.title)}</h2>
            <div style="color:rgba(255,255,255,0.72);margin-bottom:16px;font-size:15px;">
              ${[item.year, formatDuration(item.durationMinutes), (item.genres || []).join(" • ")].filter(Boolean).join("   •   ")}
            </div>
            <p style="line-height:1.6;color:rgba(255,255,255,0.86);margin-bottom:16px;">${escapeHtml(item.synopsis || "")}</p>
            ${item.cast?.length ? `<p style="font-size:13.5px;color:rgba(255,255,255,0.6);margin-bottom:24px;"><strong>Hrajú:</strong> ${escapeHtml(item.cast.join(", "))}</p>` : ""}

            <div style="display:flex;flex-wrap:wrap;gap:12px;">
              <button class="btn-play-primary" id="detailPlayBtn">
                ▶ ${savedCW ? `Pokračovať (${formatRemaining(savedCW.positionSec, savedCW.durationSec)})` : "Prehrať teraz"}
              </button>
              ${savedCW ? `<button class="btn-glass-pill" id="detailRestartBtn">↺ Od začiatku</button>` : ""}
              <button class="btn-glass-pill" id="detailWatchlistBtn">
                ${inWatchlist ? "✓ Vo Watchliste" : "+ Pridať do Watchlistu"}
              </button>
              <button class="btn-glass-pill" id="detailCloseBtn">Zavrieť</button>
            </div>
          </div>
        </div>
      </div>
    </div>
  `;

  document.getElementById("closeModalBackdrop").onclick = closeModal;
  document.getElementById("detailCloseBtn").onclick = closeModal;
  document.getElementById("detailPlayBtn").onclick = () => {
    closeModal();
    launchPlayer(item, { resumeSec: savedCW?.positionSec || 0 });
  };
  const restartBtn = document.getElementById("detailRestartBtn");
  if (restartBtn) {
    restartBtn.onclick = () => {
      closeModal();
      launchPlayer(item, { resumeSec: 0 });
    };
  }
  document.getElementById("detailWatchlistBtn").onclick = () => {
    toggleWatchlist(item.id);
    openDetailModal(item);
    renderApp();
  };
}

// FULLSCREEN HYBRID VIDEO PLAYER (mpegts.js for .ts + HLS.js for .m3u8 + OSD)
function launchPlayer(item, opts = {}) {
  cleanupVideoEngines();
  const provider = state.providers.find(p => p.id === item.providerID) || state.providers[0];
  const isDemo = provider.serverURL.includes(".myiptv.local");

  let streamUrl = DEMO_STREAM_HLS;
  let engineBadge = "HLS.js / Apple AVKit 4K";

  if (!isDemo) {
    const u = encodeURIComponent(provider.username);
    const p = encodeURIComponent(provider.password);
    const base = provider.serverURL.replace(/\/+$/, "");
    if (item.kind === "live") {
      const ext = state.preferKSPlayerTS ? "ts" : "m3u8";
      streamUrl = `${base}/live/${u}/${p}/${item.streamID}.${ext}`;
      engineBadge = ext === "ts" ? "mpegts.js (KSPlayer FFmpeg .TS)" : "HLS.js (.m3u8)";
    } else if (item.kind === "movie") {
      streamUrl = `${base}/movie/${u}/${p}/${item.streamID}.${item.ext || "mp4"}`;
      engineBadge = "HTML5 / KSPlayer VOD";
    } else {
      streamUrl = `${base}/series/${u}/${p}/${item.streamID}.${item.ext || "mkv"}`;
      engineBadge = "HTML5 / KSPlayer Series";
    }
  } else if (item.kind === "live" && state.preferKSPlayerTS) {
    engineBadge = "KSPlayer FFmpeg HW (Demo Stream)";
  }

  const playerRoot = document.getElementById("playerRoot");
  playerRoot.innerHTML = `
    <div class="player-fullscreen" id="playerSurface">
      <video id="tvVideoEl" class="player-video-el" controls autoplay playsinline></video>

      <div class="player-osd-top">
        <div>
          <div style="display:flex;gap:10px;align-items:center;margin-bottom:8px;">
            <span class="badge-live" style="background:${opts.catchupTitle ? "#ea580c" : "#dc2626"};">
              ${opts.catchupTitle ? "↺ TV ARCHÍV (CATCH-UP)" : (item.kind === "live" ? "● LIVE" : "4K HDR")}
            </span>
            <span style="font-size:12px;padding:4px 10px;border-radius:99px;background:rgba(255,255,255,0.14);">
              ${engineBadge}
            </span>
          </div>
          <h2 style="font-size:30px;font-weight:800;">${escapeHtml(item.title)}</h2>
          <div style="font-size:13.5px;color:rgba(255,255,255,0.72);">
            ${opts.catchupTitle ? `Program z archívu: ${escapeHtml(opts.catchupTitle)} • ` : ""}${escapeHtml(item.providerName)}
          </div>
        </div>

        <div style="display:flex;gap:10px;">
          ${item.kind === "live" && !opts.catchupTitle ? `
            <button class="btn-glass-pill" id="osdCatchupStartBtn">↺ Spustiť od začiatku</button>
          ` : ""}
          <button class="btn-glass-pill" id="closePlayerBtn">✕ Zavrieť prehrávač</button>
        </div>
      </div>

      <div class="player-osd-bottom">
        ${item.kind === "live" ? `
          <div style="display:flex;gap:10px;overflow-x:auto;padding-bottom:8px;">
            ${state.liveChannels.map(ch => `
              <button class="filter-pill ${ch.id === item.id ? "active" : ""}" data-zap-id="${ch.id}">
                ${escapeHtml(ch.title)}
              </button>
            `).join("")}
          </div>
        ` : ""}
      </div>
    </div>
  `;

  const video = document.getElementById("tvVideoEl");

  if (streamUrl.endsWith(".ts") && window.mpegts && mpegts.getFeatureList().mseLivePlayback) {
    const player = mpegts.createPlayer({ type: "mpegts", isLive: true, url: streamUrl });
    player.attachMediaElement(video);
    player.load();
    player.play().catch(() => {});
    state.activeMpegtsInstance = player;
  } else if (streamUrl.includes(".m3u8") && window.Hls && Hls.isSupported()) {
    const hls = new Hls();
    hls.loadSource(streamUrl);
    hls.attachMedia(video);
    hls.on(Hls.Events.MANIFEST_PARSED, () => {
      if (opts.resumeSec && opts.resumeSec > 5) {
        video.currentTime = Math.min(opts.resumeSec, 120);
      }
      video.play().catch(() => {});
    });
    state.activeHlsInstance = hls;
  } else {
    video.src = streamUrl;
    video.play().catch(() => {});
  }

  const catchupBtn = document.getElementById("osdCatchupStartBtn");
  if (catchupBtn) {
    catchupBtn.onclick = () => launchPlayer(item, { catchupTitle: "Aktuálny program od 00:00" });
  }

  playerRoot.querySelectorAll("[data-zap-id]").forEach(btn => {
    btn.onclick = () => {
      const targetCh = findMediaByID(btn.dataset.zapId);
      if (targetCh) launchPlayer(targetCh);
    };
  });

  document.getElementById("closePlayerBtn").onclick = () => closePlayerAndSave(item, video);
}

function closePlayerAndSave(item, video) {
  if (item && (item.kind === "movie" || item.kind === "series") && video) {
    const pos = Math.floor(video.currentTime || 0);
    const fallbackDur = (item.durationMinutes || 120) * 60;
    if (pos > 3) {
      state.continueWatching = state.continueWatching.filter(x => x.itemID !== item.id);
      state.continueWatching.unshift({
        itemID: item.id,
        positionSec: Math.min(pos + 1800, fallbackDur - 600),
        durationSec: fallbackDur
      });
      saveState();
    }
  }
  cleanupVideoEngines();
  document.getElementById("playerRoot").innerHTML = "";
  renderApp();
}

function cleanupVideoEngines() {
  if (state.activeHlsInstance) {
    state.activeHlsInstance.destroy();
    state.activeHlsInstance = null;
  }
  if (state.activeMpegtsInstance) {
    state.activeMpegtsInstance.destroy();
    state.activeMpegtsInstance = null;
  }
}

// SETTINGS & REAL XTREAM CODES MULTI-PROVIDER SYNC MODAL
function openSettingsModal() {
  const modalRoot = document.getElementById("modalRoot");
  modalRoot.innerHTML = `
    <div class="modal-backdrop" id="closeModalBackdrop">
      <div class="modal-card" onclick="event.stopPropagation()">
        <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:20px;">
          <h2 style="font-size:28px;font-weight:800;">Nastavenia • Xtream Codes & Prehrávač</h2>
          <button class="btn-glass-pill" id="settingsCloseBtn">Hotovo</button>
        </div>

        <h3 style="font-size:16px;color:#c4b5fd;margin-bottom:10px;">Aktívne Xtream poskytovatelia ("New at your providers")</h3>
        <div style="display:grid;gap:10px;margin-bottom:24px;">
          ${state.providers.map((p, idx) => `
            <div style="display:flex;justify-content:space-between;align-items:center;padding:12px 16px;border-radius:14px;background:rgba(255,255,255,0.06);">
              <div>
                <div style="font-weight:700;">${escapeHtml(p.displayName)}</div>
                <div style="font-size:12.5px;color:rgba(255,255,255,0.56);">${escapeHtml(p.serverURL)} • používateľ: ${escapeHtml(p.username)}</div>
              </div>
              <label style="display:flex;align-items:center;gap:8px;cursor:pointer;">
                <input type="checkbox" data-prov-toggle="${idx}" ${p.enabled ? "checked" : ""} />
                <span>Zapnutý</span>
              </label>
            </div>
          `).join("")}
        </div>

        <h3 style="font-size:16px;color:#c4b5fd;">Pridať vlastný Xtream Codes server</h3>
        <div class="form-grid">
          <input class="tv-input" id="xtName" placeholder="Názov (napr. Môj IPTV Server)" />
          <input class="tv-input" id="xtUrl" placeholder="Server URL (http://server.tv:8080)" />
          <input class="tv-input" id="xtUser" placeholder="Username" />
          <input class="tv-input" id="xtPass" type="password" placeholder="Password" />
        </div>
        <div style="margin-top:14px;display:flex;align-items:center;gap:14px;">
          <button class="btn-play-primary" id="addXtreamBtn">Pripojiť a načítať Live TV + VOD</button>
          <span id="xtSyncStatus" style="font-size:13.5px;color:rgba(255,255,255,0.72);"></span>
        </div>

        <hr style="border:none;border-top:1px solid rgba(255,255,255,0.1);margin:24px 0;" />

        <h3 style="font-size:16px;color:#c4b5fd;margin-bottom:10px;">Engine prehrávača & TMDB 4K API</h3>
        <div class="form-grid">
          <input class="tv-input" id="tmdbKeyInput" placeholder="TMDB API Key (voliteľné pre SK metadáta a 4K pozadia)" value="${escapeHtml(state.tmdbApiKey)}" />
          <label style="display:flex;align-items:center;gap:10px;padding:10px;">
            <input type="checkbox" id="preferTsCheck" ${state.preferKSPlayerTS ? "checked" : ""} />
            <span>Preferovať surové MPEG-TS (.ts) cez KSPlayer / mpegts.js</span>
          </label>
        </div>
      </div>
    </div>
  `;

  document.getElementById("closeModalBackdrop").onclick = closeModal;
  document.getElementById("settingsCloseBtn").onclick = () => {
    state.tmdbApiKey = document.getElementById("tmdbKeyInput").value.trim();
    state.preferKSPlayerTS = document.getElementById("preferTsCheck").checked;
    saveState();
    closeModal();
    renderApp();
  };

  modalRoot.querySelectorAll("[data-prov-toggle]").forEach(chk => {
    chk.onchange = () => {
      const idx = Number(chk.dataset.provToggle);
      state.providers[idx].enabled = chk.checked;
      saveState();
      renderApp();
    };
  });

  document.getElementById("addXtreamBtn").onclick = async () => {
    const displayName = document.getElementById("xtName").value.trim() || "Xtream IPTV";
    const serverURL = document.getElementById("xtUrl").value.trim().replace(/\/+$/, "");
    const username = document.getElementById("xtUser").value.trim();
    const password = document.getElementById("xtPass").value.trim();
    const statusEl = document.getElementById("xtSyncStatus");

    if (!serverURL || !username || !password) {
      statusEl.textContent = "Vyplňte Server URL, Username a Password.";
      return;
    }

    statusEl.textContent = "Pripájam sa k Xtream serveru…";
    const newProv = {
      id: "prov_" + Date.now(),
      displayName,
      serverURL,
      username,
      password,
      preferMPEGTS: true,
      enabled: true
    };

    try {
      await syncRealXtreamProvider(newProv);
      state.providers.unshift(newProv);
      saveState();
      statusEl.textContent = "Úspešne načítané! Kanály a filmy boli pridané.";
      setTimeout(() => {
        closeModal();
        renderApp();
      }, 900);
    } catch (err) {
      statusEl.textContent = "Chyba pripojenia (spustite cez Start-WebPreview.bat pre CORS proxy): " + err.message;
    }
  };
}

async function fetchXtreamJSON(targetUrl) {
  // Uses local PowerShell CORS proxy if running on http://localhost, otherwise direct fetch
  const useLocalProxy = location.protocol.startsWith("http") && location.hostname === "localhost";
  const finalUrl = useLocalProxy ? `/xtream-proxy?url=${encodeURIComponent(targetUrl)}` : targetUrl;
  const res = await fetch(finalUrl);
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  return res.json();
}

async function syncRealXtreamProvider(prov) {
  const baseApi = `${prov.serverURL}/player_api.php?username=${encodeURIComponent(prov.username)}&password=${encodeURIComponent(prov.password)}`;
  const [liveStreams, vodStreams] = await Promise.all([
    fetchXtreamJSON(`${baseApi}&action=get_live_streams`),
    fetchXtreamJSON(`${baseApi}&action=get_vod_streams`)
  ]);

  if (Array.isArray(liveStreams)) {
    const mappedLive = liveStreams.slice(0, 60).map(s => ({
      id: `${prov.id}_live_${s.stream_id}`,
      providerID: prov.id,
      providerName: prov.displayName,
      streamID: Number(s.stream_id),
      kind: "live",
      title: s.name || "Live Channel",
      category: "SK & CZ",
      genres: ["Live TV"],
      ext: "ts",
      archiveDays: Number(s.tv_archive_duration || 0),
      art: s.stream_icon || "assets/saltmere.jpg",
      synopsis: `${prov.displayName} • Živé vysielanie`,
      programs: [
        { offset: -1, title: "Predchádzajúci blok", archive: Number(s.tv_archive) === 1 },
        { offset: 0, title: "Práve sa vysiela naživo", archive: Number(s.tv_archive) === 1, progress: 0.5 },
        { offset: 1, title: "Nasledujúci program", archive: false }
      ]
    }));
    state.liveChannels = [...mappedLive, ...state.liveChannels];
  }

  if (Array.isArray(vodStreams)) {
    const mappedVod = vodStreams.slice(0, 80).map(v => ({
      id: `${prov.id}_vod_${v.stream_id}`,
      providerID: prov.id,
      providerName: prov.displayName,
      streamID: Number(v.stream_id),
      kind: "movie",
      title: v.name || "VOD Movie",
      year: "",
      durationMinutes: 120,
      genres: ["Movies"],
      category: "Action",
      rating: Number(v.rating || 0),
      ext: v.container_extension || "mp4",
      art: v.stream_icon || "assets/kestrel_bay.jpg",
      cast: [],
      synopsis: `Načítané z Xtream servera ${prov.displayName}.`
    }));
    state.movies = [...mappedVod, ...state.movies];
  }
}

async function enrichViaTMDB(item) {
  try {
    const type = item.kind === "series" ? "tv" : "movie";
    const searchUrl = `https://api.themoviedb.org/3/search/${type}?api_key=${encodeURIComponent(state.tmdbApiKey)}&language=sk-SK&query=${encodeURIComponent(item.title)}`;
    const searchRes = await fetch(searchUrl).then(r => r.json());
    const hit = searchRes?.results?.[0];
    if (!hit) return item;
    if (hit.overview) item.synopsis = hit.overview;
    if (hit.backdrop_path) item.art = `https://image.tmdb.org/t/p/original${hit.backdrop_path}`;
    if (hit.vote_average) item.rating = hit.vote_average;
  } catch (_) {}
  return item;
}

// PROFILE SWITCHER, SEARCH & PARENTAL PIN MODALS
function openProfileModal() {
  const modalRoot = document.getElementById("modalRoot");
  modalRoot.innerHTML = `
    <div class="modal-backdrop" id="closeModalBackdrop">
      <div class="modal-card" style="max-width:560px;text-align:center;" onclick="event.stopPropagation()">
        <h2 style="font-size:30px;font-weight:800;margin-bottom:28px;">Kto pozerá myiptv.?</h2>
        <div style="display:flex;justify-content:center;gap:32px;">
          ${state.profiles.map(p => `
            <button class="btn-glass-pill" style="flex-direction:column;padding:24px 32px;border-radius:24px;border-color:${p.id === state.activeProfileID ? "#7c5cff" : "rgba(255,255,255,0.14)"};" data-switch-prof="${p.id}">
              <div style="width:76px;height:76px;border-radius:50%;background:rgba(124,92,255,0.3);display:grid;place-items:center;font-size:30px;font-weight:800;margin-bottom:8px;">
                ${p.initial}
              </div>
              <div style="font-size:17px;font-weight:700;">${escapeHtml(p.name)}</div>
              <div style="font-size:12px;color:rgba(255,255,255,0.55);">${p.kids ? "Detský filter" : "Hlavný profil"}</div>
            </button>
          `).join("")}
        </div>
      </div>
    </div>
  `;
  document.getElementById("closeModalBackdrop").onclick = closeModal;
  modalRoot.querySelectorAll("[data-switch-prof]").forEach(btn => {
    btn.onclick = () => {
      state.activeProfileID = btn.dataset.switchProf;
      state.unlockedAdult = false;
      closeModal();
      renderApp();
    };
  });
}

function openSearchModal() {
  const modalRoot = document.getElementById("modalRoot");
  modalRoot.innerHTML = `
    <div class="modal-backdrop" id="closeModalBackdrop">
      <div class="modal-card" onclick="event.stopPropagation()">
        <input class="tv-input" id="globalSearchInput" placeholder="Hľadať film, seriál, TV kanál alebo žáner (napr. Saltmere, Sport, Markíza)…" autofocus />
        <div class="poster-grid" id="searchResultsGrid" style="margin-top:24px;"></div>
      </div>
    </div>
  `;
  document.getElementById("closeModalBackdrop").onclick = closeModal;
  const input = document.getElementById("globalSearchInput");
  const grid = document.getElementById("searchResultsGrid");

  const updateResults = () => {
    const q = input.value.trim().toLowerCase();
    const pool = [...state.movies, ...state.series, ...state.liveChannels].filter(x => !x.lockedCategory || state.unlockedAdult);
    const hits = pool.filter(x => !q || x.title.toLowerCase().includes(q) || (x.genres || []).join(" ").toLowerCase().includes(q));
    grid.innerHTML = hits.slice(0, 12).map(x => renderPosterCardHTML(x)).join("");
    grid.querySelectorAll("[data-detail-id]").forEach(c => {
      c.onclick = () => {
        const item = findMediaByID(c.dataset.detailId);
        closeModal();
        if (item.kind === "live") launchPlayer(item);
        else openDetailModal(item);
      };
    });
  };
  input.oninput = updateResults;
  updateResults();
  setTimeout(() => input.focus(), 40);
}

function openParentalPINModal() {
  const modalRoot = document.getElementById("modalRoot");
  modalRoot.innerHTML = `
    <div class="modal-backdrop" id="closeModalBackdrop">
      <div class="modal-card" style="max-width:440px;text-align:center;" onclick="event.stopPropagation()">
        <h2 style="font-size:26px;font-weight:800;margin-bottom:10px;">Rodičovský zámok</h2>
        <p style="color:rgba(255,255,255,0.68);font-size:14px;margin-bottom:18px;">Zadajte 4-miestny PIN profilu (predvolený PIN: <strong>1234</strong>)</p>
        <input class="tv-input" id="pinInputField" type="password" maxlength="4" style="text-align:center;font-size:24px;letter-spacing:10px;" placeholder="••••" />
        <div id="pinErr" style="color:#f87171;font-size:13px;min-height:20px;margin-top:8px;"></div>
        <div style="display:flex;justify-content:center;gap:12px;margin-top:12px;">
          <button class="btn-play-primary" id="verifyPinBtn">Odomknúť</button>
          <button class="btn-glass-pill" id="cancelPinBtn">Zrušiť</button>
        </div>
      </div>
    </div>
  `;
  document.getElementById("closeModalBackdrop").onclick = closeModal;
  document.getElementById("cancelPinBtn").onclick = closeModal;
  const pinInput = document.getElementById("pinInputField");
  document.getElementById("verifyPinBtn").onclick = () => {
    if (pinInput.value === state.parentalPIN) {
      state.unlockedAdult = true;
      closeModal();
      renderApp();
    } else {
      document.getElementById("pinErr").textContent = "Nesprávny PIN kód.";
      pinInput.value = "";
    }
  };
  setTimeout(() => pinInput.focus(), 40);
}

function closeModal() {
  document.getElementById("modalRoot").innerHTML = "";
}

function toggleWatchlist(id) {
  if (state.watchlist.has(id)) state.watchlist.delete(id);
  else state.watchlist.add(id);
  saveState();
}

function escapeHtml(str) {
  return String(str ?? "")
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;");
}

// Topbar & Apple TV Siri Remote Spatial Keyboard Navigation
document.querySelectorAll(".nav-tab").forEach(btn => {
  btn.addEventListener("click", () => {
    state.activeTab = btn.dataset.tab;
    state.selectedCategory = "All";
    renderApp();
  });
});

document.getElementById("brandHomeBtn").onclick = () => {
  state.activeTab = "Home";
  renderApp();
};
document.getElementById("openSettingsBtn").onclick = openSettingsModal;
document.getElementById("openSearchBtn").onclick = openSearchModal;
document.getElementById("profileBtn").onclick = openProfileModal;

window.addEventListener("keydown", (e) => {
  if (e.target && (e.target.tagName === "INPUT" || e.target.tagName === "TEXTAREA")) {
    if (e.key === "Escape") closeModal();
    return;
  }

  if (e.key === "Escape") {
    if (document.getElementById("playerRoot").innerHTML) {
      cleanupVideoEngines();
      document.getElementById("playerRoot").innerHTML = "";
      return;
    }
    if (document.getElementById("modalRoot").innerHTML) {
      closeModal();
      return;
    }
  }

  // Number shortcuts 1-6 for tabs
  const tabs = ["Home", "Live TV", "Movies", "Series", "Sports", "Library"];
  if (e.key >= "1" && e.key <= "6" && !document.getElementById("modalRoot").innerHTML) {
    state.activeTab = tabs[Number(e.key) - 1];
    renderApp();
    return;
  }

  // Spatial directional focus movement
  if (["ArrowRight", "ArrowLeft", "ArrowDown", "ArrowUp"].includes(e.key)) {
    const focusables = Array.from(document.querySelectorAll("button:not([disabled]), .focusable"));
    if (!focusables.length) return;
    const active = document.activeElement;
    if (!active || !focusables.includes(active)) {
      e.preventDefault();
      focusables[0].focus();
      return;
    }

    const r1 = active.getBoundingClientRect();
    const cx1 = r1.left + r1.width / 2;
    const cy1 = r1.top + r1.height / 2;

    let best = null;
    let bestScore = Infinity;

    for (const cand of focusables) {
      if (cand === active) continue;
      const r2 = cand.getBoundingClientRect();
      if (r2.width === 0 || r2.height === 0) continue;
      const cx2 = r2.left + r2.width / 2;
      const cy2 = r2.top + r2.height / 2;
      const dx = cx2 - cx1;
      const dy = cy2 - cy1;

      if (e.key === "ArrowRight" && dx <= 8) continue;
      if (e.key === "ArrowLeft" && dx >= -8) continue;
      if (e.key === "ArrowDown" && dy <= 8) continue;
      if (e.key === "ArrowUp" && dy >= -8) continue;

      const primary = (e.key === "ArrowLeft" || e.key === "ArrowRight") ? Math.abs(dx) : Math.abs(dy);
      const ortho = (e.key === "ArrowLeft" || e.key === "ArrowRight") ? Math.abs(dy) : Math.abs(dx);
      const score = primary + ortho * 2.6;
      if (score < bestScore) {
        bestScore = score;
        best = cand;
      }
    }

    if (best) {
      e.preventDefault();
      best.focus();
      best.scrollIntoView({ behavior: "smooth", block: "nearest" });
    }
  }
});

// Initial Mount
renderApp();
