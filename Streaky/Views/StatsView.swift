//
//  StatsView.swift
//  Streaky
//

import SwiftUI
import SwiftData
import Charts

/// Overview of all habits: daily check-ins and completion rate per habit.
struct StatsView: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: [SortDescriptor(\Habit.sortOrder), SortDescriptor(\Habit.createdAt)])
    private var habits: [Habit]

    @State private var range: StatsRange = .week

    var body: some View {
        let stats = StatsSnapshot(habits: habits, range: range)

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Picker("Range", selection: $range.animation()) {
                        ForEach(StatsRange.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()

                    Card {
                        HStack(spacing: 0) {
                            NumberColumn(value: "\(stats.totalCheckIns)", label: "Check-ins")
                            Divider().frame(height: 32)
                            NumberColumn(value: "\(stats.perfectDays)", label: "Perfect days")
                            Divider().frame(height: 32)
                            NumberColumn(value: "\(Int((stats.averageRate * 100).rounded()))%", label: "Average")
                        }
                    }

                    ChartCard(title: "Check-ins per day") {
                        Chart(stats.daily) { day in
                            BarMark(
                                x: .value("Day", day.date, unit: .day),
                                y: .value("Check-ins", day.count),
                                width: .ratio(0.5)
                            )
                            .foregroundStyle(day.count > 0 ? Color.accentColor : Color.secondary.opacity(0.2))
                            .clipShape(Capsule())
                        }
                        .chartYScale(domain: 0...max(habits.count, 1))
                        .chartYAxis {
                            AxisMarks(position: .trailing) { _ in
                                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                                    .foregroundStyle(Color.gray.opacity(0.25))
                                AxisValueLabel()
                                    .foregroundStyle(Color.secondary)
                            }
                        }
                        .chartXAxis {
                            AxisMarks(values: range == .week ? .stride(by: .day) : .automatic) { _ in
                                AxisValueLabel(format: range == .week ? .dateTime.weekday(.narrow) : .dateTime.day().month(.abbreviated), centered: range == .week)
                                    .foregroundStyle(Color.secondary)
                            }
                        }
                        .frame(height: 180)
                    }

                    ChartCard(title: "Completion rate") {
                        if stats.rates.isEmpty {
                            Text("Add a habit to see its completion rate.")
                                .foregroundStyle(Color.secondary)
                        } else {
                            VStack(spacing: 16) {
                                ForEach(stats.rates) { item in
                                    RateRow(item: item)
                                }
                            }
                        }
                    }
                }
                .padding()
                .frame(maxWidth: 700)
                .frame(maxWidth: .infinity)
            }
            .navigationTitle("Statistics")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 520, minHeight: 620)
        #endif
    }
}

// MARK: - Data

enum StatsRange: Int, CaseIterable, Identifiable {
    case week = 7, month = 30, quarter = 90

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .week: "7 days"
        case .month: "30 days"
        case .quarter: "90 days"
        }
    }
}

/// Everything the stats screen shows, computed once per render.
struct StatsSnapshot {
    struct Day: Identifiable {
        let date: Date
        let count: Int
        var id: Date { date }
    }

    struct Rate: Identifiable {
        let id: PersistentIdentifier
        let name: String
        let icon: String
        let color: Color
        let rate: Double
    }

    let daily: [Day]
    let rates: [Rate]
    let totalCheckIns: Int
    let perfectDays: Int
    let averageRate: Double

    init(habits: [Habit], range: StatsRange, today: Date = .now, calendar: Calendar = .current) {
        let end = calendar.startOfDay(for: today)
        let days: [Date] = (0..<range.rawValue).reversed().compactMap {
            calendar.date(byAdding: .day, value: -$0, to: end)
        }
        let start = days.first ?? end
        let completedSets = habits.map(\.completedDays)

        daily = days.map { day in
            Day(date: day, count: completedSets.filter { $0.contains(day) }.count)
        }
        totalCheckIns = daily.reduce(0) { $0 + $1.count }
        // A perfect day: every habit due that day was done (days with nothing due don't count).
        perfectDays = days.filter { day in
            let due = zip(habits, completedSets).filter { habit, _ in
                habit.isDue(on: day) && calendar.startOfDay(for: habit.createdAt) <= day
            }
            return !due.isEmpty && due.allSatisfy { $0.1.contains(day) }
        }.count

        rates = zip(habits, completedSets).map { habit, completed in
            // Only count days since the habit was created.
            let firstDay = max(start, calendar.startOfDay(for: habit.createdAt))
            let dueDays = days.filter { $0 >= firstDay && habit.isDue(on: $0) }
            let possible = dueDays.count
            let done = dueDays.filter { completed.contains($0) }.count
            return Rate(
                id: habit.persistentModelID,
                name: habit.name,
                icon: habit.icon,
                color: habit.color.color,
                rate: min(1, Double(done) / Double(max(possible, 1)))
            )
        }
        averageRate = rates.isEmpty ? 0 : rates.map(\.rate).reduce(0, +) / Double(rates.count)
    }
}

// MARK: - Building blocks

/// One habit's completion rate: icon and name, a bar, and the percentage.
private struct RateRow: View {
    let item: StatsSnapshot.Rate

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                HabitIconView(icon: item.icon, color: item.color, size: 24)
                Text(item.name)
                    .font(.subheadline)
                    .lineLimit(1)
                Spacer(minLength: 8)
                Text(item.rate, format: .percent.precision(.fractionLength(0)))
                    .font(.subheadline.weight(.medium))
                    .fontDesign(.rounded)
                    .monospacedDigit()
                    .foregroundStyle(Color.secondary)
            }
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(.quaternary)
                    Capsule()
                        .fill(item.color)
                        .frame(width: proxy.size.width * item.rate)
                }
            }
            .frame(height: 6)
        }
        .accessibilityElement(children: .combine)
    }
}

struct ChartCard<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 16) {
                Text(title)
                    .font(.headline)
                content
            }
        }
    }
}

#if DEBUG
#Preview {
    StatsView()
        .modelContainer(PreviewData.container)
}
#endif
