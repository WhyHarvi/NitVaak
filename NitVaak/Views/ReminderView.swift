import SwiftUI
import UIKit

/// Turns the daily Hukamnama reminder on and picks its time.
struct ReminderView: View {
    var showsDoneButton = false

    @EnvironmentObject private var reminder: HukamnamaReminder
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Form {
            Section {
                Toggle("Remind me every day", isOn: Binding(
                    get: { reminder.isOn },
                    set: { on in Task { await reminder.setOn(on) } }
                ))
                .tint(NitVaakTheme.moss)
                if reminder.isOn {
                    DatePicker("Time", selection: time, displayedComponents: .hourAndMinute)
                }
            } footer: {
                Text("The day’s Hukamnama is usually out by \(HukamnamaReminder.usualPublishingTime()) on your clock. Before then, NitVaak shows the most recent one.")
            }

            if reminder.isBlocked {
                Section {
                    Button("Open iPhone Settings") {
                        if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
                    }
                } footer: {
                    Text(reminder.isOn
                        ? "Notifications are off for NitVaak. Allow them in iPhone Settings to get your reminder."
                        : "Notifications are off for NitVaak. Allow them in iPhone Settings, then come back and turn the reminder on.")
                }
            }
        }
        .navigationTitle("Daily reminder")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if showsDoneButton {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .task(id: scenePhase) {
            if scenePhase == .active { await reminder.refresh() }
        }
    }

    private var time: Binding<Date> {
        Binding(
            get: {
                Calendar.current.date(
                    bySettingHour: reminder.minutes / 60, minute: reminder.minutes % 60, second: 0, of: .now
                ) ?? .now
            },
            set: { date in
                let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
                Task { await reminder.setMinutes((parts.hour ?? 7) * 60 + (parts.minute ?? 0)) }
            }
        )
    }
}
