//
//  HabitIconView.swift
//  Streaky
//

import SwiftUI

/// A habit's symbol on a soft tint of its color.
struct HabitIconView: View {
    let icon: String
    let color: Color
    var size: CGFloat = 36

    var body: some View {
        Image(systemName: icon)
            .font(.system(size: size * 0.44, weight: .semibold))
            .foregroundStyle(color)
            .frame(width: size, height: size)
            .background(color.opacity(0.15), in: RoundedRectangle(cornerRadius: size * 0.3, style: .continuous))
            .accessibilityHidden(true)
    }
}

/// The check control: an outline that fills with the habit's color when done.
struct CheckCircle: View {
    let isDone: Bool
    let color: Color
    var size: CGFloat = 26

    var body: some View {
        ZStack {
            Circle()
                .strokeBorder(Color.secondary.opacity(0.45), lineWidth: 1.5)
                .opacity(isDone ? 0 : 1)
            Circle()
                .fill(color)
                .scaleEffect(isDone ? 1 : 0.4)
                .opacity(isDone ? 1 : 0)
            Image(systemName: "checkmark")
                .font(.system(size: size * 0.45, weight: .bold))
                .foregroundStyle(.white)
                .opacity(isDone ? 1 : 0)
        }
        .frame(width: size, height: size)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isDone)
    }
}

#Preview {
    HStack(spacing: 16) {
        HabitIconView(icon: "book.fill", color: .orange)
        CheckCircle(isDone: false, color: .orange)
        CheckCircle(isDone: true, color: .orange)
    }
    .padding()
}
