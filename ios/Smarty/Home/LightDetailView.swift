import SwiftUI
import UIKit
import SmartyKit

/// One light, laid out like a thermostat: controls on the left, a brightness
/// arc in the light's own colour on the right, and the screen glowing in
/// that colour while it is lit.
struct LightDetailView: View {
    let home: HomeViewModel
    let app: AppModel
    let lightID: String

    @State private var liveFraction: Double?
    @State private var mode: Mode?

    enum Mode { case white, colour }

    var body: some View {
        Group {
            if let light = home.light(id: lightID) {
                content(for: light)
            } else {
                VStack {
                    HStack { BackButton(label: "Back"); Spacer() }
                    ContentUnavailableView("Light not found", systemImage: "lightbulb.slash")
                }
                .padding(.horizontal, 16)
                .background(GlowBackground(tint: nil))
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    private func content(for light: Light) -> some View {
        let currentMode = mode ?? Self.guessMode(light)
        return ZStack(alignment: .topTrailing) {
            if light.supportsDimming {
                BrightnessArc(fraction: arcFraction(light), color: light.glowColor, isLit: light.isLit) { fraction in
                    liveFraction = fraction
                } onCommit: { fraction in
                    liveFraction = nil
                    Task { await home.setBrightness(max(1, (fraction * 100).rounded()), for: light.id) }
                }
                .padding(.top, 92)
                .disabled(!light.isReachable)
            }

            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    BackButton(label: "Back")
                    Spacer()
                    ScreenTitle(text: light.name)
                    Spacer()
                    Color.clear.frame(width: 44, height: 44)
                }
                .padding(.top, 4)

                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        if let error = home.error {
                            ErrorBanner(
                                error: error,
                                onRetry: { Task { await home.refresh() } },
                                onPairAgain: { Task { await app.unpair() } },
                                onDismiss: { home.error = nil }
                            )
                            .padding(.top, 12)
                        }
                        leftColumn(for: light, mode: currentMode)
                            .frame(width: 190, alignment: .leading)
                            .padding(.top, 18)

                        if light.supportsColor {
                            modeTiles(for: light, mode: currentMode)
                                .frame(width: 190)
                                .padding(.top, 24)
                            slider(for: light, mode: currentMode)
                                .padding(.top, 14)
                        }
                    }
                    .padding(.bottom, 20)
                }
                .scrollBounceBehavior(.basedOnSize)

                bottom(for: light)
            }
            .padding(.horizontal, 16)
        }
        .background(GlowBackground(tint: light.isLit ? light.glowColor : nil))
    }

    // MARK: Left column

    private func leftColumn(for light: Light, mode: Mode) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            if let room = home.roomName(forLightID: light.id) {
                Text(room)
                    .font(.smarty(15, .medium))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .padding(.horizontal, 16)
                    .frame(height: 46)
                    .glass(radius: 16)
            }

            PowerSwitch(isOn: light.isOn, isEnabled: light.isReachable, label: "Power for \(light.name)") { isOn in
                Task { await home.setPower(isOn, for: light.id) }
            }
            .frame(width: 78, height: 52)
            .glass(radius: 16)

            if light.supportsDimming {
                Text("Brightness")
                    .font(.smarty(13))
                    .foregroundStyle(Theme.textSecondary)
                    .padding(.top, 22)
                HStack(alignment: .top, spacing: 0) {
                    Text(light.isLit ? "\(percent(light))" : "Off")
                        .font(.smarty(light.isLit ? 104 : 72, .medium, relativeTo: .largeTitle))
                        .tracking(-4)
                        .foregroundStyle(Theme.textPrimary)
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    if light.isLit {
                        Text("%")
                            .font(.smarty(26))
                            .foregroundStyle(Theme.textSecondary)
                            .padding(.top, 16)
                    }
                }
                .accessibilityElement(children: .combine)
            } else {
                Text(light.isLit ? "On" : "Off")
                    .font(.smarty(72, .medium, relativeTo: .largeTitle))
                    .foregroundStyle(Theme.textPrimary)
                    .padding(.top, 22)
            }

            HStack(spacing: 8) {
                LightDot(light: light)
                Text(colourLine(light, mode: mode))
                    .font(.smarty(13))
                    .foregroundStyle(light.isReachable ? Color(hex: 0xCFCFCB) : Theme.coral)
            }
        }
    }

    // MARK: Mode and slider

    private func modeTiles(for light: Light, mode: Mode) -> some View {
        HStack(spacing: 10) {
            modeTile("White", selected: mode == .white, light: light) {
                self.mode = .white
                Task { await home.setColor(WhiteScale.rgb(at: 0.25), for: light.id) }
            }
            modeTile("Colour", selected: mode == .colour, light: light) {
                self.mode = .colour
            }
        }
        .disabled(!light.isReachable)
    }

    private func modeTile(_ title: String, selected: Bool, light: Light, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Text(title)
                    .font(.smarty(13, selected ? .semibold : .regular))
                    .foregroundStyle(selected ? Theme.textPrimary : Theme.textSecondary)
                Capsule()
                    .fill(selected ? light.glowColor : .clear)
                    .frame(width: 22, height: 3)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 64)
            .glass(radius: 18,
                   fill: selected ? light.glowColor.opacity(0.16) : Theme.glassFill,
                   border: Color.white.opacity(selected ? 0.12 : 0.08))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    @ViewBuilder
    private func slider(for light: Light, mode: Mode) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(mode == .white ? "Warm" : "Colour")
                Spacer()
                Text(mode == .white ? "Cool" : "")
            }
            .font(.smarty(13))
            .foregroundStyle(Theme.textSecondary)

            switch mode {
            case .white:
                GradientSlider(colors: WhiteScale.stops.map(Color.init),
                               value: WhiteScale.position(of: light.glowRGB),
                               accessibilityLabel: "Colour temperature",
                               accessibilityValue: WhiteScale.position(of: light.glowRGB) < 0.5 ? "Warm" : "Cool") { position in
                    Task { await home.setColor(WhiteScale.rgb(at: position), for: light.id) }
                }
            case .colour:
                GradientSlider(colors: stride(from: 0.0, through: 1.0, by: 1.0 / 6).map { Color(hue: $0, saturation: 0.8, brightness: 1) },
                               value: Self.hue(of: light.glowRGB),
                               knobFill: light.glowColor,
                               accessibilityLabel: "Colour",
                               accessibilityValue: "Hue \(Int(Self.hue(of: light.glowRGB) * 360)) degrees") { hue in
                    Task { await home.setColor(Self.rgb(hue: hue), for: light.id) }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .glass(radius: 20)
        .disabled(!light.isReachable)
        .opacity(light.isReachable ? 1 : 0.5)
    }

    // MARK: Bottom

    private func bottom(for light: Light) -> some View {
        VStack(spacing: 12) {
            HStack(spacing: 10) {
                InfoTile(label: "Status", value: light.isReachable ? "Responding" : "Not responding",
                         valueColor: light.isReachable ? Theme.textPrimary : Theme.coral)
                InfoTile(label: "Bulb", value: light.bulbKind)
            }
            PrimaryPillButton(action: {
                Task { await home.setPower(!light.isOn, for: light.id) }
            }) {
                HStack(spacing: 10) {
                    Text(light.isOn ? "Turn off \(light.name)" : "Turn on \(light.name)")
                        .lineLimit(1)
                    Image(systemName: "power")
                        .font(.system(size: 16, weight: .semibold))
                }
            }
            .disabled(!light.isReachable)
            .opacity(light.isReachable ? 1 : 0.5)
        }
        .padding(.bottom, 8)
    }

    // MARK: Helpers

    private func arcFraction(_ light: Light) -> Double {
        if let liveFraction { return liveFraction }
        guard light.isLit else { return 0 }
        return (light.brightness ?? 100) / 100
    }

    private func percent(_ light: Light) -> Int {
        if let liveFraction { return Int(max(1, (liveFraction * 100).rounded())) }
        return Int((light.brightness ?? 100).rounded())
    }

    private func colourLine(_ light: Light, mode: Mode) -> String {
        if !light.isReachable { return "Not responding" }
        guard light.supportsColor else { return "White" }
        return mode == .white ? "White light" : "Colour light"
    }

    static func guessMode(_ light: Light) -> Mode {
        guard light.supportsColor, light.color != nil else { return .white }
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        let rgb = light.glowRGB
        UIColor(red: rgb.red, green: rgb.green, blue: rgb.blue, alpha: 1).getHue(&h, saturation: &s, brightness: &b, alpha: &a)
        // Whites sit along the warm-to-cool line; anything else is a colour.
        let warmish = (h < 0.14 || h > 0.95) && s < 0.75
        let coolish = h > 0.5 && h < 0.7 && s < 0.3
        return (s < 0.2 || warmish || coolish) ? .white : .colour
    }

    static func hue(of rgb: RGBColor) -> Double {
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(red: rgb.red, green: rgb.green, blue: rgb.blue, alpha: 1).getHue(&h, saturation: &s, brightness: &b, alpha: &a)
        return Double(h)
    }

    static func rgb(hue: Double) -> RGBColor {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(hue: hue, saturation: 0.85, brightness: 1, alpha: 1).getRed(&r, green: &g, blue: &b, alpha: &a)
        return RGBColor(red: r, green: g, blue: b)
    }
}

/// The warm → cool white line used by the White slider.
enum WhiteScale {
    static let stops: [RGBColor] = [
        RGBColor(red: 0.961, green: 0.639, blue: 0.290),
        RGBColor(red: 1.0, green: 0.902, blue: 0.761),
        RGBColor(red: 0.957, green: 0.965, blue: 1.0),
        RGBColor(red: 0.749, green: 0.839, blue: 1.0),
    ]

    static func rgb(at position: Double) -> RGBColor {
        let p = min(max(position, 0), 1) * Double(stops.count - 1)
        let i = min(Int(p), stops.count - 2)
        let t = p - Double(i)
        let a = stops[i], b = stops[i + 1]
        return RGBColor(red: a.red + (b.red - a.red) * t,
                        green: a.green + (b.green - a.green) * t,
                        blue: a.blue + (b.blue - a.blue) * t)
    }

    /// Closest position on the line to a colour (by sampling).
    static func position(of rgb: RGBColor) -> Double {
        var best = 0.0, bestDistance = Double.infinity
        for step in 0...40 {
            let p = Double(step) / 40
            let c = Self.rgb(at: p)
            let dr: Double = c.red - rgb.red
            let dg: Double = c.green - rgb.green
            let db: Double = c.blue - rgb.blue
            let d: Double = dr * dr + dg * dg + db * db
            if d < bestDistance { bestDistance = d; best = p }
        }
        return best
    }
}

/// A 121° arc on the right edge with a tick ruler, filled in the light's
/// colour up to its brightness. Drag along it to dim or brighten.
private struct BrightnessArc: View {
    let fraction: Double
    let color: Color
    let isLit: Bool
    let onChange: (Double) -> Void
    let onCommit: (Double) -> Void

    // Geometry inside a 230 × 470 frame.
    private let center = CGPoint(x: 256, y: 236)
    private let radius: CGFloat = 180
    private let startDegrees = 119.3
    private let spanDegrees = 121.4

    var body: some View {
        ZStack(alignment: .topLeading) {
            Circle()
                .trim(from: 0, to: spanDegrees / 360)
                .stroke(Color.white.opacity(0.22), style: StrokeStyle(lineWidth: 1.5, dash: [1.5, 6]))
                .frame(width: 420, height: 420)
                .rotationEffect(.degrees(startDegrees))
                .offset(x: center.x - 210, y: center.y - 210)

            Circle()
                .trim(from: 0, to: spanDegrees / 360)
                .stroke(Color(hex: 0x1A1917), style: StrokeStyle(lineWidth: 34, lineCap: .round))
                .frame(width: radius * 2, height: radius * 2)
                .rotationEffect(.degrees(startDegrees))
                .offset(x: center.x - radius, y: center.y - radius)

            if isLit {
                Circle()
                    .trim(from: 0, to: spanDegrees / 360 * fraction)
                    .stroke(LinearGradient(colors: [color.opacity(0.45), color], startPoint: .bottom, endPoint: .top),
                            style: StrokeStyle(lineWidth: 34, lineCap: .round))
                    .frame(width: radius * 2, height: radius * 2)
                    .rotationEffect(.degrees(startDegrees))
                    .offset(x: center.x - radius, y: center.y - radius)
                    .shadow(color: color.opacity(0.55), radius: 14)

                let knob = point(for: fraction)
                Circle()
                    .fill(Theme.textPrimary)
                    .frame(width: 22, height: 22)
                    .offset(x: knob.x - 11, y: knob.y - 11)
            }
        }
        .frame(width: 230, height: 470, alignment: .topLeading)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { onChange(value(at: $0.location)) }
                .onEnded { onCommit(value(at: $0.location)) }
        )
        .animation(.easeOut(duration: 0.2), value: fraction)
        .accessibilityElement()
        .accessibilityLabel("Brightness")
        .accessibilityValue("\(Int((fraction * 100).rounded())) percent")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: onCommit(min(fraction + 0.1, 1))
            case .decrement: onCommit(max(fraction - 0.1, 0.01))
            @unknown default: break
            }
        }
    }

    private func point(for fraction: Double) -> CGPoint {
        let angle: Double = (startDegrees + spanDegrees * fraction) * Double.pi / 180
        let dx = radius * CGFloat(Foundation.cos(angle))
        let dy = radius * CGFloat(Foundation.sin(angle))
        return CGPoint(x: center.x + dx, y: center.y + dy)
    }

    private func value(at location: CGPoint) -> Double {
        let dy = Double(location.y - center.y)
        let dx = Double(location.x - center.x)
        var degrees: Double = Foundation.atan2(dy, dx) * 180 / Double.pi
        if degrees < 0 { degrees += 360 }
        return min(max((degrees - startDegrees) / spanDegrees, 0.01), 1)
    }
}

#Preview {
    let app = AppModel(provider: MockLightProvider())
    let home = HomeViewModel(provider: app.provider)
    return NavigationStack {
        LightDetailView(home: home, app: app, lightID: "sofa")
    }
    .task { await home.refresh() }
    .preferredColorScheme(.dark)
}
