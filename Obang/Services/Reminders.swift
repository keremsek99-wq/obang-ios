import Foundation
import UserNotifications
import ObangKit

/// One small question a day, at the hour the learner picked. Nothing else is ever sent.
enum Reminders {
    static let id = "obang.daily"

    /// True until the learner has answered the system's notification question.
    static func notDetermined() async -> Bool {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .notDetermined
    }

    static func requestPermission() async -> Bool {
        let center = UNUserNotificationCenter.current()
        return (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
    }

    static func reschedule(_ progress: LearnerProgress) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [id])
        guard let hour = progress.reminderHour, let word = progress.reminderWord() else { return }
        let content = UNMutableNotificationContent()
        content.title = "Obang"
        content.body = L.t("Can you read this? \(word.hangul)", "¿Puedes leer esto? \(word.hangul)")
        content.sound = .default
        var time = DateComponents()
        time.hour = hour
        time.minute = 0
        let trigger = UNCalendarNotificationTrigger(dateMatching: time, repeats: true)
        try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }
}
