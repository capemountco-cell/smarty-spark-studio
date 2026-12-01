import SwiftUI
import SmartyKit

struct PairingView: View {
    let model: SetupViewModel
    let hub: DiscoveredHub
    let onPaired: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Press the link button")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
                (Text("Press the round button on top of your Hue Bridge, then tap ")
                    + Text("Pair").bold().foregroundStyle(Theme.textPrimary)
                    + Text(" within 30 seconds."))
                    .font(.callout)
                    .foregroundStyle(Theme.textSecondary)
            }

            BridgeIllustration()
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)

            Text("\(hub.name) · \(hub.host)")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .frame(maxWidth: .infinity)

            if let error = model.pairingError {
                ErrorBanner(error: error)
            }

            Spacer(minLength: 0)

            Button {
                Task {
                    if await model.pair() { onPaired() }
                }
            } label: {
                Group {
                    if model.isPairing {
                        ProgressView().tint(Theme.onAccent)
                    } else {
                        Text("Pair").font(.headline.weight(.bold))
                    }
                }
                .foregroundStyle(Theme.onAccent)
                .frame(maxWidth: .infinity)
                .frame(height: 54)
                .background(Theme.accent, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .disabled(model.isPairing)

            Text("The pairing key is stored only in your iPhone's Keychain.")
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 24)
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Simple drawing of the bridge with its link button.
private struct BridgeIllustration: View {
    @State private var pulse = false

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 44, style: .continuous)
                .fill(LinearGradient(colors: [Color(hex: 0xF4F4F6), Color(hex: 0xDADCE1)], startPoint: .top, endPoint: .bottom))
                .frame(width: 200, height: 200)
            Circle()
                .stroke(Theme.accent.opacity(pulse ? 0.25 : 0.6), lineWidth: 6)
                .frame(width: pulse ? 116 : 104, height: pulse ? 116 : 104)
            Circle()
                .fill(.white)
                .frame(width: 96, height: 96)
            Image(systemName: "link")
                .font(.system(size: 32, weight: .medium))
                .foregroundStyle(Color(hex: 0x5B606B))
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) { pulse = true }
        }
        .accessibilityElement()
        .accessibilityLabel("Hue Bridge with the link button highlighted")
    }
}

#Preview {
    NavigationStack {
        PairingView(model: SetupViewModel(provider: MockLightProvider(paired: false)),
                    hub: MockLightProvider.sampleHub, onPaired: {})
    }
    .preferredColorScheme(.dark)
}
