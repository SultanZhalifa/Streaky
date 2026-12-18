//
//  ContentView.swift
//  Streaky
//
//  Created by Sultan Zhalifunnas Musyaffa on 19/12/26.
//

import SwiftUI
import SwiftData
import WidgetKit

struct ContentView: View {
    /// The saved habits couldn't be opened; the app is on a temporary store.
    var storeFailed = false

    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Query(sort: [SortDescriptor(\Habit.sortOrder), SortDescriptor(\Habit.createdAt)])
    private var habits: [Habit]

    @State private var selection: Habit?
    @State private var isAddingHabit = false
    @State private var habitToEdit: Habit?
    @State private var isShowingStats = false
    @State private var isShowingStoreError = false
    /// Changes at midnight (or when the app comes back on a new day) so
    /// "today", progress and checkmarks are redrawn.
    @State private var today = DayKey.key(for: .now)

    var body: some View {
        NavigationSplitView {
            Group { 
                if habits.isEmpty {
                    ContentUnavailableView {
                        Label("No habits yet", systemImage: "circle.dashed")
                    } description: {
                        Text("Add something small you want to do every day.")
                    } actions: {
                        Button("Add a Habit") { isAddingHabit = true }
                            .buttonStyle(.borderedProminent)
                    }
                } else {
                    habitList
                }
            }
            .navigationTitle("Today")
            #if os(macOS)
            .navigationSplitViewColumnWidth(min: 260, ideal: 300)
            #endif
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Add Habit", systemImage: "plus") { isAddingHabit = true }
                        .keyboardShortcut("n", modifiers: .command)
                }
                ToolbarItem {
                    Button("Statistics", systemImage: "chart.bar") { isShowingStats = true }
                        .disabled(habits.isEmpty)
                }
            }
            .sheet(isPresented: $isShowingStats) {
                StatsView()
            }
            .sheet(isPresented: $isAddingHabit) {
                HabitFormView(habit: nil)
            }
            .sheet(item: $habitToEdit) { habit in
                HabitFormView(habit: habit) { clearSelection(if: habit) }
            }
        } detail: {
            if let selection {
                HabitDetailView(habit: selection) { clearSelection(if: selection) }
                    .id(selection.persistentModelID)
            } else {
                ContentUnavailableView("No habit selected", systemImage: "checklist",
                                       description: Text("Choose a habit to see its streak and history."))
            }
        }
        .id(today)
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in refreshDay() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { refreshDay() }
        }
        .onAppear { isShowingStoreError = storeFailed }
        .alert("Couldn't open your habits", isPresented: $isShowingStoreError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Streaky is running with an empty list for now. Changes made now won't be kept. Restart the app to try again.")
        }
        #if DEBUG
        .task { applyDemoScreen() }
        #endif
    }

    #if DEBUG
    /// `-demoScreen detail` selects the first habit, `-demoScreen stats` opens Statistics.
    private func applyDemoScreen() {
        switch DemoMode.screen {
        case "detail": selection = habits.first
        case "stats": isShowingStats = true
        default: break
        }
    }
    #endif

    private var dueToday: [Habit] { habits.filter { $0.isDue(on: .now) } }
    private var notDueToday: [Habit] { habits.filter { !$0.isDue(on: .now) } }

    private var habitList: some View {
        List(selection: $selection) {
            Section {
                rows(for: dueToday)
            } header: {
                TodayProgressHeader(habits: dueToday)
            }

            if !notDueToday.isEmpty {
                Section("Not today") {
                    rows(for: notDueToday)
                }
            }
        }
    }

    private func rows(for group: [Habit]) -> some View {
        ForEach(group) { habit in
            NavigationLink(value: habit) {
                HabitRowView(habit: habit)
            }
            .contextMenu {
                Button("Edit", systemImage: "pencil") { habitToEdit = habit }
                Button("Delete", systemImage: "trash", role: .destructive) { delete(habit) }
            }
            .swipeActions(edge: .leading) {
                let done = habit.isCompleted(on: .now)
                Button(done ? "Undo" : "Done", systemImage: done ? "arrow.uturn.backward" : "checkmark") {
                    habit.toggle(on: .now, in: modelContext)
                }
                .tint(habit.color.color)
            }
            .swipeActions(edge: .trailing) {
                Button("Delete", systemImage: "trash", role: .destructive) { delete(habit) }
                Button("Edit", systemImage: "pencil") { habitToEdit = habit }
                    .tint(.gray)
            }
        }
        .onMove { source, destination in move(in: group, from: source, to: destination) }
    }

    // MARK: - Actions

    private func refreshDay() {
        let key = DayKey.key(for: .now)
        guard key != today else { return }
        today = key
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func clearSelection(if habit: Habit) {
        if selection?.persistentModelID == habit.persistentModelID {
            selection = nil
        }
    }

    private func delete(_ habit: Habit) {
        withAnimation {
            clearSelection(if: habit)
            ReminderScheduler.cancel(for: habit)
            modelContext.delete(habit)
        }
    }

    /// Reorders within one section. The other section's habits keep their
    /// places; the moved section's habits fill its slots in the new order.
    private func move(in group: [Habit], from source: IndexSet, to destination: Int) {
        var reordered = group
        reordered.move(fromOffsets: source, toOffset: destination)
        let ids = Set(group.map(\.persistentModelID))
        var queue = reordered.makeIterator()
        let all = habits.map { ids.contains($0.persistentModelID) ? (queue.next() ?? $0) : $0 }
        for (index, habit) in all.enumerated() {
            habit.sortOrder = index
        }
    }
}

/// Today's date, how many habits are done, and a thin progress bar.
private struct TodayProgressHeader: View {
    let habits: [Habit]

    private var doneCount: Int { habits.filter { $0.isCompleted(on: .now) }.count }
    private var allDone: Bool { !habits.isEmpty && doneCount == habits.count }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(Date.now, format: .dateTime.weekday(.wide).day().month(.wide))
                Spacer()
                Text(habits.isEmpty ? "Nothing due" : allDone ? "All done" : "\(doneCount) of \(habits.count)")
                    .monospacedDigit()
                    .contentTransition(.numericText())
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(.quaternary)
                    Capsule()
                        .fill(Color.accentColor)
                        .frame(width: proxy.size.width * Double(doneCount) / Double(max(habits.count, 1)))
                }
            }
            .frame(height: 4)
            .animation(.spring(response: 0.35, dampingFraction: 0.85), value: doneCount)
        }
        .textCase(nil)
        .padding(.bottom, 8)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(doneCount) of \(habits.count) habits done today")
    }
}

#if DEBUG
#Preview {
    ContentView()
        .modelContainer(PreviewData.container)
}

#Preview("Empty") {
    ContentView()
        .modelContainer(for: Habit.self, inMemory: true)
}
#endif
