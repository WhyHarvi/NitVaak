import Foundation
import WidgetKit

@MainActor
final class PreferencesService: ObservableObject {
    @Published var frequency: RotationFrequency { didSet { saveAndReload() } }
    @Published var displayLanguage: DisplayLanguage { didSet { saveAndReload() } }
    @Published var contentMode: ContentMode { didSet { saveAndReload() } }

    private let storage: SharedStorage

    init(storage: SharedStorage = .shared) {
        self.storage = storage
        frequency = storage.rotationFrequency
        displayLanguage = storage.displayLanguage
        contentMode = storage.contentMode
    }

    var preferences: WidgetPreferences {
        WidgetPreferences(rotationFrequency: frequency, displayLanguage: displayLanguage, contentMode: contentMode)
    }

    private func saveAndReload() {
        storage.rotationFrequency = frequency
        storage.displayLanguage = displayLanguage
        storage.contentMode = contentMode
        WidgetCenter.shared.reloadTimelines(ofKind: SharedConstants.widgetKind)
    }
}

