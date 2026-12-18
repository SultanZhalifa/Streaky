//
//  HabitLog.swift
//  Streaky
//

import Foundation
import SwiftData

/// One completion of a habit on a given day.
@Model
final class HabitLog {
    /// Start of the day the habit was completed, in the time zone it was logged in.
    var date: Date = Date.now
    /// The calendar day as "yyyy-MM-dd". Empty for logs saved before this existed.
    var dayKey: String = ""
    var habit: Habit?

    init(date: Date) {
        self.date = Calendar.current.startOfDay(for: date)
        self.dayKey = DayKey.key(for: date)
    }

    /// The day this log counts for, as the start of that day in the current time zone.
    var day: Date {
        if let keyed = DayKey.date(from: dayKey) { return keyed }
        return Calendar.current.startOfDay(for: date)
    }

    /// Key for matching, falling back to the stored date for older logs.
    var resolvedDayKey: String {
        dayKey.isEmpty ? DayKey.key(for: date) : dayKey
    }
}
