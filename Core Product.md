You are building a native iOS application called **NitVaak**.

The primary goal of NitVaak is to show Gurbani / Hukamnama Sahib text throughout the user's day, especially through **iOS Home Screen and Lock Screen widgets**.

Build the initial project architecture and MVP foundation.

## Core Product

NitVaak should allow users to:

- Read Gurbani text inside the main iOS application.
- Display Gurbani on the iPhone Home Screen using widgets.
- Display Gurbani on the iPhone Lock Screen using WidgetKit accessory widgets.
- Rotate Gurbani automatically based on a user-selected frequency.
- Initially support:
  - Hourly
  - Every 3 hours
  - Daily
- Allow users to choose what content appears.
- Support Gurmukhi Unicode properly.
- Later support Punjabi and English meanings.
- Save favorite verses.
- Work primarily offline.
- Require no account for the MVP.

The app should feel minimal, peaceful, premium, respectful, and native to iOS.

Do not over-engineer the first version.

---

# Technology Stack

Use:

- Swift
- SwiftUI
- WidgetKit
- App Intents
- App Groups
- UserDefaults initially for lightweight shared widget preferences
- SwiftData where structured local persistent storage is appropriate
- Local JSON for initial Gurbani content
- XcodeGen for generating the Xcode project
- iOS 17+ deployment target

Do NOT use:

- React Native
- Flutter
- Expo
- Node.js backend
- Supabase yet
- Firebase
- Any unnecessary backend infrastructure

The project should be developed primarily from VS Code.

Xcode will later be used for:

- simulator/device testing
- App Groups capability
- signing
- provisioning
- widget debugging
- App Store submission

---

# Development Workflow

The repository must contain a `project.yml` compatible with XcodeGen.

The desired workflow is:

VS Code
→ edit Swift files
→ run `xcodegen generate`
→ open generated `.xcodeproj`
→ build/test using Xcode

Do not manually depend on an existing `.xcodeproj`.

The project configuration must be reproducible from source.

---

# Project Name

App name:

NitVaak

Gurmukhi representation:

ਨਿਤ ਵਾਕ

Suggested bundle IDs:

Main app:
`com.harvi.NitVaak`

Widget:
`com.harvi.NitVaak.NitVaakWidget`

Use these for now but structure configuration so they are easy to change later.

---

# Desired Repository Structure

Create a clean structure similar to:

NitVaak/
├── project.yml
├── README.md
├── .gitignore
│
├── NitVaak/
│   ├── App/
│   │   └── NitVaakApp.swift
│   │
│   ├── Models/
│   │   ├── GurbaniVerse.swift
│   │   └── WidgetPreferences.swift
│   │
│   ├── Views/
│   │   ├── HomeView.swift
│   │   ├── VerseDetailView.swift
│   │   ├── FavoritesView.swift
│   │   └── SettingsView.swift
│   │
│   ├── Components/
│   │   ├── GurbaniCard.swift
│   │   └── FrequencyPicker.swift
│   │
│   ├── Services/
│   │   ├── GurbaniService.swift
│   │   └── PreferencesService.swift
│   │
│   └── Resources/
│       └── gurbani.json
│
├── NitVaakWidget/
│   ├── NitVaakWidgetBundle.swift
│   ├── NitVaakWidget.swift
│   ├── NitVaakTimelineProvider.swift
│   └── NitVaakWidgetView.swift
│
└── Shared/
    ├── SharedStorage.swift
    └── SharedConstants.swift

You may adjust this slightly if Swift/Xcode conventions require it, but preserve separation between:

- app code
- widget code
- shared code
- models
- data/services
- UI

---

# Gurbani Model

Create a reusable model approximately like:

```swift
struct GurbaniVerse: Codable, Identifiable, Hashable {
    let id: Int
    let gurmukhi: String
    let punjabiMeaning: String?
    let englishMeaning: String?
    let ang: Int?
    let source: String?
}
```

It should be easy to extend later with:

- raag
- author
- shabad ID
- full shabad
- transliteration
- tags/categories
- source metadata

Do not implement these extra fields unless needed now.

---

# Initial Data

Create a local `gurbani.json`.

For development only, include a few clearly marked sample entries.

Do not invent or claim religious text as verified Gurbani if accuracy is uncertain.

Use obvious development placeholders where needed and add a comment/documentation explaining that production Gurbani content must come from a verified source before release.

The architecture must support replacing the sample JSON later without changing application logic.

---

# GurbaniService

Create a `GurbaniService` responsible for:

- loading JSON from the app bundle
- decoding `[GurbaniVerse]`
- exposing verses to the application
- retrieving a verse by ID
- selecting a deterministic verse for a given date/time
- supporting hourly and daily rotation

Avoid putting data-loading logic directly inside SwiftUI views.

---

# Rotation Logic

Implement deterministic rotation.

The same scheduled period should always return the same verse.

For example:

Daily:
- Calculate a deterministic index based on calendar day.

Hourly:
- Calculate a deterministic index based on date + hour.

Every 3 hours:
- Divide the day into 3-hour blocks.

Do not rely on purely random selection every time the widget renders.

A widget refreshing twice during the same hour must display the same verse.

Design the rotation service so additional frequencies can be added later.

---

# Preferences

Create a model for preferences.

Initial options:

Content mode:
- Gurbani verses
- Favorites

Language/display:
- Gurmukhi only
- Gurmukhi + Punjabi
- Gurmukhi + English

Frequency:
- Hourly
- Every 3 hours
- Daily

Create appropriate Swift enums rather than passing raw strings everywhere.

Store lightweight preferences using shared `UserDefaults`.

Prepare shared storage using an App Group identifier such as:

`group.com.harvi.NitVaak.shared`

Keep this identifier in one shared constant.

If the App Group cannot fully function before configuring Xcode signing/capabilities, still implement the correct code structure and document the required Xcode step.

Do not introduce fake workarounds.

---

# Main App

Create a functional SwiftUI app.

Initial navigation should have:

1. Home
2. Favorites
3. Settings

Use either `TabView` or another strongly native iOS structure.

## Home

The Home screen should show:

- ੴ
- NitVaak branding
- Current Gurbani card
- Gurmukhi text
- optional Ang/source metadata
- favorite button
- subtle indication of when the text changes next

Do not make the UI cluttered.

## Favorites

Allow the user to:

- view saved verses
- remove a saved favorite
- tap one to view details

Use SwiftData for favorites if practical.

If SwiftData adds unnecessary complexity at this initial stage, isolate favorites behind a service so persistence can be upgraded cleanly.

## Settings

Allow selection of:

- rotation frequency
- language/display preference
- preferred content type

Changes should update shared widget preferences.

When settings affecting widgets change, request WidgetKit timeline reload appropriately.

---

# Widget Requirements

Create an iOS WidgetKit extension.

Support Home Screen widget families:

- `.systemSmall`
- `.systemMedium`
- optionally `.systemLarge` if it produces a good design

Support Lock Screen accessory families where appropriate:

- `.accessoryRectangular`
- `.accessoryInline`
- `.accessoryCircular` only if it makes sense

Do not force long Gurbani text into a circular widget.

The widget must:

- read shared user preferences
- obtain the correct verse for the timeline date
- render Gurmukhi correctly
- have graceful truncation
- avoid overcrowding
- look polished in light and dark appearances

---

# Widget Timeline

Use WidgetKit timeline scheduling correctly.

Do NOT attempt to wake the main app every hour.

Generate future timeline entries.

Example for hourly mode:

5 PM → verse A
6 PM → verse B
7 PM → verse C
8 PM → verse D

Generate enough upcoming entries for WidgetKit to schedule predictable transitions.

For daily mode, create appropriate daily entries.

For 3-hour mode, create entries at each 3-hour boundary.

WidgetKit ultimately controls refresh behavior, so do not build code that assumes exact background execution.

Keep timeline generation clean and testable.

---

# Widget Configuration

Prepare for user-configurable widgets using:

- App Intents
- `AppIntentConfiguration`
- `AppIntentTimelineProvider`

Users should eventually be able to have multiple widgets such as:

Widget 1:
Daily Gurbani

Widget 2:
Hourly Gurbani

Widget 3:
Favorites

If implementing full AppIntent configuration adds significant complexity to the first build, create the correct foundation and implement at least frequency configuration.

Do not create deprecated IntentDefinition-based architecture.

---

# Design Direction

Visual direction:

- native iOS
- minimal
- spacious
- peaceful
- respectful
- premium
- typography-driven

Avoid:

- loud gradients
- excessive cards
- dashboard-style UI
- gamification
- flashy animation
- generic SaaS appearance

Gurbani must remain the visual focus.

Use system typography initially unless a custom font is genuinely required.

Support Dynamic Type where reasonably possible.

Support Dark Mode.

Respect safe areas.

---

# Accessibility

Include sensible accessibility labels.

The Gurbani text must remain readable at different system text sizes.

Avoid very low contrast.

Buttons should have appropriate tap targets.

---

# App Group

Create shared configuration around:

`group.com.harvi.NitVaak.shared`

The main app and widget will eventually share:

- selected frequency
- selected language
- selected content mode
- possibly selected/favorite verse IDs

Implement a `SharedStorage` abstraction instead of calling shared UserDefaults throughout the entire codebase.

---

# project.yml

Create a valid XcodeGen `project.yml`.

Requirements:

- project name NitVaak
- iOS 17+
- NitVaak application target
- NitVaakWidget extension target
- shared Swift sources where appropriate
- generated Info.plist where reasonable
- correct bundle IDs
- widget extension embedded correctly into main app
- Swift version appropriate for modern Xcode

Be careful about the dependency direction.

The main application should embed the widget extension.

Do not configure the widget as depending on the main application executable.

Verify the XcodeGen structure before finalizing it.

---

# Git

Create a sensible `.gitignore` for:

- Xcode
- macOS
- generated build output
- DerivedData
- user-specific Xcode files

Do not ignore source-controlled project configuration such as `project.yml`.

The generated `.xcodeproj` may be ignored because XcodeGen is the source of truth, unless there is a strong reason to retain it.

Document this choice.

---

# README

Create a useful README containing:

## NitVaak

Short description.

## Stack

- Swift
- SwiftUI
- WidgetKit
- App Intents
- SwiftData
- XcodeGen

## Requirements

- macOS
- Xcode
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

## Open project

```bash
open NitVaak.xcodeproj
```

## Xcode configuration still required

Clearly explain that before widgets can fully share data, the developer must configure:

- Team
- signing
- App Groups capability
- `group.com.harvi.NitVaak.shared`
- both the NitVaak app and NitVaakWidget target

Also explain how to test the widget in an iPhone simulator.

---

# Backend

Do not add a backend.

The MVP should work completely locally.

However, structure the data layer so a future remote provider could be introduced.

Possible future architecture:

Supabase/API
→ fetch/update Gurbani content
→ local cache
→ App Group shared data
→ WidgetKit

The widget should never depend on making a network request every time it refreshes.

---

# Future Features — DO NOT build now

Keep the architecture extensible for:

- verified daily Hukamnama Sahib
- Punjabi meanings
- English translations
- transliteration
- notifications
- CloudKit sync
- Supabase remote content
- user accounts
- multiple Gurbani collections
- configurable widget themes
- Siri/App Intents shortcuts
- subscriptions/donations if appropriate later

Do not implement these features during this task.

---

# Code Quality

Use:

- clear Swift naming
- small focused types
- dependency separation
- Swift concurrency only where useful
- no force unwraps unless unquestionably safe
- proper error handling for JSON decoding
- preview/sample data where useful

Avoid:

- huge SwiftUI files
- unnecessary protocols
- premature abstractions
- unnecessary third-party packages
- duplicated app/widget business logic

Shared rotation logic should genuinely be shared.

---

# Important Religious Content Rule

Do not fabricate Gurbani.

Development placeholder text must clearly be identified internally as sample/unverified.

The application architecture should make it easy to import a verified Gurbani dataset later.

Accuracy of Gurbani text is more important than filling the demo with lots of content.

---

# Execution

Do not just explain how to build the project.

Actually create all required files in the repository.

After implementation:

1. Inspect the complete folder structure.
2. Validate `project.yml`.
3. If XcodeGen is installed, run:

```bash
xcodegen generate
```

4. Fix generation errors if any.
5. If Xcode command-line tooling is available, perform whatever non-destructive build/config validation is possible.
6. Review for invalid widget target dependencies or Info.plist problems.
7. Do not remove working code simply to silence build errors.
8. Report anything that still requires manual Xcode configuration.

At completion, provide a concise summary containing:

- files created
- architecture
- commands to run
- manual Xcode steps remaining
- known limitations

The immediate milestone is:

**A clean, reproducible NitVaak SwiftUI + WidgetKit project that can be coded primarily in VS Code, generated through XcodeGen, opened in Xcode, and evolved into a Home Screen + Lock Screen Gurbani widget application.**