import SwiftUI
import SmartyKit

/// Step 2: press the link button, then Pair.
struct PairingView: View {
    let model: SetupViewModel
    let hub: DiscoveredHub
    let onPaired: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                BackButton()
                Spacer()
                StatusLabel(text: "Step 2 of 2", color: Theme.textSecondary, size: 12)
                Spacer()
                Color.clear.frame(width: 44, height: 44)
            }
            .padding(.top, 4)

            ScrollView {
                VStack(spacing: 0) {
                    VStack(spacing: 10) {
                        Text("Press the link button")
                            .font(Theme.title())
                            .foregroundStyle(Theme.textPrimary)
                        Text("It’s the big round button on top of your bridge. Then tap Pair within 30 seconds.")
                            .font(.system(size: 15))
                            .foregroundStyle(Theme.textSecondary)
                            .frame(maxWidth: 300)
                    }
                    .multilineTextAlignment(.center)
                    .padding(.top, 24)

                    LinkButtonIllustration()

                    stepsCard

                    Text("\(hub.name) · \(hub.host)")
                        .font(.footnote)
                        .foregroundStyle(Theme.textTertiary)
                        .padding(.top, 12)

                    if let error = model.pairingError {
                        ErrorBanner(error: error)
                            .padding(.top, 14)
                    }
                }
                .padding(.bottom, 16)
            }

            VStack(spacing: 12) {
                PrimaryPillButton(action: {
                    Task {
                        if await model.pair() { onPaired() }
                    }
                }) {
                    if model.isPairing {
                        ProgressView().tint(Theme.background)
                    } else {
                        Text("Pair")
                    }
                }
                .disabled(model.isPairing)

                Text("Your key is stored only in this iPhone’s Keychain.")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.textTertiary)
            }
            .padding(.bottom, 12)
        }
        .padding(.horizontal, 24)
        .background(GlowBackground(tint: Theme.glowPurple, opacity: 0.30, center: UnitPoint(x: 0.5, y: 0.34)))
        .toolbar(.hidden, for: .navigationBar)
    }

    private var stepsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            step(1, "Walk to your Hue Bridge")
            step(2, "Press the round button on top")
            step(3, "Come back and tap Pair")
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .auroraCard(Theme.glowPurple, opacity: 0.26, from: .topLeading)
    }

    private func step(_ number: Int, _ text: String) -> some View {
        HStack(spacing: 14) {
            Text("\(number)")
                .font(.system(size: 13))
                .foregroundStyle(Theme.violetLabel)
                .frame(width: 28, height: 28)
                .overlay(Circle().stroke(Color(hex: 0x3A3E46)))
            Text(text)
                .font(.system(size: 15))
                .foregroundStyle(Color(hex: 0xDADCE0))
        }
        .accessibilityElement(children: .combine)
    }
}

/// The link button in concentric glowing rings. Static on purpose: a
/// repeating animation here leaked into the navigation transition and made
/// the whole screen bob up and down.
private struct LinkButtonIllustration: View {
    var body: some View {
        ZStack {
            Circle().stroke(Theme.glowPurple.opacity(0.35), lineWidth: 1).frame(width: 250, height: 250)
            Circle().stroke(Theme.glowPurple.opacity(0.55), lineWidth: 1).frame(width: 196, height: 196)
            Circle()
                .fill(RadialGradient(colors: [Theme.glowPurple.opacity(0.45), Theme.glowPurple.opacity(0)],
                                     center: .center, startRadius: 0, endRadius: 72))
                .frame(width: 144, height: 144)
            Circle()
                .fill(LinearGradient(colors: [.white, Color(hex: 0xD3D6DB)], startPoint: .top, endPoint: .bottom))
                .frame(width: 104, height: 104)
                .overlay(Circle().stroke(Theme.glowPurple.opacity(0.6), lineWidth: 6).padding(-6))
                .shadow(color: .black.opacity(0.55), radius: 18, y: 20)
            Image(systemName: "link")
                .font(.system(size: 30, weight: .regular))
                .foregroundStyle(Color(hex: 0x5B4A8A))
        }
        .frame(height: 270)
        .frame(maxWidth: .infinity)
        .accessibilityElement()
        .accessibilityLabel("Hue Bridge link button")
    }
}

#Preview {
    NavigationStack {
        PairingView(model: SetupViewModel(provider: MockLightProvider(paired: false)),
                    hub: MockLightProvider.sampleHub, onPaired: {})
    }
    .preferredColorScheme(.dark)
}
