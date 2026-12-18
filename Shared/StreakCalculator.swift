//
//  StreakCalculator.swift
//  Streaky
//

import Foundation

/// Pure streak math, kept separate from SwiftData so it is easy to unit test.
///
/// `isScheduled` says whether the habit is due on a day. Days it isn't due
/// (for a Mon/Wed/Fri habit, the other four) never break a streak; if the
/// habit is done on one anyway, that day still counts.
enum StreakCalculator {

    /// Completed days in a row up to today. Today not being done yet doesn't
    /// break the streak, since there's still time.
    static func currentStreak(
        for days: Set<Date>,
        today: Date = .now,
        calendar: Calendar = .current,
        isScheduled: (Date) -> Bool = { _ in true }
    ) -> Int {
        let normalized = Set(days.map { calendar.startOfDay(for: $0) })
        guard let earliest = normalized.min() else { return 0 }

        let start = calendar.startOfDay(for: today)
        var cursor = start
        var streak = 0
        while cursor >= earliest {
            if normalized.contains(cursor) {
                streak += 1
            } else if cursor != start && isScheduled(cursor) {
                break
            }
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return streak
    }

    /// The longest run of completed days ever, with the same rules.
    static func longestStreak(
        for days: Set<Date>,
        today: Date = .now,
        calendar: Calendar = .current,
        isScheduled: (Date) -> Bool = { _ in true }
    ) -> Int {
        let normalized = Set(days.map { calendar.startOfDay(for: $0) })
        guard let earliest = normalized.min() else { return 0 }

        let end = max(calendar.startOfDay(for: today), normalized.max() ?? earliest)
        var cursor = earliest
        var longest = 0
        var current = 0
        while cursor <= end {
            if normalized.contains(cursor) {
                current += 1
                longest = max(longest, current)
            } else if isScheduled(cursor) {
                current = 0
            }
            guard let next = calendar.date(byAdding: .day, value: 1, to: cursor) else { break }
            cursor = next
        }
        return longest
    }
}
