//
//  HabitRowView.swift
//  Streaky
//

import SwiftUI
import SwiftData

/// One habit in the list: icon, name, streak and a check button for today.
struct HabitRowView: View {
    @Environment(\.modelContext) private var modelContext
    let habit: Habit

    private var isDoneToday: Bool { habit.isCompleted(on: .now) }

    var body: some View {
        HStack(spacing: 12) {
            HabitIconView(icon: habit.icon, color: habit.color.color)

            VStack(alignment: .leading, spacing: 2) {
                Text(habit.name)
                    .font(.body.weight(.medium))
                    .lineLimit(2)
                if let detailText {
                    Text(detailText)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer(minLength: 8)

            Button {
                habit.toggle(on: .now, in: modelContext)
            } label: {
                CheckCircle(isDone: isDoneToday, color: habit.color.color)
                    .padding(8)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .sensoryFeedback(.success, trigger: isDoneToday) { _, done in done }
            .accessibilityLabel(habit.name)
            .accessibilityValue(isDoneToday ? "Done today" : "Not done today")
            .accessibilityHint(isDoneToday ? "Double-tap to undo" : "Double-tap to mark as done")
        }
        .padding(.vertical, 4)
    }

    /// The streak, or for a habit that isn't due today, the days it is due.
    private var detailText: String? {
        if !habit.isDue(on: .now) { return habit.schedule.summary() }
        let streak = habit.currentStreak
        guard streak > 0 else { return nil }
        return streak == 1 ? "1-day streak" : "\(streak)-day streak"
    }
}

#if DEBUG
#Preview {
    let container = PreviewData.container
    let habits = (try? container.mainContext.fetch(FetchDescriptor<Habit>())) ?? []
    return List(habits) { HabitRowView(habit: $0) }
        .modelContainer(container)
}
#endif
