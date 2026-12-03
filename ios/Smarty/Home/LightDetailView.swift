import SwiftUI
import SmartyKit

struct LightDetailView: View {
    let home: HomeViewModel
    let app: AppModel
    let lightID: String

    @State private var liveBrightness: Double?

    private struct Preset: Identifiable {
        let id: String
        let rgb: RGBColor
        var color: Color { Color(.sRGB, red: rgb.red, green: rgb.green, blue: rgb.blue, opacity: 1) }
    }

    private let presets: [Preset] = [
        Preset(id: "Warm white", rgb: RGBColor(red: 0.949, green: 0.780, blue: 0.475)),
        Preset(id: "Daylight", rgb: RGBColor(red: 0.957, green: 0.945, blue: 0.91)),
        Preset(id: "Cool", rgb: RGBColor(red: 0.749, green: 0.851, blue: 1)),
        Preset(id: "Sunset", rgb: RGBColor(red: 1, green: 0.541, blue: 0.361)),
        Preset(id: "Lavender", rgb: RGBColor(red: 0.718, green: 0.608, blue: 1)),
        Preset(id: "Ocean", rgb: RGBColor(red: 0.310, green: 0.663, blue: 0.788)),
    ]

    var body: some View {
        Group {
            if let light = home.light(id: lightID) {
                content(for: light)
            } else {
                VStack {
                    HStack { BackButton(label: "Back to lights"); Spacer() }
                    ContentUnavailableView("Light not found", systemImage: "lightbulb.slash")
                }
                .padding(.horizontal, 20)
                .background(Theme.background.ignoresSafeArea())
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    private func content(for light: Light) -> some View {
        let lit = light.isOn && light.isReachable
        return VStack(spacing: 0) {
            header(for: light)
                .padding(.horizontal, 20)

            ScrollView {
                VStack(spacing: 14) {
                    if let error = home.error {
                        ErrorBanner(
                            error: error,
                            onRetry: { Task { await home.refresh() } },
                            onPairAgain: { Task { await app.unpair() } },
                            onDismiss: { home.error = nil }
                        )
                    }

                    if !light.isReachable {
                        ErrorBanner(error: .lightUnreachable(lightName: light.name), onRetry: { Task { await home.refresh() } })
                    }

                    ring(for: light)
                        .padding(.vertical, 14)

                    Group {
                        if light.supportsDimming { brightnessCard(for: light) }
                        if light.supportsColor { colorCard(for: light) }
                    }
                    .disabled(!light.isReachable)
                    .opacity(light.isReachable ? 1 : 0.4)
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 30)
            }
        }
        .background(GlowBackground(tint: lit ? light.glowColor : Theme.glowViolet,
                                   opacity: lit ? 0.30 : 0.18,
                                   center: UnitPoint(x: 0.5, y: 0.26)))
    }

    private func header(for light: Light) -> some View {
        HStack {
            BackButton(label: "Back to lights")
            Spacer()
            VStack(spacing: 2) {
                Text(light.name)
                    .font(.system(size: 17))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                if let room = home.roomName(forLightID: light.id) {
                    StatusLabel(text: room, color: Theme.textSecondary)
                }
            }
            Spacer()
            Button {
                Task { await home.setPower(!light.isOn, for: light.id) }
            } label: {
                CircleIcon(systemName: "power", filled: light.isOn && light.isReachable)
            }
            .buttonStyle(.plain)
            .disabled(!light.isReachable)
            .accessibilityLabel(light.isOn ? "Turn off \(light.name)" : "Turn on \(light.name)")
        }
        .padding(.top, 4)
    }

    private func ring(for light: Light) -> some View {
        let lit = light.isOn && light.isReachable
        let shown = liveBrightness ?? light.brightness ?? (light.isOn ? 100 : 0)
        let fraction = lit ? shown / 100 : 0
        return ZStack {
            Circle().stroke(Color(hex: 0x24221E), lineWidth: 5)
            Circle()
                .trim(from: 0, to: fraction)
                .stroke(light.glowColor, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .shadow(color: light.glowColor.opacity(0.5), radius: 6)
            VStack(spacing: 2) {
                HStack(alignment: .top, spacing: 2) {
                    Text(lit ? "\(Int(shown.rounded()))" : "Off")
                        .font(.system(size: 72, weight: .light))
                        .foregroundStyle(Theme.textPrimary)
                        .monospacedDigit()
                    if lit {
                        Text("%")
                            .font(.system(size: 22, weight: .light))
                            .foregroundStyle(Color(hex: 0xC8CBD1))
                            .padding(.top, 12)
                    }
                }
                StatusLabel(text: ringLabel(for: light), color: ringLabelColor(for: light), size: 12)
            }
        }
        .frame(width: 220, height: 220)
        .animation(.easeOut(duration: 0.2), value: fraction)
        .accessibilityElement(children: .combine)
    }

    private func ringLabel(for light: Light) -> String {
        if !light.isReachable { return "Not responding" }
        return light.isOn ? "On" : "Tap power to turn on"
    }

    private func ringLabelColor(for light: Light) -> Color {
        if !light.isReachable { return Theme.coral }
        return light.isOn ? Theme.accent : Theme.textSecondary
    }

    private func brightnessCard(for light: Light) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("Brightness")
                    .font(.system(size: 15))
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                Text("\(Int((liveBrightness ?? light.brightness ?? 0).rounded()))%")
                    .font(.system(size: 15))
                    .foregroundStyle(Theme.textSecondary)
                    .monospacedDigit()
            }
            PillSlider(value: light.brightness ?? 0, liveValue: $liveBrightness) { value in
                Task { await home.setBrightness(value, for: light.id) }
            }
            HStack {
                Text("Dim")
                Spacer()
                Text("Bright")
            }
            .font(.system(size: 12))
            .foregroundStyle(Theme.textMuted)
            .accessibilityHidden(true)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 18)
        .background(Theme.surfaceAlt, in: RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous))
    }

    private func colorCard(for light: Light) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Colour")
                .font(.system(size: 15))
                .foregroundStyle(Theme.textPrimary)
            ColorPad(color: light.color) { rgb in
                Task { await home.setColor(rgb, for: light.id) }
            }
            HStack {
                ForEach(presets) { preset in
                    Button {
                        Task { await home.setColor(preset.rgb, for: light.id) }
                    } label: {
                        Circle()
                            .fill(preset.color)
                            .frame(width: 40, height: 40)
                            .padding(2)
                            .overlay(Circle().stroke(Theme.textPrimary, lineWidth: isSelected(preset, light) ? 2 : 0))
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(preset.id)
                    if preset.id != presets.last?.id { Spacer(minLength: 0) }
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 18)
        .background(Theme.surfaceAlt, in: RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous))
    }

    private func isSelected(_ preset: Preset, _ light: Light) -> Bool {
        guard let current = light.color else { return false }
        let target = light.gamut?.clamped(ColorConversion.xy(from: preset.rgb)) ?? ColorConversion.xy(from: preset.rgb)
        return abs(current.x - target.x) < 0.01 && abs(current.y - target.y) < 0.01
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
