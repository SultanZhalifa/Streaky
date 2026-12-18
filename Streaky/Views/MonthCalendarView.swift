//
//  MonthCalendarView.swift
//  Streaky
//

import SwiftUI
import SwiftData

/// A month grid that highlights completed days. Tap a past day to fix a
/// missed check-in.
struct MonthCalendarView: View {
    @Environment(\.modelContext) private var modelContext
    let habit: Habit

    @State private var month: Date = Calendar.current.startOfDay(for: .now)

    private let calendar = Calendar.current
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)

    var body: some View {
        let completed = habit.completedDays

        VStack(spacing: 12) {
            header

            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(Array(weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                    Text(symbol)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.tertiary)
                }

                ForEach(Array(daysInMonth.enumerated()), id: \.offset) { _, day in
                    if let day {
                        dayCell(day, isDone: completed.contains(day))
                    } else {
                        Color.clear.frame(height: 38)
                    }
                }
            }
        }
    }

    private var header: some View {
        HStack {
            Text(month, format: .dateTime.month(.wide).year())
                .font(.headline)
                .contentTransition(.numericText())
            Spacer()
            Button { shiftMonth(by: -1) } label: { Image(systemName: "chevron.left") }
                .accessibilityLabel("Previous month")
            Button { shiftMonth(by: 1) } label: { Image(systemName: "chevron.right") }
                .accessibilityLabel("Next month")
                .disabled(isCurrentMonth)
        }
        .buttonStyle(.borderless)
        .tint(.secondary)
    }

    private func dayCell(_ day: Date, isDone: Bool) -> some View {
        let isToday = calendar.isDateInToday(day)
        let isFuture = day > calendar.startOfDay(for: .now)
        let isDue = habit.isDue(on: day)
        let color = habit.color.color

        return Text(day, format: .dateTime.day())
            .font(.callout.weight(isToday || isDone ? .semibold : .regular))
            .monospacedDigit()
            .foregroundStyle(isDone ? Color.white : (isFuture || !isDue ? Color.secondary.opacity(0.4) : Color.primary))
            .frame(width: 34, height: 34)
            .background {
                if isDone {
                    Circle().fill(color)
                } else if isToday {
                    Circle().strokeBorder(color, lineWidth: 1.5)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 38)
            .contentShape(Rectangle())
            .onTapGesture {
                guard !isFuture else { return }
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                    habit.toggle(on: day, in: modelContext)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(day, format: .dateTime.weekday(.wide).day().month(.wide)))
            .accessibilityValue(isDone ? "Done" : "Not done")
            .accessibilityAddTraits(isFuture ? [] : .isButton)
    }

    // MARK: - Date helpers

    private var isCurrentMonth: Bool {
        calendar.isDate(month, equalTo: .now, toGranularity: .month)
    }

    private func shiftMonth(by value: Int) {
        if let newMonth = calendar.date(byAdding: .month, value: value, to: month) {
            withAnimation { month = newMonth }
        }
    }

    /// Short weekday names, starting from the user's first weekday.
    private var weekdaySymbols: [String] {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let first = calendar.firstWeekday - 1
        return Array(symbols[first...] + symbols[..<first])
    }

    /// The days of the shown month, padded with `nil` so day 1 lands on
    /// the right weekday column.
    private var daysInMonth: [Date?] {
        guard let interval = calendar.dateInterval(of: .month, for: month),
              let range = calendar.range(of: .day, in: .month, for: interval.start) else { return [] }

        let firstWeekday = calendar.component(.weekday, from: interval.start)
        let leadingBlanks = (firstWeekday - calendar.firstWeekday + 7) % 7
        let days: [Date?] = range.compactMap { offset in
            calendar.date(byAdding: .day, value: offset - 1, to: interval.start)
        }
        return Array(repeating: nil, count: leadingBlanks) + days
    }
}

#if DEBUG
#Preview {
    MonthCalendarView(habit: PreviewData.firstHabit)
        .padding()
        .modelContainer(PreviewData.container)
}
#endif
