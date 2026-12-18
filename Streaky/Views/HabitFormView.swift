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
                    if reminderEnabled && notificationsDenied {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Notifications are off for Streaky, so this reminder won't show.")
                            Button("Open Settings", action: openNotificationSettings)
                                .font(.footnote.weight(.semibold))
                        }
                    } else if reminderEnabled {
                        Text("A notification every day at this time.")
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

#Preview("New") {
    HabitFormView(habit: nil)
        .modelContainer(for: Habit.self, inMemory: true)
}
