//
//  NotificationService.swift
//  DF869w
//

import Foundation
import UserNotifications

protocol NotificationServiceProtocol {
    func requestAuthorization(completion: @escaping (Bool) -> Void)
    func scheduleWeeklyReminder(enabled: Bool)
    func cancelReminders()
}

final class NotificationService: NotificationServiceProtocol {
    private let reminderIdentifier = "DocLoom.weeklyReminder"

    func requestAuthorization(completion: @escaping (Bool) -> Void) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, _ in
            DispatchQueue.main.async { completion(granted) }
        }
    }

    func scheduleWeeklyReminder(enabled: Bool) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [reminderIdentifier])
        guard enabled else { return }
        let content = UNMutableNotificationContent()
        content.title = "Scan your receipts"
        content.body = "A quick scan can help you stay organized."
        content.sound = .default
        var date = DateComponents()
        date.weekday = 2
        date.hour = 10
        date.minute = 0
        let trigger = UNCalendarNotificationTrigger(dateMatching: date, repeats: true)
        let request = UNNotificationRequest(identifier: reminderIdentifier, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    func cancelReminders() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [reminderIdentifier])
    }
}
