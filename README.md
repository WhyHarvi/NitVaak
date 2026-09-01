# NitVaak

NitVaak (ਨਿਤ ਵਾਕ) is a local-first iOS app for reading verified Gurbani and keeping selected text visible through Home Screen and Lock Screen widgets.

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
3. Register and enable `group.com.harvi.NitVaak` for both App IDs in the Apple Developer portal, then select it in both targets.
4. If you change the bundle IDs, update them and the App Group in `project.yml` and `Shared/SharedConstants.swift`, then regenerate.

The entitlements are already declared in `project.yml`, but Apple signing must authorize the group before preferences can be shared on a signed device.

## Test the widget

1. Generate and open the project.
2. Choose an iPhone simulator and run the **NitVaak** scheme once.
3. Return to the Home Screen, long-press, choose **Edit → Add Widget**, and search for NitVaak.
4. Add a small or medium Home Screen widget, or customize the Lock Screen to add the inline or rectangular widget.
5. Long-press an added widget and choose **Edit Widget** to override its rotation frequency.

WidgetKit controls the exact refresh time. NitVaak provides deterministic future timeline entries at hourly, three-hour, or daily boundaries.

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

The main app queries small prepared result sets through `GurbaniDatabase` and `GurbaniRepository`. The widget does **not** contain or query the full database. After launch, the app resolves upcoming Shabads and atomically writes small `WidgetTimelinePayload` values to the App Group. If the cache or App Group is unavailable, the widget shows an instruction to open NitVaak and never substitutes fabricated Gurbani.

## Hukamnama Architecture

General NitVaak rotation and the real daily Sri Harmandir Sahib Hukamnama are separate systems:

```text
Shabad OS corpus → GurbaniRepository → deterministic NitVaak rotation
Hukamnama metadata → HukamnamaRepository → HukamnamaService → exact corpus reference
```

`hukamnama-records.json` is intentionally empty until verified records are available. A Hukamnama record contains stable Shabad/line references, not manually copied Gurbani. `HukamnamaService` rejects missing references, mismatched boundary lines, unresolved Shabads, and development records. The app does not scrape SGPC, and the widget performs no network requests.

Future official, bundled, or server-synchronized metadata can replace the repository implementation without changing Gurbani corpus access or UI models.

## Tests

The `NitVaakTests` target covers deterministic rotation boundaries, the real 4.8.7 schema mapping using a small structural fixture, Shabad line ordering, strict Hukamnama resolution failures, and widget-cache encoding/order/fallback behavior. The fixture is explicitly development-only and is excluded from production targets.

## Project layout

- `NitVaak/Data/` — read-only SQLite wrapper, repositories, and corpus source metadata
- `NitVaak/` — app entry point, views, domain models, and services
- `NitVaakWidget/` — cache-only WidgetKit configuration, timeline provider, and widget views
- `Shared/` — App Group storage, widget cache models, constants, and deterministic scheduling
- `NitVaakTests/` — structural SQLite fixture and data-layer tests
- `project.yml` — all project and target configuration
