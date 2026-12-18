//
//  HabitDetailView.swift
//  Streaky
//

import SwiftUI
import SwiftData

/// Stats and calendar history for one habit.
struct HabitDetailView: View {
    @Environment(\.modelContext) private var modelContext
    let habit: Habit
    var onDelete: (() -> Void)? = nil

    @State private var isEditing = false

    private var isDoneToday: Bool { habit.isCompleted(on: .now) }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                header

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    StatCard(title: "Current streak", value: "\(habit.currentStreak)", unit: "days", icon: "flame.fill", color: habit.color.color)
                    StatCard(title: "Longest streak", value: "\(habit.longestStreak)", unit: "days", icon: "trophy.fill", color: .yellow)
                    StatCard(title: "Total check-ins", value: "\(habit.totalCompletions)", unit: "times", icon: "checkmark.circle.fill", color: .green)
                    StatCard(title: "This month", value: "\(monthPercentage)%", unit: "done", icon: "calendar", color: .blue)
                }

                WeeklyChartView(habit: habit)

                MonthCalendarView(habit: habit)
                    .padding()
                    .background(.background.secondary, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .padding()
            .frame(maxWidth: 600)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle(habit.name)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            Button("Edit", systemImage: "pencil") { isEditing = true }
        }
        .sheet(isPresented: $isEditing) {
            HabitFormView(habit: habit, onDelete: onDelete)
        }
    }

    private var header: some View {
        VStack(spacing: 12) {
            HabitIconView(icon: habit.icon, color: habit.color.color, size: 80)
            Text(habit.name)
                .font(.title2.bold())
                .multilineTextAlignment(.center)

            Button {
                withAnimation(.snappy) { habit.toggle(on: .now, in: modelContext) }
            } label: {
                Label(isDoneToday ? "Done today" : "Mark done today",
                      systemImage: isDoneToday ? "checkmark.circle.fill" : "circle")
                    .frame(maxWidth: 260)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .tint(isDoneToday ? Color.gray : habit.color.color)
            .sensoryFeedback(.success, trigger: isDoneToday) { _, done in done }
        }
    }

    /// Share of days completed so far this month, counting today.
    private var monthPercentage: Int {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        guard let start = calendar.dateInterval(of: .month, for: today)?.start else { return 0 }
        let elapsedDays = (calendar.dateComponents([.day], from: start, to: today).day ?? 0) + 1
        let doneDays = habit.completedDays.filter { $0 >= start && $0 <= today }.count
        return Int((Double(doneDays) / Double(elapsedDays) * 100).rounded())
    }
}

/// A small tile showing one number.
private struct StatCard: View {
    let title: String
    let value: String
    let unit: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: icon)
                .font(.caption.weight(.semibold))
                .foregroundStyle(color)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value)
                    .font(.title.bold())
                    .contentTransition(.numericText())
                Text(unit)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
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
