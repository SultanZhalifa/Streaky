//
//  HabitLog.swift
//  Streaky
//

import Foundation
import SwiftData

/// One completion of a habit on a given day.
@Model
final class HabitLog {
    /// Start of the day the habit was completed.
    var date: Date = Date.now
    var habit: Habit?

    init(date: Date) {
        self.date = Calendar.current.startOfDay(for: date)
    }
}
