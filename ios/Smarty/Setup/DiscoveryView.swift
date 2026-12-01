import SwiftUI
import SmartyKit

struct DiscoveryView: View {
    @Bindable var model: SetupViewModel
    @FocusState private var addressFocused: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                header
                hero
                foundSection
                manualSection
                permissionNote
            }
            .padding(.horizontal, 20)
            .padding(.top, 24)
            .padding(.bottom, 32)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.background.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .task {
            if !model.hasSearched { await model.discover() }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("SMARTY")
                .font(.subheadline.weight(.semibold))
                .tracking(0.3)
                .foregroundStyle(Theme.accent)
            Text("Find your Hue Bridge")
                .font(.system(size: 32, weight: .bold))
                .foregroundStyle(Theme.textPrimary)
            Text("Make sure your iPhone is on the same Wi‑Fi as the bridge.")
                .font(.callout)
                .foregroundStyle(Theme.textSecondary)
        }
    }

    private var hero: some View {
        ZStack {
            Circle().fill(Theme.accent.opacity(0.10)).frame(width: 132, height: 132)
            Circle().fill(Theme.accent.opacity(0.18)).frame(width: 88, height: 88)
            BulbIcon(size: 36, color: Theme.accent)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 150)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var foundSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(
                title: "Found on your network",
                trailing: model.isSearching ? nil : "\(model.hubs.count) bridge\(model.hubs.count == 1 ? "" : "s")"
            )

            if model.isSearching {
                HStack(spacing: 12) {
                    ProgressView()
                    Text("Searching your network…")
                        .foregroundStyle(Theme.textSecondary)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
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
                Button("Search again") { Task { await model.discover() } }
                    .font(.subheadline.weight(.semibold))
            }
        }
    }

    private var manualSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Or enter it manually")
            Text("Bridge IP address (Hue app › Settings › Bridges)")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
            HStack(spacing: 10) {
                TextField("", text: $model.manualAddress, prompt: Text("192.168.1.20").foregroundStyle(Theme.textSecondary))
                    .keyboardType(.numbersAndPunctuation)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.go)
                    .focused($addressFocused)
                    .onSubmit { connect() }
                    .font(.body)
                    .foregroundStyle(Theme.textPrimary)
                    .padding(.horizontal, 14)
                    .frame(height: 50)
                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.border))
                    .accessibilityLabel("Bridge IP address")

                Button(action: connect) {
                    Group {
                        if model.isConnecting {
                            ProgressView()
                        } else {
                            Text("Connect").font(.body.weight(.semibold))
                        }
                    }
                    .foregroundStyle(Theme.textPrimary)
                    .padding(.horizontal, 18)
                    .frame(height: 50)
                    .background(Theme.surfaceRaised, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .disabled(!model.canConnectManually)
            }
        }
    }

    private var permissionNote: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "info.circle")
                .foregroundStyle(Theme.accent)
                .accessibilityHidden(true)
            (Text("iOS will ask to find devices on your local network. Tap ")
                + Text("Allow").bold()
                + Text(" so Smarty can reach your bridge."))
                .font(.subheadline)
                .foregroundStyle(Theme.textPrimary.opacity(0.9))
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.accent.opacity(0.10), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func connect() {
        addressFocused = false
        Task { await model.connectManually() }
    }
}

private struct HubRow: View {
    let hub: DiscoveredHub

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "square.dashed.inset.filled")
                .font(.system(size: 20))
                .foregroundStyle(Theme.textPrimary)
                .frame(width: 44, height: 44)
                .background(Theme.surfaceRaised, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(hub.name)
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Text(hub.host)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textSecondary)
        }
        .padding(16)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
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
