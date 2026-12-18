//
//  HabitColor.swift
//  Streaky
//

import SwiftUI

/// The colors a habit can use. Stored by raw value so the palette can change
/// without breaking saved data.
enum HabitColor: String, CaseIterable, Identifiable {
    case red, orange, yellow, green, mint, teal, blue, indigo, purple, pink

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .red: .red
        case .orange: .orange
        case .yellow: .yellow
        case .green: .green
        case .mint: .mint
        case .teal: .teal
        case .blue: .blue
        case .indigo: .indigo
        case .purple: .purple
        case .pink: .pink
        }
    }
}

/// SF Symbols offered in the habit form.
enum HabitIcon {
    static let all: [String] = [
        "star.fill", "flame.fill", "book.fill", "figure.run", "dumbbell.fill",
        "drop.fill", "bed.double.fill", "leaf.fill", "heart.fill", "brain.head.profile",
        "pencil", "laptopcomputer", "music.note", "fork.knife", "cup.and.saucer.fill",
        "moon.fill", "sun.max.fill", "bicycle", "figure.mind.and.body", "graduationcap.fill",
        "globe", "camera.fill", "paintbrush.fill", "checkmark.seal.fill"
    ]
}

extension Color {
    /// Streaky's orange. Same value as the app's AccentColor asset; used where
    /// the asset isn't picked up (widgets).
    static let streakyOrange = Color(red: 1, green: 0.584, blue: 0.039)
}
