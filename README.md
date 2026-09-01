# NitVaak

NitVaak (ਨਿਤ ਵਾਕ) is a local-first iOS app for reading Gurbani and keeping selected text visible through Home Screen and Lock Screen widgets. This repository is the initial SwiftUI and WidgetKit MVP foundation.

> The included JSON contains development placeholders, not verified Gurbani. Replace it with content from a verified source before any release.

## Stack

- Swift
- SwiftUI
- WidgetKit
- App Intents
- SwiftData
- XcodeGen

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

## Project layout

- `NitVaak/` — app entry point, views, models, services, and bundled data
- `NitVaakWidget/` — WidgetKit configuration, timeline provider, and widget views
- `Shared/` — app-group storage, constants, and deterministic rotation scheduling
- `project.yml` — all project and target configuration

