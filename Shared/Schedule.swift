//
//  Schedule.swift
//  Streaky
//

import Foundation

/// The weekdays a habit is due, stored as a bit mask: bit 0 is Sunday,
/// bit 6 is Saturday (matching `Calendar`'s weekday 1...7).
struct Schedule: Equatable {
    static let everyDay = Schedule(mask: 0b111_1111)

    var mask: Int

    /// An empty mask would make the habit never due, so treat it as every day.
    var isEveryDay: Bool { mask & 0b111_1111 == 0b111_1111 || mask & 0b111_1111 == 0 }

    func contains(weekday: Int) -> Bool {
        isEveryDay || mask & (1 << (weekday - 1)) != 0
    }

    func isDue(on date: Date, calendar: Calendar = .current) -> Bool {
        contains(weekday: calendar.component(.weekday, from: date))
    }

    mutating func toggle(weekday: Int) {
        mask ^= 1 << (weekday - 1)
    }

    /// Weekdays in the user's week order, e.g. Monday first.
    static func orderedWeekdays(calendar: Calendar = .current) -> [Int] {
        (0..<7).map { (calendar.firstWeekday - 1 + $0) % 7 + 1 }
    }

    /// "Every day", "Weekdays", "Weekends" or "Mon, Wed, Fri".
    func summary(calendar: Calendar = .current) -> String {
        let days = Set((1...7).filter { contains(weekday: $0) })
        if isEveryDay { return String(localized: "Every day") }
        if days == [2, 3, 4, 5, 6] { return String(localized: "Weekdays") }
        if days == [1, 7] { return String(localized: "Weekends") }
        let symbols = calendar.shortWeekdaySymbols
        return Schedule.orderedWeekdays(calendar: calendar)
            .filter { days.contains($0) }
            .map { symbols[$0 - 1] }
            .formatted(.list(type: .and, width: .narrow))
    }
}
