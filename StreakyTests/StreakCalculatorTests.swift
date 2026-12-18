//
//  StreakCalculatorTests.swift
//  StreakyTests
//

import Foundation
import Testing
@testable import Streaky

@Suite("Streaks")
struct StreakCalculatorTests {
    let calendar = makeCalendar()
    /// Saturday, 19 December 2026.
    var today: Date { day("2026-12-19", calendar) }
    /// Mon, Wed, Fri.
    let mwf = Schedule(mask: (1 << 1) | (1 << 3) | (1 << 5))

    private func current(_ days: [String], schedule: Schedule = .everyDay) -> Int {
        StreakCalculator.currentStreak(for: Set(days.map { day($0, calendar) }), today: today, calendar: calendar) {
            schedule.isDue(on: $0, calendar: calendar)
        }
    }

    private func longest(_ days: [String], schedule: Schedule = .everyDay) -> Int {
        StreakCalculator.longestStreak(for: Set(days.map { day($0, calendar) }), today: today, calendar: calendar) {
            schedule.isDue(on: $0, calendar: calendar)
        }
    }

    @Test func noCheckInsMeansNoStreak() {
        #expect(current([]) == 0)
        #expect(longest([]) == 0)
    }

    @Test func countsDaysInARowIncludingToday() {
        #expect(current(["2026-12-17", "2026-12-18", "2026-12-19"]) == 3)
    }

    @Test func todayNotDoneYetKeepsTheStreak() {
        #expect(current(["2026-12-17", "2026-12-18"]) == 2)
    }

    @Test func aMissedDayBreaksTheStreak() {
        #expect(current(["2026-12-15", "2026-12-16", "2026-12-18"]) == 1)
        #expect(current(["2026-12-16", "2026-12-17"]) == 0)
    }

    @Test func daysNotDueDontBreakTheStreak() {
        // Mon 14, Wed 16, Fri 18; Tue, Thu and today (Sat) are off days.
        #expect(current(["2026-12-14", "2026-12-16", "2026-12-18"], schedule: mwf) == 3)
    }

    @Test func missingADueDayBreaksAScheduledStreak() {
        #expect(current(["2026-12-14", "2026-12-18"], schedule: mwf) == 1)
    }

    @Test func doingItOnAnOffDayStillCounts() {
        #expect(current(["2026-12-16", "2026-12-18", "2026-12-19"], schedule: mwf) == 3)
    }

    @Test func longestFindsTheBestRun() {
        #expect(longest(["2026-12-01", "2026-12-02", "2026-12-03", "2026-12-10", "2026-12-11"]) == 3)
    }

    @Test func longestSkipsOffDays() {
        #expect(longest(["2026-12-07", "2026-12-09", "2026-12-11", "2026-12-14"], schedule: mwf) == 4)
    }

    @Test func streakCrossesAMonthAndYearBoundary() {
        let newYear = day("2027-01-01", calendar)
        let days: Set<Date> = [day("2026-12-30", calendar), day("2026-12-31", calendar), newYear]
        #expect(StreakCalculator.currentStreak(for: days, today: newYear, calendar: calendar) == 3)
    }

    @Test func daylightSavingChangeDoesntBreakTheStreak() {
        // Clocks in New York go forward on 8 March 2026, so that day is 23 hours long.
        let newYork = makeCalendar(timeZone: "America/New_York")
        let days: Set<Date> = [day("2026-03-07", newYork), day("2026-03-08", newYork), day("2026-03-09", newYork)]
        #expect(StreakCalculator.currentStreak(for: days, today: day("2026-03-09", newYork), calendar: newYork) == 3)
        #expect(StreakCalculator.longestStreak(for: days, today: day("2026-03-09", newYork), calendar: newYork) == 3)
    }
}
