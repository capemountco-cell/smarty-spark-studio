import SwiftUI
import SmartyKit

/// Colours and shapes from the approved mockup.
enum Theme {
    static let background = Color(hex: 0x0F1115)
    static let surface = Color(hex: 0x1A1D23)
    static let surfaceRaised = Color(hex: 0x262A33)
    static let border = Color(hex: 0x333844)
    static let textPrimary = Color(hex: 0xF2F2F4)
    static let textSecondary = Color(hex: 0xA3A8B3)
    static let accent = Color(hex: 0xFFB02E)
    static let onAccent = Color(hex: 0x1A1206)
    static let errorText = Color(hex: 0xFFB4AD)
    static let errorIcon = Color(hex: 0xFF8A80)
    static let errorBackground = Color(hex: 0xFF5C5C).opacity(0.12)
    static let success = Color(hex: 0x5BD68A)
    static let toggleOff = Color(hex: 0x3A3F4A)

    static let cardRadius: CGFloat = 18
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

/// Small uppercase section header, e.g. "LIVING ROOM".
struct SectionHeader: View {
    let title: String
    var trailing: String? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title.uppercased())
                .font(.footnote.weight(.semibold))
                .tracking(0.5)
            Spacer()
            if let trailing {
                Text(trailing).font(.footnote)
            }
        }
        .foregroundStyle(Theme.textSecondary)
        .padding(.horizontal, 4)
    }
}

/// Rounded dark card used throughout.
struct Card<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous))
    }
}

struct BulbIcon: View {
    var size: CGFloat = 20
    var color: Color

    var body: some View {
        Image(systemName: "lightbulb")
            .font(.system(size: size, weight: .medium))
            .foregroundStyle(color)
    }
}

extension LightColor {
    /// Swatch colour for display (full brightness).
    var swiftUIColor: Color {
        let rgb = ColorConversion.rgb(from: self)
        return Color(.sRGB, red: rgb.red, green: rgb.green, blue: rgb.blue, opacity: 1)
    }
}
