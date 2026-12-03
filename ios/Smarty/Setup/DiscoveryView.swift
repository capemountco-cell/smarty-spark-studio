import SwiftUI
import SmartyKit

/// Step 1: find the Hue Bridge, or enter its IP address.
struct DiscoveryView: View {
    @Bindable var model: SetupViewModel
    @FocusState private var addressFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 0) {
                    Wordmark()
                        .padding(.top, 16)

                    VStack(spacing: 10) {
                        Text("Find your Hue Bridge")
                            .font(Theme.title())
                            .foregroundStyle(Theme.textPrimary)
                        Text("Keep your iPhone on the same Wi‑Fi as the bridge. We’ll look for it now.")
                            .font(.system(size: 15))
                            .foregroundStyle(Theme.textSecondary)
                            .frame(maxWidth: 290)
                    }
                    .multilineTextAlignment(.center)
                    .padding(.top, 36)

                    BridgeHero()
                        .padding(.top, 8)

                    foundSection
                    manualSection
                        .padding(.top, 18)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)

            footer
        }
        .background(GlowBackground(tint: Theme.glowAmber, opacity: 0.30, center: UnitPoint(x: 0.5, y: 0.34)))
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
                        .frame(width: 40, height: 40)
                        .background(Theme.chip, in: Circle())
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Looking for bridges")
                            .font(.system(size: 17))
                            .foregroundStyle(Theme.textPrimary)
                        StatusLabel(text: "Searching your network", color: Theme.textSecondary, size: 12)
                    }
                    Spacer()
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 16)
                .auroraCard(Theme.glowViolet, opacity: 0.22, radius: 22)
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
                VStack(spacing: 8) {
                    Text("No bridge found yet.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                    Button("Search again") { Task { await model.discover() } }
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Theme.accent)
                        .frame(minHeight: 44)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private var manualSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Or enter the bridge IP (Hue app › Settings › Bridges)")
                .font(.system(size: 13))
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
                    .font(.system(size: 16))
                    .foregroundStyle(Theme.textPrimary)
                    .padding(.horizontal, 20)
                    .frame(height: 50)
                    .background(Color(hex: 0x121418), in: Capsule())
                    .overlay(Capsule().stroke(Theme.border))
                    .accessibilityLabel("Bridge IP address")

                Button(action: connect) {
                    Group {
                        if model.isConnecting {
                            ProgressView().tint(Theme.textPrimary)
                        } else {
                            Text("Connect").font(.system(size: 15, weight: .medium))
                        }
                    }
                    .foregroundStyle(Theme.textPrimary)
                    .padding(.horizontal, 20)
                    .frame(height: 50)
                    .overlay(Capsule().stroke(Color(hex: 0x3A3E46)))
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
                .font(.system(size: 12))
                .foregroundStyle(Theme.textTertiary)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 24)
        .padding(.top, 8)
        .padding(.bottom, 12)
    }

    private func connect() {
        addressFocused = false
        Task { await model.connectManually() }
    }
}

/// The bridge, sitting on soft glowing rings.
private struct BridgeHero: View {
    var body: some View {
        ZStack {
            Ellipse().stroke(Theme.accent.opacity(0.18), lineWidth: 1)
                .frame(width: 290, height: 120).offset(y: 60)
            Ellipse().stroke(Theme.accent.opacity(0.28), lineWidth: 1)
                .frame(width: 220, height: 86).offset(y: 60)
            Ellipse().fill(Theme.accent.opacity(0.16))
                .frame(width: 150, height: 56).offset(y: 60)
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(LinearGradient(colors: [Color(hex: 0xF4F5F7), Color(hex: 0xC9CDD3)], startPoint: .top, endPoint: .bottom))
                .frame(width: 116, height: 116)
                .shadow(color: .black.opacity(0.55), radius: 20, y: 24)
                .overlay {
                    Circle()
                        .fill(LinearGradient(colors: [.white, Color(hex: 0xDDE0E4)], startPoint: .top, endPoint: .bottom))
                        .frame(width: 50, height: 50)
                        .overlay(Circle().stroke(Theme.accent.opacity(0.45), lineWidth: 4))
                }
                .offset(y: -10)
        }
        .frame(height: 240)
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
                .frame(width: 40, height: 40)
                .background(Color(hex: 0x262930), in: Circle())
            VStack(alignment: .leading, spacing: 3) {
                Text(hub.name)
                    .font(.system(size: 17))
                    .foregroundStyle(Theme.textPrimary)
                StatusLabel(text: "Found · \(hub.host)", color: Theme.accent, size: 12)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textSecondary)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .auroraCard(Theme.glowViolet, opacity: 0.30, radius: 22)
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
