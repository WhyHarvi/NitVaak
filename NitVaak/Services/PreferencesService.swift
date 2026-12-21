import Foundation
import WidgetKit

@MainActor
final class PreferencesService: ObservableObject {
    @Published var frequency: RotationFrequency { didSet { saveAndReload() } }
    @Published var displayLanguage: DisplayLanguage { didSet { saveAndReload() } }
    @Published var contentMode: ContentMode { didSet { saveAndReload() } }
    /// The app-wide widget design from Widget Studio. Setting it reloads every
    /// widget, so a single tap restyles all widgets that follow "My Studio Design".
    @Published var design: WidgetDesign {
        didSet {
            guard design != oldValue else { return }
            saveAndReload()
        }
    }

    private let storage: SharedStorage

    init(storage: SharedStorage = .shared) {
        self.storage = storage
        frequency = storage.rotationFrequency
        displayLanguage = storage.displayLanguage
        contentMode = storage.contentMode
        design = storage.widgetDesign
    }

    /// Gurbani typeface for in-app reading, shared with the widgets.
    var fontOption: GurbaniFontOption { design.fontOption }

    var preferences: WidgetPreferences {
        WidgetPreferences(
            rotationFrequency: frequency,
            displayLanguage: displayLanguage,
            contentMode: contentMode,
            design: design
        )
    }

    private func saveAndReload() {
        storage.rotationFrequency = frequency
        storage.displayLanguage = displayLanguage
        storage.contentMode = contentMode
        storage.widgetDesign = design
        WidgetCenter.shared.reloadTimelines(ofKind: SharedConstants.widgetKind)
        WidgetCenter.shared.reloadTimelines(ofKind: SharedConstants.hukamnamaWidgetKind)
        WidgetCenter.shared.reloadTimelines(ofKind: SharedConstants.compactHukamnamaWidgetKind)
        WidgetCenter.shared.reloadTimelines(ofKind: SharedConstants.translatedVerseWidgetKind)
    }
}
