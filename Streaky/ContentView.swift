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
                        Label("No habits yet", systemImage: "flame")
                    } description: {
                        Text("Add your first habit and start a streak.")
                    } actions: {
                        Button("Add Habit") { isAddingHabit = true }
                            .buttonStyle(.borderedProminent)
                    }
                } else {
                    habitList
                }
            }
            .navigationTitle("Streaky")
            #if os(macOS)
            .navigationSplitViewColumnWidth(min: 260, ideal: 300)
            #endif
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Add Habit", systemImage: "plus") { isAddingHabit = true }
                        .keyboardShortcut("n", modifiers: .command)
                }
                ToolbarItem {
                    Button("Statistics", systemImage: "chart.bar.xaxis") { isShowingStats = true }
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
                ContentUnavailableView("Select a habit", systemImage: "checklist",
                                       description: Text("Pick a habit to see its streak and history."))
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

    private var habitList: some View {
        List(selection: $selection) {
            Section {
                ForEach(habits) { habit in
                    NavigationLink(value: habit) {
                        HabitRowView(habit: habit)
                    }
                    .contextMenu {
                        Button("Edit", systemImage: "pencil") { habitToEdit = habit }
                        Button("Delete", systemImage: "trash", role: .destructive) { delete(habit) }
                    }
                }
                .onDelete(perform: deleteHabits)
                .onMove(perform: moveHabits)
            } header: {
                TodayProgressHeader(habits: habits)
            }
        }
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

    private func deleteHabits(at offsets: IndexSet) {
        for index in offsets {
            delete(habits[index])
        }
    }

    private func moveHabits(from source: IndexSet, to destination: Int) {
        var reordered = habits
        reordered.move(fromOffsets: source, toOffset: destination)
        for (index, habit) in reordered.enumerated() {
            habit.sortOrder = index
        }
    }
}

/// "3 of 5 done today" with a progress bar, shown above the list.
private struct TodayProgressHeader: View {
    let habits: [Habit]

    private var doneCount: Int { habits.filter { $0.isCompleted(on: .now) }.count }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(Date.now, format: .dateTime.weekday(.wide).day().month(.wide))
                Spacer()
                Text("\(doneCount)/\(habits.count) done")
                    .monospacedDigit()
            }
            ProgressView(value: Double(doneCount), total: Double(max(habits.count, 1)))
                .tint(doneCount == habits.count ? .green : .accentColor)
        }
        .padding(.bottom, 4)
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
