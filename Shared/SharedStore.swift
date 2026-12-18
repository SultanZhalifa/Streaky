//
//  SharedStore.swift
//  Streaky
//

import Foundation
import SwiftData

/// The SwiftData store shared by the app and its widget through an App Group.
enum SharedStore {
    static let appGroupID = "group.com.sultanzhalifa.Streaky"

    static let schema = Schema([Habit.self, HabitLog.self])

    /// One container per process. The widget's timeline and its toggle intent
    /// must share it, or a fresh container can read stale rows.
    static let shared: ModelContainer? = try? makeContainer()

    /// An empty in-memory store, used only if the real one can't be opened,
    /// so the app still launches instead of crashing.
    static func makeTemporaryContainer() -> ModelContainer {
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Could not create even an in-memory store: \(error)")
        }
    }

    /// Opens the shared store. Falls back to the app's own container when the
    /// App Group isn't available (for example, a build without that entitlement).
    static func makeContainer() throws -> ModelContainer {
        let configuration: ModelConfiguration
        if let groupURL = groupContainerURL() {
            let storeURL = groupURL.appending(path: "Streaky.store")
            moveLegacyStoreIfNeeded(to: storeURL)
            configuration = ModelConfiguration(schema: schema, url: storeURL)
        } else {
            configuration = ModelConfiguration(schema: schema)
        }
        return try ModelContainer(for: schema, configurations: [configuration])
    }

    /// The App Group folder, or nil when this build can't use it. On macOS the
    /// URL comes back even without the entitlement, so check it is writable.
    private static func groupContainerURL() -> URL? {
        let fileManager = FileManager.default
        guard let url = fileManager.containerURL(forSecurityApplicationGroupIdentifier: appGroupID) else { return nil }
        try? fileManager.createDirectory(at: url, withIntermediateDirectories: true)
        return fileManager.isWritableFile(atPath: url.path(percentEncoded: false)) ? url : nil
    }

    /// Before the widget existed, habits lived in the app's default store.
    /// Copy that store into the App Group once so no data is lost.
    private static func moveLegacyStoreIfNeeded(to storeURL: URL) {
        let fileManager = FileManager.default
        guard !fileManager.fileExists(atPath: storeURL.path(percentEncoded: false)) else { return }

        let legacyURL = URL.applicationSupportDirectory.appending(path: "default.store")
        guard fileManager.fileExists(atPath: legacyURL.path(percentEncoded: false)) else { return }

        for suffix in ["", "-shm", "-wal"] {
            let source = URL(filePath: legacyURL.path(percentEncoded: false) + suffix)
            let destination = URL(filePath: storeURL.path(percentEncoded: false) + suffix)
            guard fileManager.fileExists(atPath: source.path(percentEncoded: false)) else { continue }
            try? fileManager.copyItem(at: source, to: destination)
        }
    }
}
