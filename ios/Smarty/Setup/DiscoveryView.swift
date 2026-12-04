import SwiftUI
import SmartyKit

/// Step 1: find the Hue Bridge, or enter its IP address. Nothing is lit yet,
/// so the screen stays neutral.
struct DiscoveryView: View {
    @Bindable var model: SetupViewModel
    @FocusState private var addressFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 0) {
                    Wordmark()
                        .padding(.top, 14)

                    VStack(spacing: 10) {
                        Text("Find your Hue Bridge")
                            .font(.smarty(30, .light, relativeTo: .largeTitle))
                            .foregroundStyle(Theme.textPrimary)
                        Text("Keep your iPhone on the same Wi‑Fi as the bridge. We’ll look for it now.")
                            .font(.smarty(15))
                            .foregroundStyle(Theme.textSecondary)
                            .frame(maxWidth: 300)
                    }
                    .multilineTextAlignment(.center)
                    .padding(.top, 34)

                    BridgeHero()

                    foundSection
                    manualSection
                        .padding(.top, 18)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)

            footer
        }
        .background(GlowBackground(tint: nil))
        .toolbar(.hidden, for: .navigationBar)
        .task {
            if !model.hasSearched { await model.discover() }
        }
    }

    @ViewBuilder
    private var foundSection: some View {
        VStack(spacing: 10) {
            if model.isSearching {
                HStack(spacing: 14) {
                    ProgressView().tint(Theme.textPrimary)
                        .frame(width: 44, height: 44)
                        .glass(radius: 12)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Looking for bridges")
                            .font(.smarty(17, .medium))
                            .foregroundStyle(Theme.textPrimary)
                        Text("Searching your network")
                            .font(.smarty(13))
                            .foregroundStyle(Theme.textSecondary)
                    }
                    Spacer()
                }
                .padding(14)
                .glass()
            }

            ForEach(model.hubs) { hub in
                Button {
                    model.selectedHub = hub
                } label: {
                    HubRow(hub: hub)
                }
                .buttonStyle(.plain)
            }

            if let error = model.discoveryError {
                ErrorBanner(error: error, onRetry: { Task { await model.discover() } })
            } else if model.hasSearched, !model.isSearching, model.hubs.isEmpty {
                VStack(spacing: 4) {
                    Text("No bridge found yet.")
                        .font(.smarty(14))
                        .foregroundStyle(Theme.textSecondary)
                    Button("Search again") { Task { await model.discover() } }
                        .font(.smarty(14, .semibold))
                        .foregroundStyle(Theme.textPrimary)
                        .frame(minHeight: 44)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private var manualSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Or enter the bridge IP (Hue app › Settings › Bridges)")
                .font(.smarty(13))
                .foregroundStyle(Theme.textSecondary)
                .padding(.horizontal, 4)
            HStack(spacing: 10) {
                TextField("", text: $model.manualAddress, prompt: Text("192.168.1.20").foregroundStyle(Theme.textTertiary))
                    .keyboardType(.numbersAndPunctuation)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.go)
                    .focused($addressFocused)
                    .onSubmit { connect() }
                    .font(.smarty(16))
                    .foregroundStyle(Theme.textPrimary)
                    .padding(.horizontal, 16)
                    .frame(height: 52)
                    .glass(radius: 16)
                    .accessibilityLabel("Bridge IP address")

                Button(action: connect) {
                    Group {
                        if model.isConnecting {
                            ProgressView().tint(Theme.textPrimary)
                        } else {
                            Text("Connect").font(.smarty(15, .semibold))
                        }
                    }
                    .foregroundStyle(Theme.textPrimary)
                    .padding(.horizontal, 18)
                    .frame(height: 52)
                    .glass(radius: 16, fill: Theme.glassRaised)
                }
                .buttonStyle(.plain)
                .disabled(!model.canConnectManually)
                .opacity(model.canConnectManually ? 1 : 0.5)
            }
        }
    }

    private var footer: some View {
        VStack(spacing: 12) {
            if let hub = model.hubs.first {
                PrimaryPillButton(action: { model.selectedHub = hub }) {
                    Text("Continue")
                }
            }
            Text("Tap Allow when iOS asks to find devices on your network.")
                .font(.smarty(12))
                .foregroundStyle(Theme.textTertiary)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 12)
    }

    private func connect() {
        addressFocused = false
        Task { await model.connectManually() }
    }
}

/// The bridge on faint neutral rings.
private struct BridgeHero: View {
    var body: some View {
        ZStack {
            Ellipse().stroke(Color.white.opacity(0.10), lineWidth: 1)
                .frame(width: 290, height: 110).offset(y: 58)
            Ellipse().stroke(Color.white.opacity(0.16), lineWidth: 1)
                .frame(width: 210, height: 78).offset(y: 58)
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(LinearGradient(colors: [Color(hex: 0xF4F4F2), Color(hex: 0xC9C8C4)], startPoint: .top, endPoint: .bottom))
                .frame(width: 112, height: 112)
                .shadow(color: .black.opacity(0.6), radius: 20, y: 22)
                .overlay {
                    Circle()
                        .fill(LinearGradient(colors: [.white, Color(hex: 0xDDDCD8)], startPoint: .top, endPoint: .bottom))
                        .frame(width: 48, height: 48)
                        .shadow(color: .black.opacity(0.15), radius: 2, y: 1)
                }
                .offset(y: -8)
        }
        .frame(height: 230)
        .frame(maxWidth: .infinity)
        .accessibilityHidden(true)
    }
}

private struct HubRow: View {
    let hub: DiscoveredHub

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "square.dashed.inset.filled")
                .font(.system(size: 18))
                .foregroundStyle(Theme.textPrimary)
                .frame(width: 44, height: 44)
                .glass(radius: 12, fill: Theme.glassRaised)
            VStack(alignment: .leading, spacing: 2) {
                Text(hub.name)
                    .font(.smarty(17, .medium))
                    .foregroundStyle(Theme.textPrimary)
                Text("Found · \(hub.host)")
                    .font(.smarty(13))
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textSecondary)
        }
        .padding(14)
        .glass()
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityHint("Pair with this bridge")
    }
}

#Preview {
    NavigationStack {
        DiscoveryView(model: SetupViewModel(provider: MockLightProvider(paired: false)))
    }
    .preferredColorScheme(.dark)
}
