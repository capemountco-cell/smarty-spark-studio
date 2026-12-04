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
                Text("Step 2 of 2")
                    .font(.smarty(13, .medium))
                    .foregroundStyle(Theme.textSecondary)
                Spacer()
                Color.clear.frame(width: 44, height: 44)
            }
            .padding(.top, 4)

            ScrollView {
                VStack(spacing: 0) {
                    VStack(spacing: 10) {
                        Text("Press the link button")
                            .font(.smarty(30, .light, relativeTo: .largeTitle))
                            .foregroundStyle(Theme.textPrimary)
                        Text("It’s the big round button on top of your bridge. Then tap Pair within 30 seconds.")
                            .font(.smarty(15))
                            .foregroundStyle(Theme.textSecondary)
                            .frame(maxWidth: 300)
                    }
                    .multilineTextAlignment(.center)
                    .padding(.top, 22)

                    LinkButtonIllustration()

                    VStack(alignment: .leading, spacing: 14) {
                        step(1, "Walk to your Hue Bridge")
                        step(2, "Press the round button on top")
                        step(3, "Come back and tap Pair")
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .glass()

                    Text("\(hub.name) · \(hub.host)")
                        .font(.smarty(12))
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
                    .font(.smarty(12))
                    .foregroundStyle(Theme.textTertiary)
            }
            .padding(.bottom, 12)
        }
        .padding(.horizontal, 20)
        .background(GlowBackground(tint: nil))
        .toolbar(.hidden, for: .navigationBar)
    }

    private func step(_ number: Int, _ text: String) -> some View {
        HStack(spacing: 14) {
            Text("\(number)")
                .font(.smarty(13, .semibold))
                .foregroundStyle(Theme.textPrimary)
                .frame(width: 28, height: 28)
                .glass(radius: 9, fill: Theme.glassRaised)
            Text(text)
                .font(.smarty(15))
                .foregroundStyle(Theme.textPrimary)
        }
        .accessibilityElement(children: .combine)
    }
}

/// The link button on faint rings. Static on purpose: a repeating animation
/// here leaked into the navigation transition and made the screen bob.
private struct LinkButtonIllustration: View {
    var body: some View {
        ZStack {
            Circle().stroke(Color.white.opacity(0.08), lineWidth: 1).frame(width: 240, height: 240)
            Circle().stroke(Color.white.opacity(0.14), lineWidth: 1).frame(width: 186, height: 186)
            Circle()
                .fill(LinearGradient(colors: [.white, Color(hex: 0xD3D2CE)], startPoint: .top, endPoint: .bottom))
                .frame(width: 104, height: 104)
                .shadow(color: .black.opacity(0.6), radius: 18, y: 20)
            Image(systemName: "link")
                .font(.system(size: 30, weight: .regular))
                .foregroundStyle(Color(hex: 0x55534E))
        }
        .frame(height: 262)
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
