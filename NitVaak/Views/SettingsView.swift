import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var preferences: PreferencesService
    @EnvironmentObject private var store: StoreService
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
                ForEach(WidgetColorTheme.allCases) { theme in
                    themeRow(theme)
                }
            } header: {
                Text("Widget Color Theme")
            } footer: {
                Text("Applies to Home Screen and Lock Screen widgets.")
            }

            Section("Gurbani Typeface") {
                ForEach(GurbaniFontOption.allCases) { option in
                    fontRow(option)
                }
            }

            Section {
                ForEach(WidgetFrameStyle.allCases) { style in
                    frameRow(style)
                }
            } header: {
                Text("Widget Theme")
            } footer: {
                Text("Border and ornamental style for Home Screen widgets, independent of color and typeface.")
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

    private func themeRow(_ theme: WidgetColorTheme) -> some View {
        Button {
            select(theme)
        } label: {
            HStack {
                Circle()
                    .fill(theme.palette.background)
                    .frame(width: 22, height: 22)
                    .overlay(Circle().stroke(.secondary.opacity(0.3), lineWidth: 1))
                Text(theme.title)
                    .foregroundStyle(.primary)
                Spacer()
                if theme.isPremium && !store.isPremium {
                    Image(systemName: "lock.fill").foregroundStyle(.secondary)
                } else if preferences.colorTheme == theme {
                    Image(systemName: "checkmark").foregroundStyle(NitVaakTheme.moss)
                }
            }
        }
    }

    private func fontRow(_ option: GurbaniFontOption) -> some View {
        Button {
            select(option)
        } label: {
            HStack {
                Text(option.title).foregroundStyle(.primary)
                Spacer()
                if option.isPremium && !store.isPremium {
                    Image(systemName: "lock.fill").foregroundStyle(.secondary)
                } else if preferences.fontOption == option {
                    Image(systemName: "checkmark").foregroundStyle(NitVaakTheme.moss)
                }
            }
        }
    }

    private func frameRow(_ style: WidgetFrameStyle) -> some View {
        Button {
            select(style)
        } label: {
            HStack {
                Text(style.title).foregroundStyle(.primary)
                Spacer()
                if style.isPremium && !store.isPremium {
                    Image(systemName: "lock.fill").foregroundStyle(.secondary)
                } else if preferences.frameStyle == style {
                    Image(systemName: "checkmark").foregroundStyle(NitVaakTheme.moss)
                }
            }
        }
    }

    private func select(_ theme: WidgetColorTheme) {
        guard !theme.isPremium || store.isPremium else {
            showPremium = true
            return
        }
        preferences.colorTheme = theme
    }

    private func select(_ option: GurbaniFontOption) {
        guard !option.isPremium || store.isPremium else {
            showPremium = true
            return
        }
        preferences.fontOption = option
    }

    private func select(_ style: WidgetFrameStyle) {
        guard !style.isPremium || store.isPremium else {
            showPremium = true
            return
        }
        preferences.frameStyle = style
    }
}

