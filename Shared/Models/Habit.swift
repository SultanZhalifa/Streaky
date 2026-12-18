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
    /// Which weekdays the habit is due. See `Schedule`.
    var weekdayMask: Int = Schedule.everyDay.mask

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

    var schedule: Schedule {
        get { Schedule(mask: weekdayMask) }
        set { weekdayMask = newValue.mask }
    }

    func isDue(on date: Date) -> Bool { schedule.isDue(on: date) }

    var color: HabitColor {
        get { HabitColor(rawValue: colorName) ?? .orange }
        set { colorName = newValue.rawValue }
    }

    /// Every day this habit was completed, normalized to the start of the day.
    var completedDays: Set<Date> {
        Set((logs ?? []).map(\.day))
    }

    func isCompleted(on date: Date) -> Bool {
        let key = DayKey.key(for: date)
        return (logs ?? []).contains { $0.resolvedDayKey == key }
    }

    var currentStreak: Int {
        let schedule = schedule
        return StreakCalculator.currentStreak(for: completedDays) { schedule.isDue(on: $0) }
    }
    var longestStreak: Int {
        let schedule = schedule
        return StreakCalculator.longestStreak(for: completedDays) { schedule.isDue(on: $0) }
    }
    var totalCompletions: Int { completedDays.count }

    /// Marks the habit done on `date`, or undoes it if it was already done.
    /// Removes every log on that day, so a duplicate can't keep it "done".
    func toggle(on date: Date = .now, in context: ModelContext) {
        let key = DayKey.key(for: date)
        let existing = (logs ?? []).filter { $0.resolvedDayKey == key }

        if existing.isEmpty {
            let log = HabitLog(date: date)
            context.insert(log)
            log.habit = self
        } else {
            let ids = Set(existing.map(\.persistentModelID))
            logs?.removeAll { ids.contains($0.persistentModelID) }
            existing.forEach(context.delete)
        }
    }

    /// Fills in `dayKey` for logs saved by older versions and drops duplicate
    /// logs for the same day. Returns true if anything changed.
    @discardableResult
    func normalizeLogs(in context: ModelContext) -> Bool {
        var seen = Set<String>()
        var changed = false
        for log in (logs ?? []).sorted(by: { $0.date < $1.date }) {
            if log.dayKey.isEmpty {
                log.dayKey = DayKey.key(for: log.date)
                changed = true
            }
            if !seen.insert(log.dayKey).inserted {
                logs?.removeAll { $0.persistentModelID == log.persistentModelID }
                context.delete(log)
                changed = true
            }
        }
        return changed
    }
}
