import StoreKit
import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var preferences: PreferencesService
    @EnvironmentObject private var store: StoreService
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var reminder: HukamnamaReminder
    @State private var showPremium = false
    @State private var showManageSubscriptions = false

    var body: some View {
        Form {
            Section("Daily Hukamnama") {
                NavigationLink {
                    ReminderView()
                } label: {
                    LabeledContent {
                        Text(reminder.isOn ? reminderTime : "Off")
                    } label: {
                        Label("Daily reminder", systemImage: "bell")
                    }
                }
            }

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

            if FeatureFlags.purchasesEnabled {
                Section {
                    if store.isPremium {
                        Label(premiumStatusTitle, systemImage: "checkmark.seal.fill")
                            .foregroundStyle(NitVaakTheme.moss)
                        if store.activePlan?.isSubscription == true || store.hasRedundantSubscription {
                            Button("Manage Subscription") {
                                showManageSubscriptions = true
                            }
                        }
                    } else {
                        Button {
                            showPremium = true
                        } label: {
                            Label("Unlock Premium", systemImage: "sparkles")
                        }
                        Button("Restore Purchases") {
                            Task { await store.restorePurchases() }
                        }
                        .disabled(store.isLoading)
                    }
                } header: {
                    Text("Premium")
                } footer: {
                    if store.hasRedundantSubscription {
                        Text("You own Lifetime, so your subscription is no longer needed. Cancel it in Manage Subscription to stop future charges.")
                    } else if let notice = store.purchaseNotice, !store.isPremium {
                        Text(notice)
                    }
                }
            }

            Section("About") {
                NavigationLink {
                    AboutView()
                } label: {
                    Label("About NitVaak", systemImage: "info.circle")
                }
                Link(destination: AppLinks.supportEmailURL) {
                    Label("Contact Support", systemImage: "envelope")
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
        .manageSubscriptionsSheet(isPresented: $showManageSubscriptions)
    }

    private var premiumStatusTitle: String {
        guard let plan = store.activePlan else { return "NitVaak Premium is active" }
        return "NitVaak Premium · \(plan.title)"
    }

    private var reminderTime: String {
        Calendar.current.date(bySettingHour: reminder.minutes / 60, minute: reminder.minutes % 60, second: 0, of: .now)?
            .formatted(date: .omitted, time: .shortened) ?? "On"
    }

    private var liveDesign: WidgetDesign {
        preferences.design.available(isPremium: store.isPremium)
    }
}
