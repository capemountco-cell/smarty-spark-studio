import SwiftUI
import SmartyKit

/// Shown once after pairing: what Smarty found, then on to the lights.
/// The glow is the mix of whatever is lit right now.
struct ConnectedView: View {
    let provider: any LightProvider
    let onContinue: () -> Void

    @State private var lights: [Light]?
    @State private var roomNames: [String] = []
    @State private var sceneCount: Int?

    var body: some View {
        VStack(spacing: 0) {
            Wordmark()
                .padding(.top, 14)

            VStack(spacing: 6) {
                if let lights {
                    Text("\(lights.count)")
                        .font(.smarty(96, .light, relativeTo: .largeTitle))
                        .foregroundStyle(Theme.textPrimary)
                    Text(lights.count == 1 ? "light found" : "lights found")
                        .font(.smarty(15))
                        .foregroundStyle(Theme.textSecondary)
                    HStack(spacing: 6) {
                        ForEach(lights.prefix(12)) { LightDot(light: $0) }
                    }
                    .padding(.top, 10)
                } else {
                    Image(systemName: "checkmark")
                        .font(.system(size: 52, weight: .light))
                        .foregroundStyle(Theme.textPrimary)
                        .frame(height: 110)
                }
            }
            .padding(.top, 70)
            .accessibilityElement(children: .combine)

            VStack(spacing: 10) {
                Text("You’re connected")
                    .font(.smarty(30, .light, relativeTo: .largeTitle))
                    .foregroundStyle(Theme.textPrimary)
                Text(summary)
                    .font(.smarty(15))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(maxWidth: 300)
            }
            .multilineTextAlignment(.center)
            .padding(.top, 40)

            if !roomNames.isEmpty {
                HStack(spacing: 8) {
                    ForEach(roomNames.prefix(3), id: \.self) { name in
                        Text(name)
                            .font(.smarty(13, .medium))
                            .foregroundStyle(Theme.textPrimary)
                            .lineLimit(1)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .glass(radius: 14)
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
        .padding(.horizontal, 20)
        .background(GlowBackground(tint: lights.flatMap { LightMix.color(of: $0) }))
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
        if let fetched = try? await provider.fetchLights() { lights = fetched }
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
