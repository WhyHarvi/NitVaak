import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var preferences: PreferencesService

    var body: some View {
        Form {
            Section("Rotation") {
                FrequencyPicker(selection: $preferences.frequency)
            }

            Section("Display") {
                Picker("Language", selection: $preferences.displayLanguage) {
                    ForEach(DisplayLanguage.allCases) { language in
                        Text(language.title).tag(language)
                    }
                }
            }

            Section("Content") {
                Picker("Show", selection: $preferences.contentMode) {
                    ForEach(ContentMode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
            }

            Section {
                Text("Widget settings are shared through the NitVaak App Group. WidgetKit determines the exact refresh time.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Settings")
    }
}

