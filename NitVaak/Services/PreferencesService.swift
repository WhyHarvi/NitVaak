import Foundation
import WidgetKit

@MainActor
final class PreferencesService: ObservableObject {
    @Published var frequency: RotationFrequency { didSet { saveAndReload() } }
    @Published var displayLanguage: DisplayLanguage { didSet { saveAndReload() } }
    @Published var contentMode: ContentMode { didSet { saveAndReload() } }
    @Published var colorTheme: WidgetColorTheme { didSet { saveAndReload() } }
    @Published var fontOption: GurbaniFontOption { didSet { saveAndReload() } }
    @Published var frameStyle: WidgetFrameStyle { didSet { saveAndReload() } }

    private let storage: SharedStorage

    init(storage: SharedStorage = .shared) {
        self.storage = storage
        frequency = storage.rotationFrequency
        displayLanguage = storage.displayLanguage
        contentMode = storage.contentMode
        colorTheme = storage.colorTheme
        fontOption = storage.fontOption
        frameStyle = storage.frameStyle
    }

    var preferences: WidgetPreferences {
        WidgetPreferences(
            rotationFrequency: frequency,
            displayLanguage: displayLanguage,
            contentMode: contentMode,
            colorTheme: colorTheme,
            fontOption: fontOption,
            frameStyle: frameStyle
        )
    }

    private func saveAndReload() {
        storage.rotationFrequency = frequency
        storage.displayLanguage = displayLanguage
        storage.contentMode = contentMode
        storage.colorTheme = colorTheme
        storage.fontOption = fontOption
        storage.frameStyle = frameStyle
        WidgetCenter.shared.reloadTimelines(ofKind: SharedConstants.widgetKind)
        WidgetCenter.shared.reloadTimelines(ofKind: SharedConstants.hukamnamaWidgetKind)
        WidgetCenter.shared.reloadTimelines(ofKind: SharedConstants.translatedVerseWidgetKind)
    }
}
