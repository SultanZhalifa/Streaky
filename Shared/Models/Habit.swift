//
//  Habit.swift
//  Streaky
//

import Foundation
import SwiftData

/// A habit the user wants to build, e.g. "Read 10 pages".
/// Every property has a default value so the model stays CloudKit-compatible
/// for iCloud sync later on.
@Model
final class Habit {
    var name: String = ""
    var icon: String = "star.fill"
    var colorName: String = HabitColor.orange.rawValue
    var createdAt: Date = Date.now
    var sortOrder: Int = 0

    /// Daily reminder settings. `reminderID` is the notification identifier,
    /// created the first time a reminder is turned on.
    var reminderEnabled: Bool = false
    var reminderTime: Date = Calendar.current.date(bySettingHour: 20, minute: 0, second: 0, of: .now) ?? .now
    var reminderID: String = ""

    @Relationship(deleteRule: .cascade, inverse: \HabitLog.habit)
    var logs: [HabitLog]? = []

    init(name: String, icon: String = "star.fill", color: HabitColor = .orange, sortOrder: Int = 0) {
        self.name = name
        self.icon = icon
        self.colorName = color.rawValue
        self.createdAt = .now
        self.sortOrder = sortOrder
    }

    /// 8:00 PM today, used as the starting reminder time.
    static var defaultReminderTime: Date {
        Calendar.current.date(bySettingHour: 20, minute: 0, second: 0, of: .now) ?? .now
    }

    var color: HabitColor {
        get { HabitColor(rawValue: colorName) ?? .orange }
        set { colorName = newValue.rawValue }
    }

    /// Every day this habit was completed, normalized to the start of the day.
    var completedDays: Set<Date> {
        let calendar = Calendar.current
        return Set((logs ?? []).map { calendar.startOfDay(for: $0.date) })
    }

    func isCompleted(on date: Date) -> Bool {
        completedDays.contains(Calendar.current.startOfDay(for: date))
    }

    var currentStreak: Int { StreakCalculator.currentStreak(for: completedDays) }
    var longestStreak: Int { StreakCalculator.longestStreak(for: completedDays) }
    var totalCompletions: Int { completedDays.count }

    /// Marks the habit done on `date`, or undoes it if it was already done.
    func toggle(on date: Date = .now, in context: ModelContext) {
        let calendar = Calendar.current
        let day = calendar.startOfDay(for: date)

        if let existing = (logs ?? []).first(where: { calendar.isDate($0.date, inSameDayAs: day) }) {
            logs?.removeAll { $0.persistentModelID == existing.persistentModelID }
            context.delete(existing)
        } else {
            let log = HabitLog(date: day)
            context.insert(log)
            log.habit = self
        }
    }
}
