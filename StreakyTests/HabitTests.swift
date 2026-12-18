//
//  HabitTests.swift
//  StreakyTests
//

import Foundation
import SwiftData
import Testing
@testable import Streaky

/// Uses an in-memory store, so nothing touches the real habits.
@MainActor
@Suite("Habits")
struct HabitTests {
    let context: ModelContext

    init() throws {
        let configuration = ModelConfiguration(schema: SharedStore.schema, isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: SharedStore.schema, configurations: [configuration])
        context = ModelContext(container)
    }

    private func makeHabit() -> Habit {
        let habit = Habit(name: "Read")
        context.insert(habit)
        return habit
    }

    @Test func toggleMarksAndUnmarksADay() throws {
        let habit = makeHabit()
        habit.toggle(on: .now, in: context)
        try context.save()
        #expect(habit.isCompleted(on: .now))

        habit.toggle(on: .now, in: context)
        try context.save()
        #expect(!habit.isCompleted(on: .now))
        #expect(try context.fetchCount(FetchDescriptor<HabitLog>()) == 0)
    }

    @Test func toggleOffRemovesDuplicateLogs() throws {
        let habit = makeHabit()
        for _ in 0..<2 {
            let log = HabitLog(date: .now)
            context.insert(log)
            log.habit = habit
        }
        try context.save()

        habit.toggle(on: .now, in: context)
        try context.save()
        #expect(!habit.isCompleted(on: .now))
        #expect(try context.fetchCount(FetchDescriptor<HabitLog>()) == 0)
    }

    @Test func normalizeFillsDayKeysAndDropsDuplicates() throws {
        let habit = makeHabit()
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        for date in [today, today.addingTimeInterval(3600), calendar.date(byAdding: .day, value: -1, to: today)!] {
            let log = HabitLog(date: date)
            log.dayKey = ""   // as saved by older versions
            context.insert(log)
            log.habit = habit
        }
        try context.save()

        #expect(habit.normalizeLogs(in: context))
        try context.save()
        let logs = try context.fetch(FetchDescriptor<HabitLog>())
        #expect(logs.count == 2)
        #expect(logs.allSatisfy { !$0.dayKey.isEmpty })
        #expect(!habit.normalizeLogs(in: context))
    }

    @Test func streakUsesTheHabitsSchedule() throws {
        let habit = makeHabit()
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)!
        let twoDaysAgo = calendar.date(byAdding: .day, value: -2, to: today)!
        habit.toggle(on: twoDaysAgo, in: context)
        try context.save()

        // Every day: yesterday was missed.
        #expect(habit.currentStreak == 0)

        // Only due on the day two days ago: yesterday was an off day.
        let weekday = calendar.component(.weekday, from: twoDaysAgo)
        habit.schedule = Schedule(mask: 1 << (weekday - 1))
        #expect(habit.isDue(on: twoDaysAgo))
        #expect(!habit.isDue(on: yesterday))
        #expect(habit.currentStreak == 1)
    }

    @Test func widgetIDRoundTrips() throws {
        let habit = makeHabit()
        try context.save()
        let id = try #require(Habit.persistentID(fromWidgetID: habit.widgetID))
        #expect(id == habit.persistentModelID)
        #expect(Habit.persistentID(fromWidgetID: "not base64!") == nil)
    }
}

@MainActor
@Suite("Statistics")
struct StatsSnapshotTests {
    let context: ModelContext

    init() throws {
        let configuration = ModelConfiguration(schema: SharedStore.schema, isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: SharedStore.schema, configurations: [configuration])
        context = ModelContext(container)
    }

    @Test func countsCheckInsRatesAndPerfectDays() throws {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let weekAgo = calendar.date(byAdding: .day, value: -30, to: today)!

        let read = Habit(name: "Read")
        let walk = Habit(name: "Walk")
        for habit in [read, walk] {
            habit.createdAt = weekAgo
            context.insert(habit)
        }
        // Read: every day of the last 7. Walk: today only.
        for offset in 0..<7 {
            read.toggle(on: calendar.date(byAdding: .day, value: -offset, to: today)!, in: context)
        }
        walk.toggle(on: today, in: context)
        try context.save()

        let stats = StatsSnapshot(habits: [read, walk], range: .week, today: .now, calendar: calendar)
        #expect(stats.totalCheckIns == 8)
        #expect(stats.perfectDays == 1)
        #expect(stats.rates.first { $0.name == "Read" }?.rate == 1)
        #expect(abs((stats.rates.first { $0.name == "Walk" }?.rate ?? 0) - 1.0 / 7) < 0.0001)
        #expect(stats.daily.count == 7)
    }

    @Test func offDaysDontLowerTheRate() throws {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let habit = Habit(name: "Gym")
        habit.createdAt = calendar.date(byAdding: .day, value: -30, to: today)!
        habit.schedule = Schedule(mask: 1 << (calendar.component(.weekday, from: today) - 1))   // due on today's weekday only
        context.insert(habit)
        habit.toggle(on: today, in: context)
        try context.save()

        let stats = StatsSnapshot(habits: [habit], range: .week, today: .now, calendar: calendar)
        #expect(stats.rates.first?.rate == 1)
        #expect(stats.perfectDays == 1)
    }
}
