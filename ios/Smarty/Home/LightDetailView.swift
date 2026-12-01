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
        Preset(id: "Warm white", rgb: RGBColor(red: 1, green: 0.784, blue: 0.451)),
        Preset(id: "Daylight", rgb: RGBColor(red: 0.957, green: 0.945, blue: 0.91)),
        Preset(id: "Red", rgb: RGBColor(red: 1, green: 0.361, blue: 0.361)),
        Preset(id: "Green", rgb: RGBColor(red: 0.361, green: 0.839, blue: 0.541)),
        Preset(id: "Blue", rgb: RGBColor(red: 0.361, green: 0.545, blue: 1)),
        Preset(id: "Purple", rgb: RGBColor(red: 0.71, green: 0.42, blue: 1)),
    ]

    var body: some View {
        Group {
            if let light = home.light(id: lightID) {
                content(for: light)
            } else {
                ContentUnavailableView("Light not found", systemImage: "lightbulb.slash")
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func content(for light: Light) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header(for: light)

                if let error = home.error {
                    ErrorBanner(
                        error: error,
                        onRetry: { Task { await home.refresh() } },
                        onPairAgain: { Task { await app.unpair() } },
                        onDismiss: { home.error = nil }
                    )
                }

                if !light.isReachable {
                    unreachableCard(for: light)
                }

                Group {
                    powerCard(for: light)
                    if light.supportsDimming { brightnessCard(for: light) }
                    if light.supportsColor { colorCard(for: light) }
                }
                .disabled(!light.isReachable)
                .opacity(light.isReachable ? 1 : 0.4)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 28)
        }
    }

    private func header(for light: Light) -> some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(light.isOn && light.isReachable ? (light.color?.swiftUIColor ?? Color(hex: 0xFFE7B8)) : Theme.surfaceRaised)
                    .frame(width: 72, height: 72)
                BulbIcon(size: 30, color: light.isOn && light.isReachable ? Theme.onAccent : Theme.textSecondary)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(light.name)
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
                HStack(spacing: 6) {
                    Circle()
                        .fill(light.isReachable ? Theme.success : Theme.errorIcon)
                        .frame(width: 8, height: 8)
                    Text([home.roomName(forLightID: light.id), light.isReachable ? "Reachable" : "Not responding"]
                        .compactMap { $0 }
                        .joined(separator: " · "))
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
        }
        .padding(.horizontal, 4)
        .padding(.top, 4)
    }

    private func unreachableCard(for light: Light) -> some View {
        ErrorBanner(error: .lightUnreachable(lightName: light.name), onRetry: { Task { await home.refresh() } })
    }

    private func powerCard(for light: Light) -> some View {
        Card {
            Toggle(isOn: Binding(
                get: { light.isOn },
                set: { isOn in Task { await home.setPower(isOn, for: light.id) } }
            )) {
                Text("Power")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
            }
            .tint(Theme.accent)
        }
    }

    private func brightnessCard(for light: Light) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Brightness")
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                    Spacer()
                    Text("\(Int((liveBrightness ?? light.brightness ?? 0).rounded()))%")
                        .font(.headline)
                        .foregroundStyle(Theme.accent)
                        .monospacedDigit()
                }
                HStack(spacing: 12) {
                    Image(systemName: "sun.min")
                        .foregroundStyle(Theme.textSecondary)
                        .accessibilityHidden(true)
                    BrightnessSlider(value: light.brightness ?? 0, liveValue: $liveBrightness) { value in
                        Task { await home.setBrightness(value, for: light.id) }
                    }
                    Image(systemName: "sun.max")
                        .foregroundStyle(Theme.textSecondary)
                        .accessibilityHidden(true)
                }
                if !light.isOn {
                    Text("The light is off. Turn it on to see brightness changes.")
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
        }
    }

    private func colorCard(for light: Light) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 14) {
                Text("Color")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                ColorPad(color: light.color) { rgb in
                    Task { await home.setColor(rgb, for: light.id) }
                }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 6), spacing: 10) {
                    ForEach(presets) { preset in
                        Button {
                            Task { await home.setColor(preset.rgb, for: light.id) }
                        } label: {
                            Circle()
                                .fill(preset.color)
                                .frame(height: 44)
                                .overlay(Circle().stroke(.white, lineWidth: isSelected(preset, light) ? 3 : 0))
                        }
                        .accessibilityLabel(preset.id)
                    }
                }
            }
        }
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
