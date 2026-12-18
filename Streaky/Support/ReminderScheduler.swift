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
        center.removePendingNotificationRequests(withIdentifiers: identifiers(for: habit))
        guard habit.reminderEnabled else { return }

        let content = UNMutableNotificationContent()
        // The text is fixed when the reminder is scheduled, so it can't mention
        // the streak: that number would be out of date by the next day.
        content.title = habit.name
        content.body = "Time to check in for today."
        content.sound = .default

        let time = Calendar.current.dateComponents([.hour, .minute], from: habit.reminderTime)
        let schedule = habit.schedule
        if schedule.isEveryDay {
            let trigger = UNCalendarNotificationTrigger(dateMatching: time, repeats: true)
            center.add(UNNotificationRequest(identifier: habit.reminderID, content: content, trigger: trigger)) { _ in }
        } else {
            // One repeating reminder per due weekday.
            for weekday in 1...7 where schedule.contains(weekday: weekday) {
                var components = time
                components.weekday = weekday
                let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
                let request = UNNotificationRequest(identifier: "\(habit.reminderID)-\(weekday)", content: content, trigger: trigger)
                center.add(request) { _ in }
            }
        }
    }

    /// The daily identifier plus one per weekday, so a schedule change can't
    /// leave an old reminder behind.
    private static func identifiers(for habit: Habit) -> [String] {
        [habit.reminderID] + (1...7).map { "\(habit.reminderID)-\($0)" }
    }

    static func cancel(for habit: Habit) {
        guard !habit.reminderID.isEmpty else { return }
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: identifiers(for: habit))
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
