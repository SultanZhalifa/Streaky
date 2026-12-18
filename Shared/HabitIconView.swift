//
//  HabitIconView.swift
//  Streaky
//

import SwiftUI

/// The rounded colored badge that shows a habit's icon.
struct HabitIconView: View {
    let icon: String
    let color: Color
    var size: CGFloat = 40

    var body: some View {
        Image(systemName: icon)
            .font(.system(size: size * 0.45, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(color.gradient, in: RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
    }
}

#Preview {
    HabitIconView(icon: "flame.fill", color: .orange, size: 64)
        .padding()
}
