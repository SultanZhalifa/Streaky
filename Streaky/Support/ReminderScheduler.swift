//
//  ReminderScheduler.swift
//  Streaky
//

import Foundation
import UserNotifications

/// Schedules one repeating local notification per habit.
enum ReminderScheduler {

    /// Asks once; returns whether reminders can be shown.
    static func requestAuthorization() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    /// True when the user has turned notifications off for Streaky in Settings.
    static func isDenied() async -> Bool {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .denied
    }

    /// Replaces any pending reminder for `habit` with one matching its
    /// current settings, or just removes it when reminders are off.
    static func update(for habit: Habit) {
        let center = UNUserNotificationCenter.current()
        guard !habit.reminderID.isEmpty else { return }
        center.removePendingNotificationRequests(withIdentifiers: [habit.reminderID])
        guard habit.reminderEnabled else { return }

        let content = UNMutableNotificationContent()
        // The text is fixed when the reminder is scheduled, so it can't mention
        // the streak: that number would be out of date by the next day.
        content.title = habit.name
        content.body = "Time to check in for today."
        content.sound = .default

        let time = Calendar.current.dateComponents([.hour, .minute], from: habit.reminderTime)
        let trigger = UNCalendarNotificationTrigger(dateMatching: time, repeats: true)
        let request = UNNotificationRequest(identifier: habit.reminderID, content: content, trigger: trigger)
        center.add(request) { _ in }
    }

    static func cancel(for habit: Habit) {
        guard !habit.reminderID.isEmpty else { return }
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [habit.reminderID])
    }
}

/// Lets reminders show as banners even while Streaky is open.
final class ReminderNotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    static let shared = ReminderNotificationDelegate()

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }
}
