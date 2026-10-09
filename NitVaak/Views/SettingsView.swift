import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var preferences: PreferencesService
    @EnvironmentObject private var store: StoreService
    @EnvironmentObject private var router: AppRouter
    @State private var showPremium = false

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
                Button {
                    router.openWidgetStudio()
                } label: {
                    HStack(spacing: 14) {
                        WidgetDesignSwatch(design: liveDesign)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Widget Studio")
                                .foregroundStyle(.primary)
                            Text(WidgetDesignPreset.matching(liveDesign)?.title ?? "Custom design")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                }
                NavigationLink {
                    WidgetGuideView()
                } label: {
                    Label("How to add widgets", systemImage: "questionmark.circle")
                }
            } header: {
                Text("Widgets")
            } footer: {
                Text("Colors, typeface, frame and layout for every Home Screen and Lock Screen widget.")
            }

            Section("Premium") {
                if store.isPremium {
                    Label("NitVaak Premium is active", systemImage: "checkmark.seal.fill")
                        .foregroundStyle(NitVaakTheme.moss)
                } else {
                    Button {
                        showPremium = true
                    } label: {
                        Label("Unlock Premium", systemImage: "sparkles")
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
        .sheet(isPresented: $showPremium) {
            NavigationStack { PremiumView() }
        }
    }

    private var liveDesign: WidgetDesign {
        preferences.design.available(isPremium: store.isPremium)
    }
}
