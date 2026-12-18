//
//  StreakyWidget.swift
//  StreakyWidget
//

import WidgetKit
import SwiftUI
import SwiftData
import AppIntents

// MARK: - Timeline

/// What the widget needs about one habit, copied out of SwiftData.
struct HabitSummary: Identifiable {
    let id: String
    let name: String
    let icon: String
    let color: Color
    let streak: Int
    let isDoneToday: Bool
}

struct StreakyEntry: TimelineEntry {
    let date: Date
    let habits: [HabitSummary]

    var doneCount: Int { habits.filter(\.isDoneToday).count }
    var bestStreak: Int { habits.map(\.streak).max() ?? 0 }
    var progress: Double { habits.isEmpty ? 0 : Double(doneCount) / Double(habits.count) }

    static let sample = StreakyEntry(date: .now, habits: [
        HabitSummary(id: "1", name: "Read 10 pages", icon: "book.fill", color: .orange, streak: 5, isDoneToday: true),
        HabitSummary(id: "2", name: "Workout", icon: "dumbbell.fill", color: .blue, streak: 2, isDoneToday: false),
        HabitSummary(id: "3", name: "Drink 2L water", icon: "drop.fill", color: .teal, streak: 3, isDoneToday: true),
        HabitSummary(id: "4", name: "Meditate", icon: "figure.mind.and.body", color: .purple, streak: 0, isDoneToday: false),
    ])
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> StreakyEntry { .sample }

    func getSnapshot(in context: Context, completion: @escaping (StreakyEntry) -> Void) {
        let entry = loadEntry()
        completion(context.isPreview && entry.habits.isEmpty ? .sample : entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<StreakyEntry>) -> Void) {
        // "Done today" resets at midnight, so refresh then.
        let midnight = Calendar.current.nextDate(after: .now, matching: DateComponents(hour: 0), matchingPolicy: .nextTime) ?? .now.addingTimeInterval(3600)
        completion(Timeline(entries: [loadEntry()], policy: .after(midnight)))
    }

    private func loadEntry() -> StreakyEntry {
        guard let container = SharedStore.shared else { return StreakyEntry(date: .now, habits: []) }
        let context = ModelContext(container)
        let descriptor = FetchDescriptor<Habit>(sortBy: [SortDescriptor(\.sortOrder), SortDescriptor(\.createdAt)])
        let habits = (try? context.fetch(descriptor)) ?? []
        return StreakyEntry(date: .now, habits: habits.map { habit in
            HabitSummary(
                id: habit.widgetID,
                name: habit.name,
                icon: habit.icon,
                color: habit.color.color,
                streak: habit.currentStreak,
                isDoneToday: habit.isCompleted(on: .now)
            )
        })
    }
}

// MARK: - Views

struct StreakyWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: StreakyEntry

    var body: some View {
        if entry.habits.isEmpty {
            EmptyWidgetView()
        } else if family == .systemSmall {
            SmallWidgetView(entry: entry)
        } else {
            MediumWidgetView(entry: entry)
        }
    }
}

/// Ring with today's progress, plus the best current streak.
private struct SmallWidgetView: View {
    let entry: StreakyEntry

    var body: some View {
        VStack(spacing: 8) {
            ProgressRing(progress: entry.progress) {
                VStack(spacing: 0) {
                    Text("\(entry.doneCount)/\(entry.habits.count)")
                        .font(.title2.bold())
                        .monospacedDigit()
                    Text("today")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 92, height: 92)

            BestStreakLabel(streak: entry.bestStreak)
        }
    }
}

/// The ring and streak on the left, up to four habits with check buttons on the right.
private struct MediumWidgetView: View {
    let entry: StreakyEntry

    var body: some View {
        HStack(spacing: 16) {
            VStack(spacing: 8) {
                ProgressRing(progress: entry.progress) {
                    Text("\(entry.doneCount)/\(entry.habits.count)")
                        .font(.headline.bold())
                        .monospacedDigit()
                }
                .frame(width: 72, height: 72)
                BestStreakLabel(streak: entry.bestStreak)
            }

            VStack(alignment: .leading, spacing: 6) {
                ForEach(entry.habits.prefix(4)) { habit in
                    HabitWidgetRow(habit: habit)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct HabitWidgetRow: View {
    let habit: HabitSummary

    var body: some View {
        HStack(spacing: 8) {
            HabitIconView(icon: habit.icon, color: habit.color, size: 22)
            VStack(alignment: .leading, spacing: 0) {
                Text(habit.name)
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                    .strikethrough(habit.isDoneToday, color: .secondary)
                    .foregroundStyle(habit.isDoneToday ? .secondary : .primary)
                Label("\(habit.streak)", systemImage: "flame.fill")
                    .font(.caption2)
                    .foregroundStyle(habit.streak > 0 ? habit.color : .secondary)
                    .labelStyle(.titleAndIcon)
            }
            Spacer(minLength: 4)
            Button(intent: ToggleHabitIntent(habitID: habit.id)) {
                Image(systemName: habit.isDoneToday ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(habit.isDoneToday ? habit.color : .secondary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(habit.isDoneToday ? "Mark \(habit.name) as not done" : "Mark \(habit.name) as done")
        }
    }
}

private struct ProgressRing<Label: View>: View {
    let progress: Double
    @ViewBuilder let label: Label

    var body: some View {
        ZStack {
            Circle().stroke(.quaternary, lineWidth: 9)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(progress >= 1 ? Color.green.gradient : Color.orange.gradient,
                        style: StrokeStyle(lineWidth: 9, lineCap: .round))
                .rotationEffect(.degrees(-90))
            label
        }
        .padding(4.5)
    }
}

private struct BestStreakLabel: View {
    let streak: Int

    var body: some View {
        Label(streak == 1 ? "1 day" : "\(streak) days", systemImage: "flame.fill")
            .font(.caption.weight(.semibold))
            .foregroundStyle(streak > 0 ? .orange : .secondary)
            .monospacedDigit()
    }
}

private struct EmptyWidgetView: View {
    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: "flame")
                .font(.title)
                .foregroundStyle(.orange)
            Text("Add a habit in Streaky")
                .font(.caption)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Widget

struct StreakyWidget: Widget {
    let kind = "StreakyWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            StreakyWidgetEntryView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Today's habits")
        .description("See today's progress and check off habits.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

#Preview(as: .systemSmall) {
    StreakyWidget()
} timeline: {
    StreakyEntry.sample
}

#Preview(as: .systemMedium) {
    StreakyWidget()
} timeline: {
    StreakyEntry.sample
}
