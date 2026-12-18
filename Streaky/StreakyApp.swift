//
//  StreakyApp.swift
//  Streaky
//
//  Created by Sultan Zhalifunnas Musyaffa on 19/12/26.
//

import SwiftUI
import SwiftData
import UserNotifications
import WidgetKit

@main
struct StreakyApp: App {
    private let container: ModelContainer
    /// Set when the saved habits couldn't be opened and the app is running on
    /// an empty, temporary store instead.
    private let storeFailed: Bool

    init() {
        UNUserNotificationCenter.current().delegate = ReminderNotificationDelegate.shared

        #if DEBUG
        if DemoMode.isEnabled {
            container = PreviewData.container
            storeFailed = false
            return
        }
        #endif

        if let container = SharedStore.shared {
            self.container = container
            storeFailed = false
        } else {
            container = SharedStore.makeTemporaryContainer()
            storeFailed = true
        }

        #if DEBUG
        if DemoMode.seedsStore,
           (try? container.mainContext.fetchCount(FetchDescriptor<Habit>())) == 0 {
            PreviewData.insertSamples(into: container.mainContext)
            try? container.mainContext.save()
        }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            ContentView(storeFailed: storeFailed)
                .task { prepareStore() }
                // Any saved change (check-off, add, edit, delete) refreshes the widgets.
                .onReceive(NotificationCenter.default.publisher(for: ModelContext.didSave)) { _ in
                    WidgetCenter.shared.reloadAllTimelines()
                }
        }
        .modelContainer(container)
    }

    /// One-time housekeeping at launch: upgrade logs saved by older versions
    /// and re-register reminders (they don't survive a reinstall).
    private func prepareStore() {
        let context = container.mainContext
        guard let habits = try? context.fetch(FetchDescriptor<Habit>()) else { return }
        var changed = false
        for habit in habits {
            if habit.normalizeLogs(in: context) { changed = true }
            ReminderScheduler.update(for: habit)
        }
        if changed { try? context.save() }
    }
}
