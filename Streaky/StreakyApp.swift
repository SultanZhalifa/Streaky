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
    init() {
        UNUserNotificationCenter.current().delegate = ReminderNotificationDelegate.shared
    }

    var sharedModelContainer: ModelContainer = {
        do {
            let container = try SharedStore.makeContainer()
            #if DEBUG
            if DemoMode.seedsStore,
               (try? container.mainContext.fetchCount(FetchDescriptor<Habit>())) == 0 {
                PreviewData.insertSamples(into: container.mainContext)
                try? container.mainContext.save()
            }
            #endif
            return container
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
                // Any saved change (check-off, add, edit, delete) refreshes the widgets.
                .onReceive(NotificationCenter.default.publisher(for: ModelContext.didSave)) { _ in
                    WidgetCenter.shared.reloadAllTimelines()
                }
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
