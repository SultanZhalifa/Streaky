//
//  HabitDetailView.swift
//  Streaky
//

import SwiftUI
import SwiftData

/// One habit: its current streak, a few numbers, the last 12 weeks and a calendar.
struct HabitDetailView: View {
    @Environment(\.modelContext) private var modelContext
    let habit: Habit
    var onDelete: (() -> Void)? = nil

    @State private var isEditing = false

    private var isDoneToday: Bool { habit.isCompleted(on: .now) }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                hero
                numbers
                WeeklyChartView(habit: habit)
                Card {
                    MonthCalendarView(habit: habit)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        #if os(iOS)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        #else
        .navigationTitle(habit.name)
        #endif
        .toolbar {
            Button("Edit", systemImage: "pencil") { isEditing = true }
        }
        .sheet(isPresented: $isEditing) {
            HabitFormView(habit: habit, onDelete: onDelete)
        }
    }

    private var hero: some View {
        VStack(spacing: 16) {
            VStack(spacing: 8) {
                HabitIconView(icon: habit.icon, color: habit.color.color, size: 56)
                Text(habit.name)
                    .font(.title3.weight(.semibold))
                    .multilineTextAlignment(.center)
                if !habit.schedule.isEveryDay {
                    Text(habit.schedule.summary())
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            VStack(spacing: 0) {
                Text("\(habit.currentStreak)")
                    .font(.system(size: 64, weight: .bold, design: .rounded))
                    .contentTransition(.numericText())
                    .foregroundStyle(habit.currentStreak > 0 ? habit.color.color : .secondary)
                Text("day streak")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Current streak: \(habit.currentStreak) days")

            Button {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                    habit.toggle(on: .now, in: modelContext)
                }
            } label: {
                Label(isDoneToday ? "Done today" : "Mark as done",
                      systemImage: isDoneToday ? "checkmark" : "circle")
                    .font(.body.weight(.semibold))
                    .frame(maxWidth: 240)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .controlSize(.large)
            .tint(isDoneToday ? habit.color.color.opacity(0.18) : habit.color.color)
            .foregroundStyle(isDoneToday ? habit.color.color : .white)
            .sensoryFeedback(.success, trigger: isDoneToday) { _, done in done }
        }
        .padding(.top, 8)
    }

    private var numbers: some View {
        Card {
            HStack(spacing: 0) {
                NumberColumn(value: "\(habit.longestStreak)", label: "Best streak")
                Divider().frame(height: 32)
                NumberColumn(value: "\(habit.totalCompletions)", label: "Check-ins")
                Divider().frame(height: 32)
                NumberColumn(value: "\(monthPercentage)%", label: "This month")
            }
        }
    }

    /// Share of due days completed so far this month, counting today.
    private var monthPercentage: Int {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        guard let start = calendar.dateInterval(of: .month, for: today)?.start else { return 0 }
        let completed = habit.completedDays
        var due = 0, done = 0
        var day = start
        while day <= today {
            if habit.isDue(on: day) {
                due += 1
                if completed.contains(day) { done += 1 }
            }
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }
        guard due > 0 else { return 0 }
        return min(100, Int((Double(done) / Double(due) * 100).rounded()))
    }
}

/// A number with a small label under it.
struct NumberColumn: View {
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.title3.weight(.semibold))
                .fontDesign(.rounded)
                .monospacedDigit()
                .contentTransition(.numericText())
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

/// The one surface style used for grouped content.
struct Card<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

#if DEBUG
#Preview {
    NavigationStack {
        HabitDetailView(habit: PreviewData.firstHabit)
    }
    .modelContainer(PreviewData.container)
}
#endif
