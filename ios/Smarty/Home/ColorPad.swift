import SwiftUI
import UIKit
import SmartyKit

/// Hue (left → right) by saturation (top → bottom) colour field with a
/// draggable marker. Commits when the finger lifts.
struct ColorPad: View {
    let color: LightColor?
    let onCommit: (RGBColor) -> Void

    @State private var dragPoint: CGPoint?

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            ZStack(alignment: .topLeading) {
                LinearGradient(colors: Self.hueStops, startPoint: .leading, endPoint: .trailing)
                LinearGradient(colors: [.white.opacity(0), .white], startPoint: .top, endPoint: .bottom)
                Circle()
                    .fill(markerColor(in: size))
                    .frame(width: 26, height: 26)
                    .overlay(Circle().stroke(.white, lineWidth: 3))
                    .shadow(color: .black.opacity(0.4), radius: 3, y: 2)
                    .position(markerPoint(in: size))
            }
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { drag in
                        dragPoint = CGPoint(
                            x: min(max(drag.location.x, 0), size.width),
                            y: min(max(drag.location.y, 0), size.height)
                        )
                    }
                    .onEnded { _ in
                        if let dragPoint { onCommit(Self.rgb(at: dragPoint, in: size)) }
                        dragPoint = nil
                    }
            )
        }
        .frame(height: 120)
        .accessibilityElement()
        .accessibilityLabel("Colour picker")
        .accessibilityHint("Drag to choose a colour, or use the presets below")
    }

    private static let hueStops: [Color] = stride(from: 0.0, through: 1.0, by: 1.0 / 6).map {
        Color(hue: $0, saturation: 1, brightness: 1)
    }

    static func rgb(at point: CGPoint, in size: CGSize) -> RGBColor {
        let hue = size.width > 0 ? point.x / size.width : 0
        let saturation = size.height > 0 ? 1 - point.y / size.height : 1
        let ui = UIColor(hue: hue, saturation: saturation, brightness: 1, alpha: 1)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        ui.getRed(&r, green: &g, blue: &b, alpha: &a)
        return RGBColor(red: r, green: g, blue: b)
    }

    private func markerPoint(in size: CGSize) -> CGPoint {
        if let dragPoint { return dragPoint }
        guard let color else { return CGPoint(x: size.width / 2, y: size.height - 13) }
        let rgb = ColorConversion.rgb(from: color)
        var hue: CGFloat = 0, saturation: CGFloat = 0, brightness: CGFloat = 0, alpha: CGFloat = 0
        UIColor(red: rgb.red, green: rgb.green, blue: rgb.blue, alpha: 1)
            .getHue(&hue, saturation: &saturation, brightness: &brightness, alpha: &alpha)
        return CGPoint(x: hue * size.width, y: (1 - saturation) * size.height)
    }

    private func markerColor(in size: CGSize) -> Color {
        if let dragPoint {
            let rgb = Self.rgb(at: dragPoint, in: size)
            return Color(.sRGB, red: rgb.red, green: rgb.green, blue: rgb.blue, opacity: 1)
        }
        return color?.swiftUIColor ?? .white
    }
}
