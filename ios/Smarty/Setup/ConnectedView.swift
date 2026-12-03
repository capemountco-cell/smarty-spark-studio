import SwiftUI
import SmartyKit

/// Shown once after pairing: what Smarty found, then on to the lights.
struct ConnectedView: View {
    let provider: any LightProvider
    let onContinue: () -> Void

    @State private var lightCount: Int?
    @State private var roomNames: [String] = []
    @State private var sceneCount: Int?

    var body: some View {
        VStack(spacing: 0) {
            Wordmark()
                .padding(.top, 16)

            ZStack {
                Circle().stroke(Color(hex: 0x1F2A25), lineWidth: 6)
                Circle().stroke(Theme.success, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                VStack(spacing: 4) {
                    if let lightCount {
                        Text("\(lightCount)")
                            .font(.system(size: 64, weight: .light))
                            .foregroundStyle(Theme.textPrimary)
                        StatusLabel(text: lightCount == 1 ? "Light found" : "Lights found", color: Theme.success, size: 12)
                    } else {
                        Image(systemName: "checkmark")
                            .font(.system(size: 44, weight: .light))
                            .foregroundStyle(Theme.textPrimary)
                        StatusLabel(text: "Paired", color: Theme.success, size: 12)
                    }
                }
            }
            .frame(width: 236, height: 236)
            .padding(.top, 50)
            .accessibilityElement(children: .combine)

            VStack(spacing: 10) {
                Text("You’re connected")
                    .font(Theme.title())
                    .foregroundStyle(Theme.textPrimary)
                Text(summary)
                    .font(.system(size: 15))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(maxWidth: 290)
            }
            .multilineTextAlignment(.center)
            .padding(.top, 34)

            if !roomNames.isEmpty {
                HStack(spacing: 10) {
                    ForEach(roomNames.prefix(3), id: \.self) { name in
                        Text(name)
                            .font(.system(size: 13))
                            .foregroundStyle(Color(hex: 0xDADCE0))
                            .lineLimit(1)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Theme.surface, in: Capsule())
                    }
                }
                .padding(.top, 24)
            }

            Spacer()

            PrimaryPillButton(action: onContinue) {
                Text("Go to my lights")
            }
            .padding(.bottom, 12)
        }
        .padding(.horizontal, 24)
        .background(GlowBackground(tint: Theme.glowGreen, opacity: 0.30, center: UnitPoint(x: 0.5, y: 0.34)))
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden()
        .task { await load() }
    }

    private var summary: String {
        var parts: [String] = []
        if !roomNames.isEmpty { parts.append("\(roomNames.count) room\(roomNames.count == 1 ? "" : "s")") }
        if let sceneCount, sceneCount > 0 { parts.append("\(sceneCount) scene\(sceneCount == 1 ? "" : "s")") }
        let found = parts.isEmpty ? "" : " Found " + parts.joined(separator: " and ") + "."
        return "Smarty is paired with your Hue Bridge." + found
    }

    private func load() async {
        if let lights = try? await provider.fetchLights() { lightCount = lights.count }
        if let rooms = try? await provider.fetchRooms() { roomNames = rooms.map(\.name) }
        if let scenes = try? await provider.fetchScenes() { sceneCount = scenes.count }
    }
}

#Preview {
    NavigationStack {
        ConnectedView(provider: MockLightProvider(), onContinue: {})
    }
    .preferredColorScheme(.dark)
}
