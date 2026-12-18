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

            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(Array(weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                    Text(symbol)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }

                ForEach(Array(daysInMonth.enumerated()), id: \.offset) { _, day in
                    if let day {
                        dayCell(day, isDone: completed.contains(day))
                    } else {
                        Color.clear.frame(height: 36)
                    }
                }
            }
        }
    }

    private var header: some View {
        HStack {
            Text(month, format: .dateTime.month(.wide).year())
                .font(.headline)
            Spacer()
            Button { shiftMonth(by: -1) } label: { Image(systemName: "chevron.left") }
                .accessibilityLabel("Previous month")
            Button { shiftMonth(by: 1) } label: { Image(systemName: "chevron.right") }
                .accessibilityLabel("Next month")
                .disabled(isCurrentMonth)
        }
        .buttonStyle(.borderless)
    }

    private func dayCell(_ day: Date, isDone: Bool) -> some View {
        let isToday = calendar.isDateInToday(day)
        let isFuture = day > calendar.startOfDay(for: .now)

        return Text(day, format: .dateTime.day())
            .font(.callout.weight(isToday ? .bold : .regular))
            .frame(maxWidth: .infinity, minHeight: 36)
            .foregroundStyle(isDone ? Color.white : (isFuture ? Color.secondary.opacity(0.5) : Color.primary))
            .background {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isDone ? AnyShapeStyle(habit.color.color.gradient) : AnyShapeStyle(.quaternary.opacity(0.5)))
            }
            .overlay {
                if isToday {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(habit.color.color, lineWidth: 2)
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                guard !isFuture else { return }
                withAnimation(.snappy) { habit.toggle(on: day, in: modelContext) }
            }
            .accessibilityLabel(Text(day, format: .dateTime.day().month(.wide)))
            .accessibilityValue(isDone ? "Done" : "Not done")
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
