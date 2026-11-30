# myiptv. — Moderný Xtream Codes IPTV prehrávač pre Apple TV (tvOS 17+) + Windows Web TV Preview

Kompletný projekt moderného Apple TV prehrávača inšpirovaného prémiovým rozhraním **myiptv.** (plnoformátový Hero banner, riadok *Continue watching* s fialovým indikátorom priebehu, sekcia *New at your providers*, kategória pill filtrov a pravá vertikálna lišta rýchleho skoku *A–Z*).

---

## Štruktúra projektu

- **`tvos-app/`** — Natívna **Swift 5.10 + SwiftUI (tvOS 17+)** aplikácia pre Apple TV:
  - `project.yml` & `Package.swift` — Konfigurácia pre **XcodeGen** a Swift Package Manager so závislosťou na **KSPlayer**.
  - `MyIPTV/Services/XtreamClient.swift` — Plnohodnotný asynchrónny Xtream Codes klient (`player_api.php`, Live TV `.ts` / `.m3u8`, VOD filmy, seriály, JSON EPG a TV Archív / Timeshift URL).
  - `MyIPTV/Services/TMDBClient.swift` — Automatické obohacovanie titulov o 4K pozadia, hodnotenia, hercov, trailery a slovenské popisy cez TMDB API.
  - `MyIPTV/Player/UnifiedVideoPlayerView.swift` — Hybridný video engine: **KSPlayer (FFmpeg + VideoToolbox HW akcelerácia)** pre surové `.ts`, `.mkv`, AC3/DTS streamy + automatický fallback na natívny **Apple AVKit / AVPlayer** (HLS / Dolby Vision), rýchly prepínač kanálov a spustenie programu od začiatku.
  - `MyIPTV/Views/` — Všetky tvOS obrazovky s natívnym `@FocusState` fialovým podsvietením pre Siri Remote (`HomeScreenView`, `CatalogBrowseView`, `EPGTimelineView`, `ModalsAndSettings`).
- **`web-preview/`** — Interaktívny **Web TV prototyp pre Windows**:
  - Okamžite spustiteľný na Windows s podporou reálnych Xtream streamov cez **`mpegts.js`** (`.ts`) a **`hls.js`** (`.m3u8`), ovládaním šípkami klávesnice ako cez Siri Remote, EPG časovou osou, rodičovským PIN zámkom (`1234`) a prepínaním profilov (`S` / `Deti`).
- **`Start-WebPreview.bat` / `Start-WebPreview.ps1`** — Jednoklikový lokálny server na Windows so zabudovaným `/xtream-proxy` CORS premostením pre pripojenie reálnych Xtream Codes serverov priamo z prehliadača.
- **`.github/workflows/build-tvos.yml`** — Pripravená GitHub Actions pipeline pre automatické skompilovanie tvOS aplikácie na `macos-14` runneri v cloude (bez potreby vlastného Macu).

---

## 1. Ako okamžite spustiť náhľad na Windows

1. Dvojklikom spustite súbor **`Start-WebPreview.bat`** (alebo otvorte priamo `web-preview/index.html`).
2. V prehliadači sa otvorí `http://localhost:8765/`.
3. **Ovládanie ako na Apple TV:**
   - **Šípky `↑ ↓ ← →`** — Pohyb fokusu medzi kartami (s dynamickou zmenou rozostreného kino pozadia).
   - **`Enter` / Kliknutie** — Spustenie prehrávania alebo otvorenie detailu.
   - **`Esc`** — Návrat späť / zatvorenie prehrávača (s automatickým uložením pozície do *Continue watching*).
   - **Klávesy `1` až `6`** — Rýchle prepínanie sekcií (`Home`, `Live TV`, `Movies`, `Series`, `Sports`, `Library`).
   - **Ikona `⚙️` vpravo hore** — Pridanie vlastného Xtream Codes účtu (`Server URL`, `Username`, `Password`) a voliteľného `TMDB API Key`.
   - **Rodičovský zámok (`18+ Locked`)** — Predvolený PIN kód je **`1234`**.

---

## 2. Ako skompilovať natívnu aplikáciu pre Apple TV (macOS / Xcode alebo GitHub Actions)

### Na počítači Mac:
```bash
cd tvos-app
brew install xcodegen
xcodegen generate
open MyIPTV.xcodeproj
```
V Xcode vyberte cieľ **Apple TV 4K** (alebo vlastnú Apple TV v rovnakej sieti cez *Devices and Simulators*) a stlačte **`Cmd + R`**.

### Bez Macu (cez GitHub Actions z Windows):
Nahrajte priečinok projektu do súkromného GitHub repozitára — pripravený workflow `.github/workflows/build-tvos.yml` automaticky nainštaluje `xcodegen`, vygeneruje `MyIPTV.xcodeproj` a zostaví tvOS build na macOS runneri.
