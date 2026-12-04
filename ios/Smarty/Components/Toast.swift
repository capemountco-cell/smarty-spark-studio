import SwiftUI

/// Confirmation pill shown at the bottom of the screen.
struct Toast: View {
    let message: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
                .accessibilityHidden(true)
            Text(message)
                .font(.smarty(14))
                .foregroundStyle(Theme.textPrimary)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background(Color(hex: 0x1C1B19).opacity(0.96), in: Capsule())
        .overlay(Capsule().stroke(Theme.glassBorder))
        .shadow(color: .black.opacity(0.5), radius: 14, y: 6)
        .accessibilityElement(children: .combine)
    }
}
