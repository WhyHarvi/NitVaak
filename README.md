<p align="center">
  <img src="logo.png" width="140" alt="NitVaak logo">
</p>

<h1 align="center">NitVaak</h1>
<p align="center"><em>ਨਿਤ ਵਾਕ — a quiet word for today</em></p>

<p align="center">
  <img alt="Platform" src="https://img.shields.io/badge/platform-iOS%2017%2B-black?logo=apple&logoColor=white">
  <img alt="Swift" src="https://img.shields.io/badge/Swift-5.9-F05138?logo=swift&logoColor=white">
  <img alt="Release" src="https://img.shields.io/github/v/release/WhyHarvi/NitVaak?display_name=tag&sort=semver">
  <img alt="License" src="https://img.shields.io/badge/license-All%20rights%20reserved-lightgrey">
</p>

NitVaak is a local-first iOS app for reading verified Gurbani and keeping selected text visible throughout the day through Home Screen and Lock Screen widgets. It rotates Shabad OS scripture on a schedule you choose, and separately verifies and displays the real daily Hukamnama from Sri Harmandir Sahib.

## Screenshots

<p align="center">
  <img src="Screenshots/home-light.png" width="260" alt="Home screen, light mode">
  <img src="Screenshots/home-dark.png" width="260" alt="Home screen, dark mode">
</p>

## Features

- **Daily Hukamnama** — the verified Hukamnama Sahib from Sri Harmandir Sahib, fingerprint-matched against the pinned Shabad OS corpus, with SGPC's Punjabi explanation and English translation.
- **Rotating Gurbani** — a deterministic rotation of Shabad OS verses on an hourly, three-hour, or daily schedule, plus a short-verse feed for quick reading.
- **Home Screen & Lock Screen widgets** — small, medium, and large Home Screen widgets, a compact Hukamnama widget, and inline/rectangular Lock Screen widgets, reading from a local App Group cache. The Hukamnama widgets also find each day's new Hukamnama without the app being opened.
- **Hukamnama on the Lock Screen** — the Hukamnama widget also comes in rectangular and inline Lock Screen sizes.
- **Daily reminder** — one local notification a day at a chosen time. Permission is requested only when it is switched on; no server or push token is involved.
- **Share as a picture** — the opening lines or the full Hukamnama in any design, rendered on the phone.
- **Hukamnama history** — browse previously verified daily Hukamnamas by month.
- **Favorites** — save verses for quick return, shared with the widgets.
- **Widget Studio** — a Widgets tab with a live preview and one-tap designs that restyle every widget at once: 10 color themes, 5 Gurmukhi typefaces, 5 frames, and layout options. Every design is free.
- **Widget guide** — an in-app guide to adding Home Screen and Lock Screen widgets, giving one widget its own look, and fixing common issues.
- **Offline-first** — the full Shabad OS corpus ships as a read-only, integrity-checked SQLite database; no account required.

## Stack

- Swift
- SwiftUI
- WidgetKit
- App Intents
- SwiftData
- XcodeGen
- SQLite3

## Requirements

- macOS
- Xcode 15 or newer
- Homebrew
- XcodeGen

## Install XcodeGen

```bash
brew install xcodegen
```

## Generate project

```bash
Scripts/setup-gurbani-database.sh
xcodegen generate
```

The generated `NitVaak.xcodeproj` is intentionally gitignored. `project.yml` is the reproducible source of truth.

## Open project

```bash
open NitVaak.xcodeproj
```

## Xcode configuration still required

1. Select a Development Team for both the **NitVaak** and **NitVaakWidget** targets.
2. In **Signing & Capabilities**, confirm the App Groups capability exists on both targets.
3. Register and enable `group.com.harvi.NitVaak.shared` for both App IDs in the Apple Developer portal, then select it in both targets.
4. If you change the bundle IDs, update them and the App Group in `project.yml` and `Shared/SharedConstants.swift`, then regenerate.

The entitlements are already declared in `project.yml`, but Apple signing must authorize the group before preferences can be shared on a signed device.

## Test the widget

1. Generate and open the project.
2. Choose an iPhone simulator and run the **NitVaak** scheme once.
3. Return to the Home Screen, long-press, choose **Edit → Add Widget**, and search for NitVaak.
4. Add a small or medium Home Screen widget, or customize the Lock Screen to add the inline or rectangular widget.
5. Open the **Widgets** tab and tap a design: every widget whose Design is **My Studio Design** (the default) restyles within seconds.
6. Long-press an added widget and choose **Edit Widget** to pin it to its own design or override its rotation frequency.

WidgetKit controls the exact refresh time. NitVaak provides deterministic future timeline entries at hourly, three-hour, or daily boundaries.

Deep links open the Studio directly: `nitvaak://widgets` and `nitvaak://widgets/guide`.

### Gurmukhi typefaces

Widgets and the app share the same views (`Shared/WidgetFaceViews.swift`), so Widget Studio's preview matches the widget. The bundled OFL fonts in `NitVaak/Resources/Fonts` have had their vertical metrics normalized so every typeface fits widgets with the same line rhythm; glyphs are unchanged. After adding or updating a font, list it in `UIAppFonts` for both targets in `project.yml` and re-run:

```bash
python3 -m pip install fonttools
Scripts/normalize-gurmukhi-font-metrics.py
```

## Gurbani Data

NitVaak is mapped to the official **Shabad OS Database 4.8.7** SQLite release. The database is opened with `SQLITE_OPEN_READONLY`; application code never updates it and never loads the full corpus into memory.

Install the pinned database:

```bash
Scripts/setup-gurbani-database.sh
xcodegen generate
```

The script downloads the official 4.8.7 `database.sqlite` release, verifies its pinned byte count and NitVaak-pinned SHA-256, runs SQLite's integrity check, validates the required tables, confirms the `Sri Guru Granth Sahib Ji` source, and installs it as `NitVaak/Data/Sources/gurbani.sqlite`. The upstream release did not publish a digest; NitVaak's recorded digest was calculated from the release asset downloaded over HTTPS.

The database binary is approximately 159 MB and is intentionally gitignored. [DatasetMetadata.json](NitVaak/Data/Sources/DatasetMetadata.json) records the pinned source, version, release date, size, digest, and URL. Review Shabad OS licensing before distribution: Gurbani is identified by the project with the Creative Commons Public Domain Mark, while supporting material can have separate attribution/share-alike terms.

### Schema contract

The repository uses the actual Shabad OS 4.8.7 schema:

- `shabads.id` — immutable three-character Shabad identifier
- `lines.id` — immutable four-character line identifier
- `lines.shabad_id` — Shabad relationship
- `lines.source_page` — Ang/page number
- `lines.order_id` — canonical line ordering
- `lines.gurmukhi` — Shabad OS legacy ASCII source text
- `shabads.order_id` — deterministic corpus ordering
- `sources.name_english` — restricts rotation to `Sri Guru Granth Sahib Ji`
- `sections.name_english` and `writers.name_english` — display metadata

Stable 4.8.7 stores its verified source in Shabad OS's legacy ASCII encoding. `ShabadOSGurmukhiConverter` is an exact Swift port of the official `gurmukhi-utils` 3.2.2 conversion rules. The repository retains the original source string and exposes converted Unicode to the UI; it does not perform spelling or punctuation correction.

The main app queries small prepared result sets through `GurbaniDatabase` and `GurbaniRepository`. After launch, the app resolves upcoming Shabads and atomically writes small `WidgetTimelinePayload` values to the App Group for the widgets. Only the Hukamnama widgets open the database (the app's own bundled copy, read-only), and only to resolve a new Hukamnama. If the cache or App Group is unavailable, the widget shows an instruction to open NitVaak and never substitutes fabricated Gurbani.

## Hukamnama Architecture

General NitVaak rotation and the real daily Sri Harmandir Sahib Hukamnama are separate systems:

```text
Shabad OS corpus → GurbaniRepository → deterministic NitVaak rotation
SGPC Daily Mukhwak → Cloudflare Worker + D1 → verified IDs + explanations
                                                    ↓
local Shabad OS corpus ← iOS validation/cache ← app + dedicated widget
```

The Worker in [Backend/HukamnamaWorker](Backend/HukamnamaWorker) polls SGPC's official WordPress API during the Amritsar morning. It extracts the first Gurbani paragraph and Ang, then requires one unique fingerprint match against an index generated from the same pinned Shabad OS 4.8.7 database bundled by the app. Its public JSON contains stable Shabad and line IDs plus SGPC's Punjabi explanation and English translation—not a copied Gurbani body. Failed, missing, or ambiguous matches are recorded but never published.

The iOS app checks the source, date, corpus version, Ang, Shabad ID, line boundaries, and line order before displaying the local Unicode Gurbani. The saved display-language setting selects Gurmukhi only, Gurmukhi with the Punjabi explanation, or Gurmukhi with the English translation. Only a verified same-day record is cached. The Hukamnama widgets read a separate App Group cache, ask the Worker for the day's record when that cache is out of date, follow the same language setting, and never display yesterday's Hukamnama as today's.

The project currently points `NITVAAK_HUKAMNAMA_BASE_URL` at the deployed NitVaak Worker. To use another Cloudflare account or a custom domain, replace that HTTPS origin in `project.yml` and regenerate the Xcode project. An empty value remains a safe offline-development state: the rotating NitVaak card works, while the daily section reports that the service is not configured.

## Tests

The `NitVaakTests` target covers deterministic rotation boundaries, the real 4.8.7 schema mapping using a small structural fixture, Shabad line ordering, remote metadata validation, same-day caching, strict Hukamnama resolution failures, and both widget caches. The Worker has separate parser and fingerprint tests. The fixture is explicitly development-only and is excluded from production targets.

## Project layout

- `NitVaak/Data/` — read-only SQLite wrapper, repositories, and corpus source metadata
- `NitVaak/` — app entry point, views, domain models, and services
- `NitVaakWidget/` — WidgetKit configuration, timeline provider, and widget views
- `Shared/` — App Group storage, widget cache models, constants, and deterministic scheduling
- `NitVaakTests/` — structural SQLite fixture and data-layer tests
- `project.yml` — all project and target configuration

## License

Copyright © Harvi Sidhu. All rights reserved. This source is shared for portfolio and reference purposes; see [Gurbani Data](#gurbani-data) for the separate licensing terms that apply to the Shabad OS corpus itself.
