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

/// Today's progress as a ring, plus the best current streak.
private struct SmallWidgetView: View {
    let entry: StreakyEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ProgressRing(progress: entry.progress)
                .frame(width: 44, height: 44)
            Spacer(minLength: 8)
            Text("\(entry.doneCount) of \(entry.habits.count)")
                .font(.system(.title2, design: .rounded).weight(.semibold))
                .monospacedDigit()
            Text(entry.progress >= 1 ? "All done today" : "done today")
                .font(.caption)
                .foregroundStyle(.secondary)
            if entry.bestStreak > 0 {
                Text("Best streak \(entry.bestStreak)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

/// Progress on the left, up to four habits with check buttons on the right.
private struct MediumWidgetView: View {
    let entry: StreakyEntry

    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 0) {
                ProgressRing(progress: entry.progress)
                    .frame(width: 44, height: 44)
                Spacer(minLength: 8)
                Text("\(entry.doneCount) of \(entry.habits.count)")
                    .font(.system(.title3, design: .rounded).weight(.semibold))
                    .monospacedDigit()
                Text("today")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(width: 72, alignment: .leading)
            .frame(maxHeight: .infinity, alignment: .leading)

            VStack(alignment: .leading, spacing: 4) {
                ForEach(entry.habits.prefix(4)) { habit in
                    HabitWidgetRow(habit: habit)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        }
    }
}

private struct HabitWidgetRow: View {
    let habit: HabitSummary

    var body: some View {
        Button(intent: ToggleHabitIntent(habitID: habit.id)) {
            HStack(spacing: 8) {
                HabitIconView(icon: habit.icon, color: habit.color, size: 24)
                Text(habit.name)
                    .font(.footnote.weight(.medium))
                    .lineLimit(1)
                Spacer(minLength: 4)
                CheckCircle(isDone: habit.isDoneToday, color: habit.color, size: 20)
            }
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(habit.name)
        .accessibilityValue(habit.isDoneToday ? "Done today" : "Not done today")
    }
}

private struct ProgressRing: View {
    let progress: Double

    var body: some View {
        ZStack {
            Circle().stroke(Color.gray.opacity(0.2), lineWidth: 5)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(Color.streakyOrange, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .padding(2.5)
        .accessibilityHidden(true)
    }
}

private struct EmptyWidgetView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ProgressRing(progress: 0)
                .frame(width: 44, height: 44)
            Spacer(minLength: 8)
            Text("No habits yet")
                .font(.subheadline.weight(.semibold))
            Text("Add one in Streaky.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

// MARK: - Widget

struct StreakyWidget: Widget {
    let kind = "StreakyWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            StreakyWidgetEntryView(entry: entry)
                .containerBackground(.background, for: .widget)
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
