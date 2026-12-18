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
                    .font(.headline)
                    .strikethrough(isDoneToday, color: .secondary)
                    .foregroundStyle(isDoneToday ? .secondary : .primary)

                Label(streakText, systemImage: "flame.fill")
                    .font(.caption)
                    .foregroundStyle(habit.currentStreak > 0 ? habit.color.color : .secondary)
            }

            Spacer()

            Button {
                withAnimation(.snappy) {
                    habit.toggle(on: .now, in: modelContext)
                }
            } label: {
                Image(systemName: isDoneToday ? "checkmark.circle.fill" : "circle")
                    .font(.title)
                    .foregroundStyle(isDoneToday ? habit.color.color : .secondary)
                    .contentTransition(.symbolEffect(.replace))
            }
            .buttonStyle(.borderless)
            .sensoryFeedback(.success, trigger: isDoneToday) { _, done in done }
            .accessibilityLabel(isDoneToday ? "Mark \(habit.name) as not done" : "Mark \(habit.name) as done")
        }
        .padding(.vertical, 4)
    }

    private var streakText: String {
        let streak = habit.currentStreak
        return streak == 1 ? "1 day streak" : "\(streak) day streak"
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
