import Foundation
import UserNotifications

/// Thin wrapper around local notifications for per-vehicle service reminders.
enum NotificationManager {
    /// Requests notification permission. Returns whether it's granted.
    static func requestAuthorization() async -> Bool {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return true
        case .denied:
            return false
        default:
            return (try? await center.requestAuthorization(options: [.alert, .badge, .sound])) ?? false
        }
    }

    /// Schedules (or replaces) the service reminder for a vehicle at `date`.
    /// A date in the past is ignored (nothing to remind about yet).
    static func scheduleServiceReminder(vehicleID: String, title: String, body: String, date: Date) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [identifier(for: vehicleID)])

        guard date > Date() else { return }

        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute], from: date
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(
            identifier: identifier(for: vehicleID),
            content: content,
            trigger: trigger
        )
        center.add(request)
    }

    static func cancelReminder(vehicleID: String) {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [identifier(for: vehicleID)])
    }

    private static func identifier(for vehicleID: String) -> String {
        "service-reminder-\(vehicleID)"
    }
}
