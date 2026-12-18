//
//  StreakyApp.swift
//  Streaky
//
//  Created by Sultan Zhalifunnas Musyaffa on 19/12/26.
//

import SwiftUI
import SwiftData
import UserNotifications

@main
struct StreakyApp: App {
    init() {
        UNUserNotificationCenter.current().delegate = ReminderNotificationDelegate.shared
    }

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Habit.self,
            HabitLog.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(modelContainer)
    }

    /// Debug builds launched with `-demo` use in-memory sample data (for screenshots).
    private var modelContainer: ModelContainer {
        #if DEBUG
        if DemoMode.isEnabled { return PreviewData.container }
        #endif
        return sharedModelContainer
    }
}
