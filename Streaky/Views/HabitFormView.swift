//
//  HabitFormView.swift
//  Streaky
//

import SwiftUI
import SwiftData

/// Sheet for creating a new habit or editing an existing one.
struct HabitFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    /// `nil` means we are creating a new habit.
    let habit: Habit?
    var onDelete: (() -> Void)? = nil

    @State private var name = ""
    @State private var icon = "star.fill"
    @State private var color: HabitColor = .orange
    @State private var schedule = Schedule.everyDay
    @State private var reminderEnabled = false
    @State private var reminderTime = Habit.defaultReminderTime
    @State private var confirmingDelete = false
    @State private var notificationsDenied = false

    private static let maxNameLength = 40

    private var isEditing: Bool { habit != nil }
    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 12) {
                        HabitIconView(icon: icon, color: color.color, size: 44)
                        TextField("Name", text: $name, prompt: Text("Read 10 pages"))
                            .font(.body.weight(.medium))
                            .onChange(of: name) { _, newValue in
                                if newValue.count > Self.maxNameLength {
                                    name = String(newValue.prefix(Self.maxNameLength))
                                }
                            }
                    }
                    .padding(.vertical, 4)
                }

                Section("Color") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 16) {
                        ForEach(HabitColor.allCases) { option in
                            Circle()
                                .fill(option.color)
                                .frame(width: 26, height: 26)
                                .padding(4)
                                .overlay {
                                    Circle()
                                        .strokeBorder(option.color, lineWidth: 2)
                                        .opacity(option == color ? 1 : 0)
                                }
                                .contentShape(Circle())
                                .onTapGesture { withAnimation(.snappy) { color = option } }
                                .accessibilityLabel(option.rawValue.capitalized)
                                .accessibilityAddTraits(option == color ? [.isButton, .isSelected] : .isButton)
                        }
                    }
                    .padding(.vertical, 8)
                }

                Section("Icon") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 8) {
                        ForEach(HabitIcon.all, id: \.self) { symbol in
                            Image(systemName: symbol)
                                .font(.system(size: 17, weight: .medium))
                                .frame(width: 40, height: 40)
                                .foregroundStyle(symbol == icon ? color.color : .secondary)
                                .background(
                                    color.color.opacity(symbol == icon ? 0.15 : 0),
                                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                                )
                                .contentShape(Rectangle())
                                .onTapGesture { withAnimation(.snappy) { icon = symbol } }
                                .accessibilityLabel(symbol.replacingOccurrences(of: ".fill", with: "").replacingOccurrences(of: ".", with: " "))
                                .accessibilityAddTraits(symbol == icon ? [.isButton, .isSelected] : .isButton)
                        }
                    }
                    .padding(.vertical, 8)
                }

                Section {
                    WeekdayPicker(schedule: $schedule, color: color.color)
                        .padding(.vertical, 4)
                } header: {
                    Text("Repeat")
                } footer: {
                    Text(schedule.summary())
                }

                Section {
                    Toggle("Reminder", isOn: $reminderEnabled.animation())
                        .onChange(of: reminderEnabled) { _, isOn in
                            guard isOn else { return }
                            Task { notificationsDenied = !(await ReminderScheduler.requestAuthorization()) }
                        }
                    if reminderEnabled {
                        DatePicker("Time", selection: $reminderTime, displayedComponents: .hourAndMinute)
                    }
                } header: {
                    Text("Reminder")
                } footer: {
                    if reminderEnabled && notificationsDenied {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Notifications are off for Streaky, so this reminder won't show.")
                            Button("Open Settings", action: openNotificationSettings)
                                .font(.footnote.weight(.semibold))
                        }
                    } else if reminderEnabled {
                        Text(schedule.isEveryDay
                             ? "A notification every day at this time."
                             : "A notification at this time on the days above.")
                    }
                }

                if isEditing {
                    Section {
                        Button("Delete Habit", role: .destructive) {
                            confirmingDelete = true
                        }
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle(isEditing ? "Edit Habit" : "New Habit")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(trimmedName.isEmpty)
                }
            }
            .confirmationDialog("Delete this habit?", isPresented: $confirmingDelete, titleVisibility: .visible) {
                Button("Delete", role: .destructive, action: delete)
            } message: {
                Text("Its whole history and streak will be removed.")
            }
            .onAppear(perform: load)
            .task { notificationsDenied = await ReminderScheduler.isDenied() }
        }
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 520)
        #endif
    }

    private func load() {
        guard let habit else { return }
        name = habit.name
        icon = habit.icon
        color = habit.color
        schedule = habit.schedule
        reminderEnabled = habit.reminderEnabled
        reminderTime = habit.reminderTime
    }

    private func save() {
        let target: Habit
        if let habit {
            target = habit
            target.name = trimmedName
            target.icon = icon
            target.color = color
        } else {
            // After the last habit, even if earlier ones were deleted.
            var last = FetchDescriptor<Habit>(sortBy: [SortDescriptor(\.sortOrder, order: .reverse)])
            last.fetchLimit = 1
            let nextOrder = ((try? modelContext.fetch(last))?.first?.sortOrder ?? -1) + 1
            target = Habit(name: trimmedName, icon: icon, color: color, sortOrder: nextOrder)
            modelContext.insert(target)
        }

        target.schedule = schedule.isEveryDay ? .everyDay : schedule
        target.reminderEnabled = reminderEnabled
        target.reminderTime = reminderTime
        if reminderEnabled && target.reminderID.isEmpty {
            target.reminderID = UUID().uuidString
        }
        ReminderScheduler.update(for: target)
        dismiss()
    }

    private func openNotificationSettings() {
        #if os(iOS)
        if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
            openURL(url)
        }
        #else
        if let url = URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension") {
            openURL(url)
        }
        #endif
    }

    private func delete() {
        guard let habit else { return }
        onDelete?()
        ReminderScheduler.cancel(for: habit)
        modelContext.delete(habit)
        dismiss()
    }
}

/// Seven round toggles, one per weekday, in the user's week order.
private struct WeekdayPicker: View {
    @Binding var schedule: Schedule
    let color: Color

    private let calendar = Calendar.current

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Schedule.orderedWeekdays(calendar: calendar), id: \.self) { weekday in
                let isOn = !schedule.isEveryDay ? schedule.contains(weekday: weekday) : true
                Text(calendar.veryShortStandaloneWeekdaySymbols[weekday - 1])
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(isOn ? Color.white : Color.secondary)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(isOn ? color : Color.gray.opacity(0.15)))
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                    .onTapGesture { toggle(weekday) }
                    .accessibilityLabel(calendar.standaloneWeekdaySymbols[weekday - 1])
                    .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
            }
        }
    }

    private func toggle(_ weekday: Int) {
        var next = schedule.isEveryDay ? Schedule.everyDay : schedule
        next.toggle(weekday: weekday)
        // Turning off the last day would leave nothing; keep at least one.
        guard next.mask & 0b111_1111 != 0 else { return }
        withAnimation(.snappy) { schedule = next }
    }
}

#Preview("New") {
    HabitFormView(habit: nil)
        .modelContainer(for: Habit.self, inMemory: true)
}
