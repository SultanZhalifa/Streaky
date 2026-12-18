//
//  PreviewData.swift
//  Streaky
//

import Foundation
import SwiftData

#if DEBUG
/// In-memory sample data for SwiftUI previews, demo screenshots and the
/// simulator. Not compiled into release builds.
enum PreviewData {
    static let container: ModelContainer = {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try! ModelContainer(for: Habit.self, HabitLog.self, configurations: configuration)
        insertSamples(into: container.mainContext)
        return container
    }()

    /// Four sample habits with about two weeks of check-ins. Workout is
    /// Mon/Wed/Fri only, to show a habit with a schedule.
    static func insertSamples(into context: ModelContext) {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)

        let samples: [(String, String, HabitColor, [Int])] = [
            ("Read 10 pages", "book.fill", .orange, [0, 1, 2, 3, 4, 7, 8, 9, 10, 11, 12, 13, 14]),
            ("Workout", "dumbbell.fill", .blue, workoutOffsets(today: today, calendar: calendar)),
            ("Drink 2L water", "drop.fill", .teal, [0, 1, 2]),
            ("Meditate", "figure.mind.and.body", .purple, [])
        ]

        for (index, sample) in samples.enumerated() {
            let habit = Habit(name: sample.0, icon: sample.1, color: sample.2, sortOrder: index)
            if sample.0 == "Workout" { habit.schedule = workoutSchedule }
            habit.createdAt = calendar.date(byAdding: .day, value: -30, to: today) ?? today
            context.insert(habit)
            for offset in sample.3 {
                guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { continue }
                let log = HabitLog(date: day)
                context.insert(log)
                log.habit = habit
            }
        }
    }

    private static let workoutSchedule = Schedule(mask: (1 << 1) | (1 << 3) | (1 << 5))

    /// Every Mon/Wed/Fri of the last three weeks, except today.
    private static func workoutOffsets(today: Date, calendar: Calendar) -> [Int] {
        (1...21).filter { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { return false }
            return workoutSchedule.isDue(on: day, calendar: calendar)
        }
    }

    static var firstHabit: Habit {
        let descriptor = FetchDescriptor<Habit>(sortBy: [SortDescriptor(\.sortOrder)])
        return try! container.mainContext.fetch(descriptor).first!
    }
}
#endif

#if DEBUG
/// Launch arguments used to capture README screenshots with sample data.
enum DemoMode {
    static var isEnabled: Bool { ProcessInfo.processInfo.arguments.contains("-demo") }
    static var screen: String? { UserDefaults.standard.string(forKey: "demoScreen") }
    /// `-seedDemoData` fills an empty store with the sample habits (simulator screenshots of the widget).
    static var seedsStore: Bool { ProcessInfo.processInfo.arguments.contains("-seedDemoData") }
}
#endif
