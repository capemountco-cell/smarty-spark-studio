import SwiftUI
import SmartyKit

/// Smarty's "functional colour" design:
/// - a light's own colour appears only where that light is (dot, arc, slider, glow);
/// - the glow at the bottom of a screen is what is lit there right now (none when all off);
/// - white means on, selected or the main action;
/// - coral only means something needs attention;
/// - everything else is neutral dark glass.
enum Theme {
    static let background = Color(hex: 0x0A0A0A)
    static let textPrimary = Color(hex: 0xF2F2F0)
    static let textSecondary = Color(hex: 0xA3A3A0)
    static let textTertiary = Color(hex: 0x8E8C87)
    static let glassFill = Color.white.opacity(0.05)
    static let glassBorder = Color.white.opacity(0.09)
    static let glassRaised = Color.white.opacity(0.08)
    static let track = Color(hex: 0x2E2E2C)
    static let knobOff = Color(hex: 0x77756F)
    static let dotOff = Color(hex: 0x3A3A38)
    static let coral = Color(hex: 0xF28B79)

    /// White is the only UI "accent": on, selected, act.
    static let accent = textPrimary
    static let onAccent = background

    /// Colour shown for a lit bulb that reports no colour (white bulbs).
    static let warmWhite = RGBColor(red: 0.961, green: 0.714, blue: 0.361)

    static let cardRadius: CGFloat = 22
}

// MARK: - Type

enum SmartyFont {
    case light, regular, medium, semibold

    var name: String {
        switch self {
        case .light: return "Manrope-Light"
        case .regular: return "Manrope-Regular"
        case .medium: return "Manrope-Medium"
        case .semibold: return "Manrope-SemiBold"
        }
    }
}

extension Font {
    static func smarty(_ size: CGFloat, _ weight: SmartyFont = .regular, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom(weight.name, size: size, relativeTo: style)
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }

    init(_ rgb: RGBColor) {
        self.init(.sRGB, red: rgb.red, green: rgb.green, blue: rgb.blue, opacity: 1)
    }
}

extension LightColor {
    /// Swatch colour for display (full brightness).
    var swiftUIColor: Color { Color(ColorConversion.rgb(from: self)) }
}

extension Light {
    var isLit: Bool { isOn && isReachable }

    /// The colour the bulb is giving off.
    var glowRGB: RGBColor { color.map { ColorConversion.rgb(from: $0) } ?? Theme.warmWhite }
    var glowColor: Color { Color(glowRGB) }

    var stateText: String {
        if !isReachable { return "Not responding" }
        guard isOn else { return "Off" }
        if let brightness { return "On · \(Int(brightness.rounded()))%" }
        return "On"
    }

    var bulbKind: String {
        if supportsColor { return "Colour" }
        if supportsDimming { return "White" }
        return "On/off only"
    }
}

/// The mix of what is lit in a group of lights, or nil when nothing is lit.
enum LightMix {
    static func rgb(of lights: [Light]) -> RGBColor? {
        let lit = lights.filter(\.isLit)
        guard !lit.isEmpty else { return nil }
        var red = 0.0, green = 0.0, blue = 0.0
        for light in lit {
            let rgb = light.glowRGB
            red += rgb.red
            green += rgb.green
            blue += rgb.blue
        }
        let n = Double(lit.count)
        return RGBColor(red: red / n, green: green / n, blue: blue / n)
    }

    static func color(of lights: [Light]) -> Color? { rgb(of: lights).map(Color.init) }
}

// MARK: - Backgrounds

/// Ground with a glow rising from the bottom in the colour of what is lit.
/// Pass nil when nothing is lit: no glow.
struct GlowBackground: View {
    var tint: Color?

    var body: some View {
        ZStack {
            Theme.background
            if let tint {
                GeometryReader { geometry in
                    let w = geometry.size.width
                    let h = geometry.size.height
                    Ellipse()
                        .fill(RadialGradient(stops: [
                            .init(color: tint.opacity(0.55), location: 0),
                            .init(color: tint.opacity(0.12), location: 0.55),
                            .init(color: tint.opacity(0), location: 1),
                        ], center: .center, startRadius: 0, endRadius: w * 0.75))
                        .frame(width: w * 1.6, height: h * 0.55)
                        .position(x: w / 2, y: h * 1.02)
                }
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.4), value: tint)
        .ignoresSafeArea()
    }
}

extension View {
    /// Neutral dark glass: faint fill and a hairline border.
    func glass(radius: CGFloat = Theme.cardRadius, fill: Color = Theme.glassFill, border: Color = Theme.glassBorder) -> some View {
        background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(fill))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).stroke(border, lineWidth: 1))
    }
}

// MARK: - Pieces

/// Lowercase "smarty".
struct Wordmark: View {
    var size: CGFloat = 24

    var body: some View {
        Text("smarty")
            .font(.smarty(size, .semibold))
            .tracking(-0.4)
            .foregroundStyle(Theme.textPrimary)
            .accessibilityLabel("Smarty")
    }
}

/// Lowercase screen title, e.g. "sofa lamp".
struct ScreenTitle: View {
    let text: String

    var body: some View {
        Text(text.lowercased())
            .font(.smarty(22, .semibold))
            .tracking(-0.4)
            .foregroundStyle(Theme.textPrimary)
            .lineLimit(1)
            .accessibilityLabel(text)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Small glowing dot in a bulb's colour; grey when off, dashed coral when unreachable.
struct LightDot: View {
    let light: Light
    var size: CGFloat = 10

    var body: some View {
        Group {
            if !light.isReachable {
                Circle().strokeBorder(Theme.coral, style: StrokeStyle(lineWidth: 1.5, dash: [2, 2]))
            } else if light.isOn {
                Circle().fill(light.glowColor).shadow(color: light.glowColor.opacity(0.8), radius: size * 0.5)
            } else {
                Circle().fill(Theme.dotOff)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// White pill for the main action on a screen.
struct PrimaryPillButton<Label: View>: View {
    let action: () -> Void
    @ViewBuilder var label: Label

    var body: some View {
        Button(action: action) {
            label
                .font(.smarty(16, .semibold))
                .foregroundStyle(Theme.onAccent)
                .frame(maxWidth: .infinity)
                .frame(height: 58)
                .background(Theme.textPrimary, in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

/// 44pt rounded-square glass icon button.
struct GlassIcon: View {
    let systemName: String

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: 17, weight: .medium))
            .foregroundStyle(Theme.textPrimary)
            .frame(width: 44, height: 44)
            .glass(radius: 14)
    }
}

/// Glass back button that pops the navigation stack.
struct BackButton: View {
    var label = "Back"
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Button { dismiss() } label: { GlassIcon(systemName: "chevron.left") }
            .buttonStyle(.plain)
            .accessibilityLabel(label)
    }
}

/// Pill switch: white track with a dark knob when on.
struct PowerSwitch: View {
    let isOn: Bool
    var isEnabled = true
    var width: CGFloat = 50
    var label: String
    let onChange: (Bool) -> Void

    var body: some View {
        let height = width * 0.56
        Button { onChange(!isOn) } label: {
            ZStack(alignment: isOn ? .trailing : .leading) {
                Capsule().fill(isOn && isEnabled ? Theme.textPrimary : Theme.track)
                Circle()
                    .fill(isOn && isEnabled ? Theme.background : Theme.knobOff)
                    .padding(3)
            }
            .frame(width: width, height: height)
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.5)
        .animation(.easeOut(duration: 0.18), value: isOn)
        .accessibilityLabel(label)
        .accessibilityValue(isOn ? "On" : "Off")
        .accessibilityAddTraits(.isToggle)
    }
}

/// Thin gradient track with a white knob. The track's colours show what the
/// slider controls (warm → cool, or the hue spectrum). Commits on release.
struct GradientSlider: View {
    let colors: [Color]
    let value: Double // 0...1
    var knobFill: Color = Theme.textPrimary
    let accessibilityLabel: String
    let accessibilityValue: String
    let onCommit: (Double) -> Void

    @State private var live: Double?

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let shown = live ?? value
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing))
                    .frame(height: 6)
                Circle()
                    .fill(knobFill)
                    .overlay(Circle().stroke(Theme.textPrimary, lineWidth: 3))
                    .frame(width: 24, height: 24)
                    .shadow(color: .black.opacity(0.5), radius: 4, y: 2)
                    .offset(x: min(max(shown * width - 12, 0), width - 24))
            }
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { live = min(max($0.location.x / max(width, 1), 0), 1) }
                    .onEnded { _ in
                        if let live { onCommit(live) }
                        live = nil
                    }
            )
        }
        .frame(height: 44)
        .accessibilityElement()
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(accessibilityValue)
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: onCommit(min(value + 0.1, 1))
            case .decrement: onCommit(max(value - 0.1, 0))
            @unknown default: break
            }
        }
    }
}

/// Glass tile with a small label over a value, e.g. "Status / Responding".
struct InfoTile: View {
    let label: String
    let value: String
    var valueColor: Color = Theme.textPrimary

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.smarty(12))
                .foregroundStyle(Color(hex: 0xB8B6B0))
            Text(value)
                .font(.smarty(17, .medium))
                .foregroundStyle(valueColor)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glass(radius: 18, fill: Color(red: 0.08, green: 0.07, blue: 0.06).opacity(0.45), border: Color.white.opacity(0.10))
        .accessibilityElement(children: .combine)
    }
}
