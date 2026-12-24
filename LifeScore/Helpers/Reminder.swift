import Foundation
import UserNotifications

/// The daily "fill in your day" reminder: a local notification that iOS
/// repeats every day at the chosen time, no server involved.
enum Reminder {
    static let identifier = "daily-reminder"
    private static var center: UNUserNotificationCenter { .current() }

    /// Asks once for permission; later calls return the saved answer.
    static func requestPermission() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    static func isDenied() async -> Bool {
        await center.notificationSettings().authorizationStatus == .denied
    }

    /// Replaces any earlier reminder with one at `minutes` after midnight.
    static func schedule(atMinutes minutes: Int) {
        center.removePendingNotificationRequests(withIdentifiers: [identifier])

        let content = UNMutableNotificationContent()
        content.title = "LifeScore"
        content.body = tr("Як пройшов день? Відміть звички й вагу.")
        content.sound = .default

        var time = DateComponents()
        time.hour = minutes / 60
        time.minute = minutes % 60
        let trigger = UNCalendarNotificationTrigger(dateMatching: time, repeats: true)

        center.add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
    }

    static func cancel() {
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
    }
}
