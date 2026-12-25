import SwiftUI
import UIKit

/// The optional daily reminder. Off by default; iOS permission is requested only when the user turns it on.
struct ReminderSettingsSection: View {
    @EnvironmentObject private var library: LibraryViewModel
    @EnvironmentObject private var reminders: ReminderCenter
    @Environment(\.locale) private var locale
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(DailyReminder.enabledKey) private var enabled = false
    @AppStorage(DailyReminder.hourKey) private var hour = DailyReminder.defaultHour
    @AppStorage(DailyReminder.minuteKey) private var minute = DailyReminder.defaultMinute

    var body: some View {
        Section {
            Toggle("Lembrete diário", isOn: toggleBinding)
                .accessibilityIdentifier("reminder-toggle")

            if enabled {
                DatePicker("Horário", selection: timeBinding, displayedComponents: .hourAndMinute)
            }

            if reminders.isDenied {
                Text("As notificações estão desativadas nos Ajustes do iPhone.")
                    .font(.footnote)
                Button("Abrir Ajustes") { openSettings() }
                    .accessibilityIdentifier("reminder-open-settings")
            }
        } footer: {
            Text("Uma notificação local por dia com o parágrafo ou a reflexão do dia. Nada sai do aparelho.")
        }
        .listRowBackground(CatecismoTheme.paper)
        .task { await reminders.refreshAuthorization() }
        // The user may allow notifications in the iOS Settings app and come back to this sheet.
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task { await reminders.refreshAuthorization() }
            }
        }
    }

    private var toggleBinding: Binding<Bool> {
        Binding(
            get: { enabled },
            set: { isOn in
                Task { await setEnabled(isOn) }
            }
        )
    }

    private var timeBinding: Binding<Date> {
        Binding(
            get: {
                Calendar.current.date(bySettingHour: hour, minute: minute, second: 0, of: Date()) ?? Date()
            },
            set: { date in
                let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
                hour = parts.hour ?? DailyReminder.defaultHour
                minute = parts.minute ?? DailyReminder.defaultMinute
                Task { await reminders.reschedule(from: library, locale: locale) }
            }
        )
    }

    private func setEnabled(_ isOn: Bool) async {
        if isOn {
            // If iOS refuses, the reminder stays off and the section explains how to allow it.
            enabled = await reminders.requestPermission()
        } else {
            enabled = false
        }
        await reminders.reschedule(from: library, locale: locale)
    }

    private func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        openURL(url)
    }
}
