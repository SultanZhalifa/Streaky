//
//  ScheduleAndDayKeyTests.swift
//  StreakyTests
//

import Foundation
import Testing
@testable import Streaky

@Suite("Schedules")
struct ScheduleTests {
    let calendar = makeCalendar()

    @Test func everyDayIsDueEveryDay() {
        for offset in 0..<7 {
            let date = calendar.date(byAdding: .day, value: offset, to: day("2026-12-13", calendar))!
            #expect(Schedule.everyDay.isDue(on: date, calendar: calendar))
        }
    }

    @Test func emptyMaskCountsAsEveryDay() {
        #expect(Schedule(mask: 0).isEveryDay)
        #expect(Schedule(mask: 0).isDue(on: day("2026-12-19", calendar), calendar: calendar))
    }

    @Test func onlyChosenWeekdaysAreDue() {
        let mwf = Schedule(mask: (1 << 1) | (1 << 3) | (1 << 5))
        #expect(mwf.isDue(on: day("2026-12-14", calendar), calendar: calendar))   // Monday
        #expect(!mwf.isDue(on: day("2026-12-15", calendar), calendar: calendar))  // Tuesday
        #expect(!mwf.isDue(on: day("2026-12-19", calendar), calendar: calendar))  // Saturday
    }

    @Test func toggleFlipsOneDay() {
        var schedule = Schedule.everyDay
        schedule.toggle(weekday: 1)
        #expect(!schedule.contains(weekday: 1))
        #expect(schedule.contains(weekday: 2))
        schedule.toggle(weekday: 1)
        #expect(schedule.isEveryDay)
    }

    @Test(arguments: [
        (0b111_1111, "Every day"),
        (0b011_1110, "Weekdays"),
        (0b100_0001, "Weekends"),
    ])
    func summaryNamesCommonSchedules(mask: Int, expected: String) {
        #expect(Schedule(mask: mask).summary(calendar: calendar) == expected)
    }

    @Test func summaryListsDaysInWeekOrder() {
        let mondayFirst = makeCalendar(firstWeekday: 2)
        let sunAndMon = Schedule(mask: (1 << 0) | (1 << 1))
        #expect(sunAndMon.summary(calendar: mondayFirst).hasPrefix("Mon"))
    }

    @Test func weekdaysFollowTheUsersFirstWeekday() {
        #expect(Schedule.orderedWeekdays(calendar: makeCalendar(firstWeekday: 1)) == [1, 2, 3, 4, 5, 6, 7])
        #expect(Schedule.orderedWeekdays(calendar: makeCalendar(firstWeekday: 2)) == [2, 3, 4, 5, 6, 7, 1])
    }
}

@Suite("Day keys")
struct DayKeyTests {
    @Test func formatsWithZeroPadding() {
        let calendar = makeCalendar()
        #expect(DayKey.key(for: day("2026-01-05", calendar), calendar: calendar) == "2026-01-05")
    }

    @Test func roundTripsToStartOfDay() {
        let calendar = makeCalendar()
        let noon = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: day("2026-12-19", calendar))!
        let key = DayKey.key(for: noon, calendar: calendar)
        #expect(DayKey.date(from: key, calendar: calendar) == day("2026-12-19", calendar))
    }

    @Test func keepsTheSameDayAfterMovingTimeZones() {
        // Checked in at 08:00 in Jakarta; read back in New York it is still the 19th.
        let jakarta = makeCalendar(timeZone: "Asia/Jakarta")
        let newYork = makeCalendar(timeZone: "America/New_York")
        let key = DayKey.key(for: jakarta.date(bySettingHour: 8, minute: 0, second: 0, of: day("2026-12-19", jakarta))!, calendar: jakarta)
        let reread = DayKey.date(from: key, calendar: newYork)!
        #expect(DayKey.key(for: reread, calendar: newYork) == "2026-12-19")
    }

    @Test func justBeforeMidnightIsStillToday() {
        let calendar = makeCalendar()
        let lateNight = calendar.date(bySettingHour: 23, minute: 59, second: 59, of: day("2026-12-19", calendar))!
        #expect(DayKey.key(for: lateNight, calendar: calendar) == "2026-12-19")
    }

    @Test(arguments: ["", "2026-12", "abc", "2026-xx-01"])
    func rejectsMalformedKeys(_ key: String) {
        #expect(DayKey.date(from: key) == nil)
    }
}
