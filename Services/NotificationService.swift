import Foundation
import UserNotifications

/// Gerencia lembrete diário local opcional (sem push server, sem conta).
/// Exclusivo do target do app principal.
public final class NotificationService {
    public static let shared = NotificationService()

    private let reminderIdentifier = "com.lucas.frasesprontas.daily_reminder"
    private let center = UNUserNotificationCenter.current()

    private init() {}

    public func requestPermissionAndSchedule(hour: Int, minute: Int) async -> Bool {
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound])
            guard granted else { return false }
            scheduleDailyReminder(hour: hour, minute: minute)
            return true
        } catch {
            return false
        }
    }

    public func scheduleDailyReminder(hour: Int, minute: Int) {
        cancelDailyReminder()

        let content = UNMutableNotificationContent()
        content.title = "Hora de destravar seu inglês"
        content.body = "10 frases rápidas hoje mantêm sua sequência viva rumo a 2027."
        content.sound = .default

        var components = DateComponents()
        components.hour = hour
        components.minute = minute

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(
            identifier: reminderIdentifier,
            content: content,
            trigger: trigger
        )
        center.add(request, withCompletionHandler: nil)
    }

    public func cancelDailyReminder() {
        center.removePendingNotificationRequests(withIdentifiers: [reminderIdentifier])
    }
}
