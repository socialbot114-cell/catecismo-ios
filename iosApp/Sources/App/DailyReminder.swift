import Combine
import Foundation
import UserNotifications

/// The optional daily reminder: one local notification a day with that day's paragraph or reflection.
/// Off by default. Everything is scheduled on the device; nothing is sent anywhere.
enum DailyReminder {
    static let enabledKey = "catecismo.reminder.enabled"
    static let hourKey = "catecismo.reminder.hour"
    static let minuteKey = "catecismo.reminder.minute"
    static let defaultHour = 8
    static let defaultMinute = 0
    /// Days scheduled ahead, so each day's notification carries that day's content.
    static let horizonDays = 14
    /// Shared by every request of the reminder, so only its own requests are replaced or removed.
    static let identifierPrefix = "catecismo.reminder."

    static var isEnabled: Bool { UserDefaults.standard.bool(forKey: enabledKey) }
    static var scheduledHour: Int { (UserDefaults.standard.object(forKey: hourKey) as? Int) ?? defaultHour }
    static var scheduledMinute: Int { (UserDefaults.standard.object(forKey: minuteKey) as? Int) ?? defaultMinute }

    /// The next `count` moments at hour:minute strictly after `now`, today included while the time is still ahead.
    static func fireDates(
        from now: Date,
        hour: Int,
        minute: Int,
        count: Int = DailyReminder.horizonDays,
        calendar: Calendar = .current
    ) -> [Date] {
        guard count > 0 else { return [] }
        let today = calendar.startOfDay(for: now)
        let candidates = (0...count).compactMap { offset -> Date? in
            guard let day = calendar.date(byAdding: .day, value: offset, to: today) else { return nil }
            return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day)
        }
        return Array(candidates.filter { $0 > now }.prefix(count))
    }

    struct Content {
        let title: String
        let body: String
        /// The route payload: `paragraph` for the Catechism, or `guide` and `chapter` for a reflection.
        let userInfo: [AnyHashable: Any]
    }

    /// The text of one day's reminder. The Catechism is only in Portuguese, so other languages get a reflection question.
    static func content(
        for date: Date,
        guides: [Guide],
        paragraphText: (Int) -> String?,
        isPortuguese: Bool,
        locale: Locale,
        calendar: Calendar = .current
    ) -> Content {
        let title = L10n.string("Para hoje", locale)
        if isPortuguese {
            let number = Daily.paragraphNumber(on: date, calendar: calendar)
            if let paragraph = paragraphText(number) {
                let text = excerpt(CatechismText.displayText(of: paragraph))
                return Content(title: title, body: "§\(number) — \(text)", userInfo: ["paragraph": number])
            }
        }
        if let reflection = Daily.reflection(on: date, guides: guides, calendar: calendar) {
            return Content(
                title: title,
                body: reflection.question,
                userInfo: ["guide": reflection.guide.id, "chapter": reflection.chapter]
            )
        }
        return Content(title: title, body: L10n.string("Reserve um momento para ler e rezar.", locale), userInfo: [:])
    }

    /// The first `limit` characters, cut on a word boundary and marked with an ellipsis when shortened.
    static func excerpt(_ text: String, limit: Int = 140) -> String {
        let flat = text.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
        guard flat.count > limit else { return flat }
        let head = flat.prefix(limit)
        guard let space = head.lastIndex(of: " ") else { return String(head) + "…" }
        return String(head[..<space]) + "…"
    }

    /// The screen a tapped reminder opens.
    static func route(from userInfo: [AnyHashable: Any]) -> Route? {
        if let number = userInfo["paragraph"] as? Int {
            return .paragraph(number)
        }
        if let id = userInfo["guide"] as? String {
            let chapter = userInfo["chapter"] as? Int ?? 0
            return .guide(id, ReadingPosition(chapter: chapter, paragraph: 0))
        }
        return nil
    }
}

/// Owns the reminder's permission state, its scheduled requests and the route opened by a tap.
@MainActor
final class ReminderCenter: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    static let shared = ReminderCenter()

    /// Set by a tapped reminder; RootView consumes it once the library is loaded.
    @Published private(set) var pendingRoute: Route?
    /// True when iOS refuses notifications for the app, so Settings explains how to turn them on.
    @Published private(set) var isDenied = false

    private var rescheduleCount = 0

    /// Asks iOS for permission. Called only when the user turns the reminder on.
    func requestPermission() async -> Bool {
        let granted = (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
        isDenied = !granted
        return granted
    }

    func refreshAuthorization() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        isDenied = settings.authorizationStatus == .denied
    }

    /// Replaces the reminder's requests with the next two weeks of content, or only removes them when the reminder is off.
    func reschedule(from library: LibraryViewModel, locale: Locale) async {
        rescheduleCount += 1
        let generation = rescheduleCount
        let requests = DailyReminder.isEnabled ? Self.requests(from: library, locale: locale) : []
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        // A newer call has started; it replaces the requests itself.
        guard generation == rescheduleCount else { return }
        let stale = pending.map(\.identifier).filter { $0.hasPrefix(DailyReminder.identifierPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: stale)
        for request in requests {
            center.add(request) { _ in }
        }
    }

    /// Returns the pending route once and clears it.
    func consumePendingRoute() -> Route? {
        let route = pendingRoute
        pendingRoute = nil
        return route
    }

    private static func requests(from library: LibraryViewModel, locale: Locale) -> [UNNotificationRequest] {
        let isPortuguese = AppLanguage.contentTag(for: locale) == "pt-BR"
        let paragraphText: (Int) -> String? = { number in
            guard let location = library.location(ofParagraph: number) else { return nil }
            return location.guide.chapters[location.position.chapter].paragraphs[location.position.paragraph]
        }
        let calendar = Calendar.current
        let fireDates = DailyReminder.fireDates(
            from: Date(),
            hour: DailyReminder.scheduledHour,
            minute: DailyReminder.scheduledMinute,
            calendar: calendar
        )
        return fireDates.map { (date: Date) -> UNNotificationRequest in
            let content = DailyReminder.content(
                for: date,
                guides: library.guides,
                paragraphText: paragraphText,
                isPortuguese: isPortuguese,
                locale: locale,
                calendar: calendar
            )
            let notification = UNMutableNotificationContent()
            notification.title = content.title
            notification.body = content.body
            notification.sound = .default
            notification.userInfo = content.userInfo

            var components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
            components.calendar = calendar
            components.timeZone = calendar.timeZone
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            return UNNotificationRequest(
                identifier: DailyReminder.identifierPrefix + "\(Int(date.timeIntervalSince1970))",
                content: notification,
                trigger: trigger
            )
        }
    }

    /// Banners also show while the app is open.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }

    /// Delegate callbacks arrive off the main actor, so the route is read here and published on it.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        if let route = DailyReminder.route(from: response.notification.request.content.userInfo) {
            Task { @MainActor in
                ReminderCenter.shared.pendingRoute = route
            }
        }
        completionHandler()
    }
}
