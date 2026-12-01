import SwiftUI

/// Wide capsule slider from the mockup. Shows the live value while dragging
/// and only calls `onCommit` when the finger lifts, so the bridge isn't
/// flooded with requests.
struct BrightnessSlider: View {
    let value: Double
    @Binding var liveValue: Double?
    let onCommit: (Double) -> Void

    var body: some View {
        GeometryReader { geometry in
            let shown = liveValue ?? value
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.surfaceRaised)
                Capsule()
                    .fill(LinearGradient(colors: [Color(hex: 0x6B4A12), Theme.accent], startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(36, geometry.size.width * shown / 100))
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { drag in
                        let fraction = drag.location.x / max(geometry.size.width, 1)
                        liveValue = min(max(fraction * 100, 1), 100).rounded()
                    }
                    .onEnded { _ in
                        if let liveValue { onCommit(liveValue) }
                        liveValue = nil
                    }
            )
        }
        .frame(height: 36)
        .accessibilityElement()
        .accessibilityLabel("Brightness")
        .accessibilityValue("\(Int(value.rounded())) percent")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: onCommit(min(value + 10, 100))
            case .decrement: onCommit(max(value - 10, 1))
            @unknown default: break
            }
        }
    }
}
