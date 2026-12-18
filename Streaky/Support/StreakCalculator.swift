//
//  StreakCalculator.swift
//  Streaky
//

import Foundation

/// Pure streak math, kept separate from SwiftData so it is easy to unit test.
enum StreakCalculator {

    /// Consecutive completed days ending today. If today isn't done yet the
    /// streak is still alive, so counting starts from yesterday.
    static func currentStreak(for days: Set<Date>, today: Date = .now, calendar: Calendar = .current) -> Int {
        let normalized = Set(days.map { calendar.startOfDay(for: $0) })
        var cursor = calendar.startOfDay(for: today)

        if !normalized.contains(cursor) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: cursor) else { return 0 }
            cursor = yesterday
        }

        var streak = 0
        while normalized.contains(cursor) {
            streak += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return streak
    }

    /// The longest run of consecutive completed days ever.
    static func longestStreak(for days: Set<Date>, calendar: Calendar = .current) -> Int {
        let sorted = Set(days.map { calendar.startOfDay(for: $0) }).sorted()
        guard var previous = sorted.first else { return 0 }

        var longest = 1
        var current = 1
        for day in sorted.dropFirst() {
            if let expected = calendar.date(byAdding: .day, value: 1, to: previous),
               calendar.isDate(day, inSameDayAs: expected) {
                current += 1
            } else {
                current = 1
            }
            longest = max(longest, current)
            previous = day
        }
        return longest
    }
}
