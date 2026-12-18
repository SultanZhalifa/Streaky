//
//  TestCalendar.swift
//  StreakyTests
//

import Foundation

/// A fixed Gregorian calendar so results don't depend on the machine's settings.
func makeCalendar(timeZone: String = "Asia/Jakarta", firstWeekday: Int = 1) -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: timeZone)!
    calendar.firstWeekday = firstWeekday
    calendar.locale = Locale(identifier: "en_US")
    return calendar
}

/// Midnight of "yyyy-MM-dd" in `calendar`.
func day(_ text: String, _ calendar: Calendar = makeCalendar()) -> Date {
    let parts = text.split(separator: "-").map { Int($0)! }
    return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))!
}
