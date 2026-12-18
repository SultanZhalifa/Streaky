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

    /// Four sample habits with about two weeks of check-ins.
    static func insertSamples(into context: ModelContext) {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)

        let samples: [(String, String, HabitColor, [Int])] = [
            ("Read 10 pages", "book.fill", .orange, [0, 1, 2, 3, 4, 7, 8, 9, 10, 11, 12, 13, 14]),
            ("Workout", "dumbbell.fill", .blue, [1, 2, 4, 6, 8, 9, 10]),
            ("Drink 2L water", "drop.fill", .teal, [0, 1, 2]),
            ("Meditate", "figure.mind.and.body", .purple, [])
        ]

        for (index, sample) in samples.enumerated() {
            let habit = Habit(name: sample.0, icon: sample.1, color: sample.2, sortOrder: index)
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
