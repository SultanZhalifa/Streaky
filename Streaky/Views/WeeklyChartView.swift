//
//  WeeklyChartView.swift
//  Streaky
//

import SwiftUI
import Charts
import SwiftData

/// Check-ins per week for one habit over the last 12 weeks.
struct WeeklyChartView: View {
    let habit: Habit

    private struct Week: Identifiable {
        let start: Date
        let count: Int
        var id: Date { start }
    }

    private var weeks: [Week] {
        let calendar = Calendar.current
        let completed = habit.completedDays
        return (0..<12).reversed().compactMap { offset -> Week? in
            guard let date = calendar.date(byAdding: .weekOfYear, value: -offset, to: .now),
                  let interval = calendar.dateInterval(of: .weekOfYear, for: date) else { return nil }
            let count = completed.filter { interval.contains($0) && $0 < interval.end }.count
            return Week(start: interval.start, count: count)
        }
    }

    var body: some View {
        ChartCard(title: "Last 12 weeks") {
            Chart(weeks) { week in
                BarMark(
                    x: .value("Week", week.start, unit: .weekOfYear),
                    y: .value("Days done", week.count)
                )
                .foregroundStyle(habit.color.color.gradient)
                .cornerRadius(4)
            }
            .chartYScale(domain: 0...7)
            .chartYAxis {
                AxisMarks(values: [0, 7]) { value in
                    AxisGridLine()
                    AxisValueLabel()
                }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .month)) { _ in
                    AxisValueLabel(format: .dateTime.month(.abbreviated))
                }
            }
            .frame(height: 160)
        }
    }
}

#if DEBUG
#Preview {
    WeeklyChartView(habit: PreviewData.firstHabit)
        .padding()
        .modelContainer(PreviewData.container)
}
#endif
