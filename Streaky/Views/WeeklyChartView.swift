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
                    y: .value("Days done", week.count),
                    width: .ratio(0.6)
                )
                .foregroundStyle(week.count > 0 ? habit.color.color : Color.secondary.opacity(0.2))
                .clipShape(Capsule())
            }
            .chartYScale(domain: 0...7)
            .chartYAxis {
                AxisMarks(position: .trailing, values: [0, 7]) { _ in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                        .foregroundStyle(Color.gray.opacity(0.25))
                    AxisValueLabel()
                        .foregroundStyle(Color.secondary)
                }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .month)) { _ in
                    AxisValueLabel(format: .dateTime.month(.abbreviated))
                        .foregroundStyle(Color.secondary)
                }
            }
            .frame(height: 140)
            .accessibilityLabel("Days done per week over the last 12 weeks")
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
