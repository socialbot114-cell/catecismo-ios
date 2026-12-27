import SwiftUI
import UserNotifications

@main
struct CatecismoApp: App {
    @StateObject private var library = LibraryViewModel()

    init() {
        // Set at launch, so a tap on a reminder that starts the app is delivered.
        UNUserNotificationCenter.current().delegate = ReminderCenter.shared
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(library)
                .environmentObject(ReminderCenter.shared)
                .environmentObject(RouteInbox.shared)
        }
    }
}
