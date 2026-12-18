//
//  ToggleHabitIntent.swift
//  Streaky
//

import AppIntents
import SwiftData

/// Checks a habit off for today (or undoes it) straight from the widget.
struct ToggleHabitIntent: AppIntent {
    static let title: LocalizedStringResource = "Toggle Habit"
    static let description = IntentDescription("Marks a habit as done today, or undoes it.")
    static let isDiscoverable = false

    @Parameter(title: "Habit")
    var habitID: String

    init() {}

    init(habitID: String) {
        self.habitID = habitID
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        guard let container = SharedStore.shared else { return .result() }
        let context = ModelContext(container)
        if let id = Habit.persistentID(fromWidgetID: habitID),
           let habit = context.model(for: id) as? Habit {
            habit.toggle(on: .now, in: context)
            try context.save()
        }
        // WidgetKit reloads the widget's timeline itself after a button's intent runs.
        return .result()
    }
}

extension Habit {
    /// A stable string for the habit's identity that can travel through an App Intent.
    var widgetID: String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        return (try? encoder.encode(persistentModelID))?.base64EncodedString() ?? ""
    }

    static func persistentID(fromWidgetID widgetID: String) -> PersistentIdentifier? {
        guard let data = Data(base64Encoded: widgetID) else { return nil }
        return try? JSONDecoder().decode(PersistentIdentifier.self, from: data)
    }
}
