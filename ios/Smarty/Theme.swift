import SwiftUI
import SmartyKit

/// Colours, type and shared pieces from the approved Smarty design:
/// a warm near-black ground, soft lamplight glows, thin type and an amber accent.
enum Theme {
    static let background = Color(hex: 0x0E0D0C)
    static let surface = Color(hex: 0x17191D)
    static let surfaceAlt = Color(hex: 0x15171B)
    static let raised = Color(hex: 0x1B1D22)
    static let chip = Color(hex: 0x22252B)
    static let track = Color(hex: 0x2A2D33)
    static let border = Color(hex: 0x2C2F36)
    static let textPrimary = Color(hex: 0xF2F3F5)
    static let textSecondary = Color(hex: 0x9CA1AB)
    static let textTertiary = Color(hex: 0x8A8F99)
    static let textMuted = Color(hex: 0x7D828C)

    /// Smarty's lamplight amber.
    static let accent = Color(hex: 0xF2C779)
    static let onAccent = Color(hex: 0x1A1408)
    static let coral = Color(hex: 0xF08A7A)
    static let success = Color(hex: 0x7ED6A8)
    static let violetLabel = Color(hex: 0xC9B8FF)

    static let errorText = Color(hex: 0xFFB4AD)
    static let errorBackground = Color(hex: 0xF08A7A).opacity(0.12)

    // Glow tints (used at low opacity in radial gradients).
    static let glowAmber = Color(red: 214 / 255, green: 160 / 255, blue: 80 / 255)
    static let glowWarm = Color(red: 214 / 255, green: 170 / 255, blue: 90 / 255)
    static let glowViolet = Color(red: 120 / 255, green: 96 / 255, blue: 200 / 255)
    static let glowPurple = Color(red: 122 / 255, green: 92 / 255, blue: 190 / 255)
    static let glowGreen = Color(red: 74 / 255, green: 160 / 255, blue: 120 / 255)

    static let cardRadius: CGFloat = 24

    static func title(_ size: CGFloat = 30) -> Font { .system(size: size, weight: .light) }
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
}

extension LightColor {
    /// Swatch colour for display (full brightness).
    var swiftUIColor: Color {
        let rgb = ColorConversion.rgb(from: self)
        return Color(.sRGB, red: rgb.red, green: rgb.green, blue: rgb.blue, opacity: 1)
    }
}

extension Light {
    /// The colour the bulb is giving off, for chips and glows.
    var glowColor: Color { color?.swiftUIColor ?? Theme.accent }
}

// MARK: - Backgrounds

/// Full-screen ground with one soft glow near the top.
struct GlowBackground: View {
    var tint: Color = Theme.glowAmber
    var opacity: Double = 0.30
    var center: UnitPoint = UnitPoint(x: 0.5, y: 0.36)

    var body: some View {
        ZStack {
            Theme.background
            GeometryReader { geometry in
                Ellipse()
                    .fill(RadialGradient(colors: [tint.opacity(opacity), tint.opacity(0)],
                                         center: .center, startRadius: 0, endRadius: geometry.size.width * 0.5))
                    .frame(width: geometry.size.width * 1.4, height: geometry.size.height * 0.6)
                    .position(x: geometry.size.width * center.x, y: geometry.size.height * center.y)
            }
        }
        .ignoresSafeArea()
    }
}

extension View {
    /// Rounded card with a soft coloured glow in one corner.
    func auroraCard(_ tint: Color? = nil, opacity: Double = 0.30, from corner: UnitPoint = .topTrailing,
                    second: Color? = nil, secondOpacity: Double = 0.26,
                    fill: Color = Theme.surface, radius: CGFloat = Theme.cardRadius) -> some View {
        background {
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(fill)
                .overlay {
                    if let tint {
                        RadialGradient(colors: [tint.opacity(opacity), tint.opacity(0)],
                                       center: corner, startRadius: 0, endRadius: 240)
                    }
                }
                .overlay {
                    if let second {
                        RadialGradient(colors: [second.opacity(secondOpacity), second.opacity(0)],
                                       center: .bottomLeading, startRadius: 0, endRadius: 200)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
        }
    }
}

// MARK: - Type pieces

/// Lowercase "smarty" with a small glowing amber dot.
struct Wordmark: View {
    var body: some View {
        HStack(spacing: 7) {
            Circle()
                .fill(Theme.accent)
                .frame(width: 7, height: 7)
                .shadow(color: Theme.accent.opacity(0.7), radius: 5)
            Text("smarty")
                .font(.system(size: 19, weight: .regular))
                .tracking(-0.2)
                .foregroundStyle(Theme.textPrimary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Smarty")
    }
}

/// Small uppercase, letter-spaced status label, e.g. "ON · 62%".
struct StatusLabel: View {
    let text: String
    var color: Color = Theme.textSecondary
    var size: CGFloat = 11

    var body: some View {
        Text(text.uppercased())
            .font(.system(size: size, weight: .semibold))
            .tracking(size * 0.13)
            .foregroundStyle(color)
            .lineLimit(1)
    }
}

// MARK: - Buttons

/// White pill used for the main action on a screen.
struct PrimaryPillButton<Label: View>: View {
    let action: () -> Void
    @ViewBuilder var label: Label

    var body: some View {
        Button(action: action) {
            label
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(Theme.background)
                .frame(maxWidth: .infinity)
                .frame(height: 54)
                .background(Theme.textPrimary, in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

/// 44pt round icon button.
struct CircleIcon: View {
    let systemName: String
    var filled = false

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: 17, weight: .medium))
            .foregroundStyle(filled ? Theme.background : Theme.textPrimary)
            .frame(width: 44, height: 44)
            .background(filled ? Theme.textPrimary : Theme.raised, in: Circle())
    }
}

/// Round back button that pops the navigation stack.
struct BackButton: View {
    var label = "Back"
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Button { dismiss() } label: { CircleIcon(systemName: "chevron.left") }
            .buttonStyle(.plain)
            .accessibilityLabel(label)
    }
}

// MARK: - Controls

/// Pill switch: white track with a glowing amber knob when on.
struct PowerSwitch: View {
    let isOn: Bool
    var isEnabled = true
    var label: String
    let onChange: (Bool) -> Void

    var body: some View {
        Button { onChange(!isOn) } label: {
            ZStack(alignment: isOn ? .trailing : .leading) {
                Capsule().fill(isOn && isEnabled ? Theme.textPrimary : Theme.track)
                Circle()
                    .fill(isOn && isEnabled ? Theme.accent : Color(hex: 0x6B707A))
                    .frame(width: 24, height: 24)
                    .shadow(color: isOn && isEnabled ? Theme.accent.opacity(0.6) : .clear, radius: 6)
                    .padding(3)
            }
            .frame(width: 50, height: 30)
            .frame(minWidth: 50, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .animation(.easeOut(duration: 0.18), value: isOn)
        .accessibilityLabel(label)
        .accessibilityValue(isOn ? "On" : "Off")
        .accessibilityAddTraits(.isToggle)
    }
}

/// Thin track with a white fill and a glowing amber knob. Shows the live
/// value while dragging and only calls `onCommit` when the finger lifts.
struct PillSlider: View {
    let value: Double
    @Binding var liveValue: Double?
    let onCommit: (Double) -> Void

    var body: some View {
        GeometryReader { geometry in
            let shown = liveValue ?? value
            let width = geometry.size.width
            let x = width * shown / 100
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.track).frame(height: 6)
                Capsule().fill(Theme.textPrimary).frame(width: max(6, x), height: 6)
                Circle()
                    .fill(Theme.accent)
                    .frame(width: 26, height: 26)
                    .shadow(color: Theme.accent.opacity(0.6), radius: 7)
                    .offset(x: min(max(x - 13, 0), width - 26))
            }
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { drag in
                        let fraction = drag.location.x / max(width, 1)
                        liveValue = min(max(fraction * 100, 1), 100).rounded()
                    }
                    .onEnded { _ in
                        if let liveValue { onCommit(liveValue) }
                        liveValue = nil
                    }
            )
        }
        .frame(height: 44)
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

/// Bulb icon inside a round chip that glows in the bulb's own colour.
struct LightChip: View {
    let light: Light
    var size: CGFloat = 40

    var body: some View {
        ZStack {
            Circle().fill(background).frame(width: size, height: size)
                .shadow(color: lit ? light.glowColor.opacity(0.55) : .clear, radius: 8)
            Image(systemName: "lightbulb")
                .font(.system(size: size * 0.45, weight: .regular))
                .foregroundStyle(foreground)
        }
        .accessibilityHidden(true)
    }

    private var lit: Bool { light.isOn && light.isReachable }

    private var background: Color {
        if !light.isReachable { return Color(hex: 0x2A1E1E) }
        return lit ? light.glowColor : Theme.chip
    }

    private var foreground: Color {
        if !light.isReachable { return Theme.coral }
        return lit ? Theme.onAccent : Theme.textSecondary
    }
}
