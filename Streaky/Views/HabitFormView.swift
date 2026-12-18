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

    /// `nil` means we are creating a new habit.
    let habit: Habit?
    var onDelete: (() -> Void)? = nil

    @State private var name = ""
    @State private var icon = "star.fill"
    @State private var color: HabitColor = .orange
    @State private var reminderEnabled = false
    @State private var reminderTime = Habit.defaultReminderTime
    @State private var confirmingDelete = false
    @State private var notificationsDenied = false

    private var isEditing: Bool { habit != nil }
    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 16) {
                        HabitIconView(icon: icon, color: color.color, size: 56)
                        TextField("Habit name", text: $name, prompt: Text("e.g. Read 10 pages"))
                            .font(.title3)
                    }
                    .padding(.vertical, 4)
                }

                Section("Color") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 12) {
                        ForEach(HabitColor.allCases) { option in
                            Circle()
                                .fill(option.color.gradient)
                                .frame(width: 36, height: 36)
                                .overlay {
                                    if option == color {
                                        Image(systemName: "checkmark")
                                            .font(.headline)
                                            .foregroundStyle(.white)
                                    }
                                }
                                .contentShape(Circle())
                                .onTapGesture { color = option }
                                .accessibilityLabel(option.rawValue.capitalized)
                                .accessibilityAddTraits(option == color ? .isSelected : [])
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("Icon") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 12) {
                        ForEach(HabitIcon.all, id: \.self) { symbol in
                            Image(systemName: symbol)
                                .font(.title3)
                                .frame(width: 40, height: 40)
                                .foregroundStyle(symbol == icon ? .white : .primary)
                                .background(
                                    symbol == icon ? AnyShapeStyle(color.color.gradient) : AnyShapeStyle(.quaternary),
                                    in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                                )
                                .contentShape(Rectangle())
                                .onTapGesture { icon = symbol }
                                .accessibilityAddTraits(symbol == icon ? .isSelected : [])
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section {
                    Toggle("Daily reminder", isOn: $reminderEnabled.animation())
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
                    if reminderEnabled {
                        Text("You'll get a notification every day at this time.")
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

        target.reminderEnabled = reminderEnabled
        target.reminderTime = reminderTime
        if reminderEnabled && target.reminderID.isEmpty {
            target.reminderID = UUID().uuidString
        }
        ReminderScheduler.update(for: target)
        dismiss()
    }

    private func delete() {
        guard let habit else { return }
        onDelete?()
        ReminderScheduler.cancel(for: habit)
        modelContext.delete(habit)
        dismiss()
    }
}

#Preview("New") {
    HabitFormView(habit: nil)
        .modelContainer(for: Habit.self, inMemory: true)
}
