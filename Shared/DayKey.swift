//
//  DayKey.swift
//  Streaky
//

import Foundation

/// A calendar day written as "2026-12-19". Check-ins are matched by this key,
/// not by an exact `Date`, so they stay on the right day after a time zone or
/// daylight saving change.
enum DayKey {
    static func key(for date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    /// Start of that day in the current calendar and time zone.
    static func date(from key: String, calendar: Calendar = .current) -> Date? {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
    }
}
