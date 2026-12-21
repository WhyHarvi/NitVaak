import SwiftUI
import XCTest
@testable import NitVaak

final class WidgetDesignTests: XCTestCase {
    private func makeStorage() -> (SharedStorage, UserDefaults?) {
        let suiteName = "WidgetDesignTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)
        addTeardownBlock { defaults?.removePersistentDomain(forName: suiteName) }
        return (SharedStorage(suiteName: suiteName), defaults)
    }

    func testDesignDefaultsToStandard() {
        let (storage, _) = makeStorage()
        XCTAssertEqual(storage.widgetDesign, .standard)
    }

    func testDesignRoundTripsThroughSharedStorage() {
        let (storage, _) = makeStorage()
        let design = WidgetDesignPreset.neela.design

        storage.widgetDesign = design

        XCTAssertEqual(storage.widgetDesign, design)
    }

    func testLegacyThemeKeysMigrateIntoDesign() {
        let (storage, defaults) = makeStorage()
        defaults?.set("midnight", forKey: "widgetColorTheme")
        defaults?.set("balooPaaji2", forKey: "gurbaniFontOption")
        defaults?.set("illuminated", forKey: "widgetFrameStyle")

        XCTAssertEqual(
            storage.widgetDesign,
            WidgetDesign(colorTheme: .midnight, fontOption: .balooPaaji2, frameStyle: .illuminated)
        )
    }

    func testUnknownOrMissingFieldsFallBackToStandard() throws {
        let json = #"{"colorTheme":"aurora","fontOption":"tiroGurmukhi","alignment":"leading"}"#
        let design = try JSONDecoder().decode(WidgetDesign.self, from: Data(json.utf8))

        XCTAssertEqual(design.colorTheme, .classic, "an unknown theme should fall back, not fail decoding")
        XCTAssertEqual(design.fontOption, .tiro)
        XCTAssertEqual(design.frameStyle, .plain)
        XCTAssertEqual(design.alignment, .leading)
        XCTAssertTrue(design.showsSymbol)
        XCTAssertFalse(design.showsReference)
    }

    #if !PURCHASES_ENABLED
    /// While purchases are off, nothing may be locked or quietly swapped for
    /// Classic — in Studio, or by a widget reading the shared settings.
    func testEveryDesignIsFreeAndRendersInFull() {
        let (storage, _) = makeStorage()
        storage.isPremium = false

        XCTAssertFalse(WidgetColorTheme.allCases.contains(where: \.isPremium))
        XCTAssertFalse(GurbaniFontOption.allCases.contains(where: \.isPremium))
        XCTAssertFalse(WidgetFrameStyle.allCases.contains(where: \.isPremium))
        for preset in WidgetDesignPreset.allCases {
            storage.widgetDesign = preset.design
            XCTAssertEqual(storage.effectiveWidgetDesign, preset.design)
            XCTAssertEqual(WidgetDesignChoice(rawValue: preset.rawValue)?.resolved(using: storage), preset.design)
        }
    }
    #endif

    #if PURCHASES_ENABLED
    func testWithoutPremiumOnlyPremiumPartsFallBack() {
        let design = WidgetDesign(
            colorTheme: .darbar,
            fontOption: .notoSerif,
            frameStyle: .manuscript,
            alignment: .leading,
            showsSymbol: false,
            showsReference: true
        )

        XCTAssertEqual(design.available(isPremium: true), design)
        XCTAssertEqual(
            design.available(isPremium: false),
            WidgetDesign(
                colorTheme: .classic,
                fontOption: .notoSerif,
                frameStyle: .plain,
                alignment: .leading,
                showsSymbol: false,
                showsReference: true
            )
        )
    }

    func testEffectiveDesignHonorsCachedEntitlement() {
        let (storage, _) = makeStorage()
        storage.widgetDesign = WidgetDesignPreset.darbar.design

        storage.isPremium = false
        XCTAssertFalse(storage.effectiveWidgetDesign.requiresPremium)

        storage.isPremium = true
        XCTAssertEqual(storage.effectiveWidgetDesign, WidgetDesignPreset.darbar.design)
    }
    #endif

    func testFreePresetsNeedNoPremium() {
        XCTAssertFalse(WidgetDesignPreset.classic.isPremium)
        XCTAssertFalse(WidgetDesignPreset.paper.isPremium)
        XCTAssertFalse(WidgetDesignPreset.quiet.isPremium)
        XCTAssertEqual(WidgetDesignPreset.classic.design, .standard)
    }

    func testPresetsAreDistinctSoMatchingIsUnambiguous() {
        let designs = WidgetDesignPreset.allCases.map(\.design)
        XCTAssertEqual(Set(designs).count, designs.count)
        for preset in WidgetDesignPreset.allCases {
            XCTAssertEqual(WidgetDesignPreset.matching(preset.design), preset)
        }
        var tweaked = WidgetDesignPreset.darbar.design
        tweaked.alignment = .leading
        XCTAssertNil(WidgetDesignPreset.matching(tweaked))
    }

    func testEveryPresetCanBeChosenPerWidget() {
        for preset in WidgetDesignPreset.allCases {
            XCTAssertEqual(WidgetDesignChoice(rawValue: preset.rawValue)?.preset, preset)
        }
        XCTAssertNil(WidgetDesignChoice.studio.preset)
        XCTAssertEqual(WidgetDesignChoice.allCases.count, WidgetDesignPreset.allCases.count + 1)
    }

    func testWidgetDesignChoiceResolution() {
        let (storage, _) = makeStorage()
        storage.widgetDesign = WidgetDesignPreset.paper.design
        storage.isPremium = false

        XCTAssertEqual(WidgetDesignChoice.studio.resolved(using: storage), WidgetDesignPreset.paper.design)
        XCTAssertEqual(WidgetDesignChoice.quiet.resolved(using: storage), WidgetDesignPreset.quiet.design)
        #if PURCHASES_ENABLED
        XCTAssertFalse(
            WidgetDesignChoice.midnight.resolved(using: storage).requiresPremium,
            "a premium preset pinned to one widget must not render without the entitlement"
        )

        storage.isPremium = true
        XCTAssertEqual(WidgetDesignChoice.midnight.resolved(using: storage), WidgetDesignPreset.midnight.design)
        #endif
    }
}

/// Renders every preset at every Home Screen size through the same views the
/// widget extension uses. Set TEST_RUNNER_WIDGET_SNAPSHOT_DIR when running
/// xcodebuild to also write the PNGs out for visual review.
@MainActor
final class WidgetDesignRenderingTests: XCTestCase {
    func testEveryPresetRendersAtEverySize() throws {
        let outputDirectory = ProcessInfo.processInfo.environment["WIDGET_SNAPSHOT_DIR"]
            .map { URL(fileURLWithPath: $0, isDirectory: true) }
        if let outputDirectory {
            try FileManager.default.createDirectory(at: outputDirectory, withIntermediateDirectories: true)
        }
        let samples = WidgetPreviewSamples.load(date: .now, frequency: .daily, language: .gurmukhiEnglish)
        let families: [(WidgetPreviewFamily, WidgetFaceSize)] = [(.small, .small), (.medium, .medium), (.large, .large)]

        for scheme in [ColorScheme.light, .dark] {
            for preset in WidgetDesignPreset.allCases {
                for (family, size) in families {
                    let renderer = ImageRenderer(
                        content: WidgetPreviewTile(design: preset.design, size: size, content: samples[family])
                            .environment(\.colorScheme, scheme)
                    )
                    renderer.scale = 2
                    let image = try XCTUnwrap(renderer.uiImage, "\(preset) \(family) failed to render")
                    XCTAssertEqual(image.size, size.previewSize)

                    if let outputDirectory, let data = image.pngData() {
                        let name = "\(preset.rawValue)-\(family.rawValue)-\(scheme == .dark ? "dark" : "light").png"
                        try data.write(to: outputDirectory.appendingPathComponent(name))
                    }
                }
            }
        }
    }
}
