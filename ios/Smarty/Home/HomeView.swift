import SwiftUI
import SmartyKit

/// Rooms & Lights, plus navigation to Light detail, Scenes and Settings.
struct HomeView: View {
    let app: AppModel
    @State private var home: HomeViewModel
    @State private var showingSettings = false

    init(app: AppModel) {
        self.app = app
        _home = State(initialValue: HomeViewModel(provider: app.provider))
    }

    var body: some View {
        NavigationStack {
            LightsView(home: home, app: app, showingSettings: $showingSettings)
                .navigationDestination(for: HomeRoute.self) { route in
                    switch route {
                    case .light(let id):
                        LightDetailView(home: home, app: app, lightID: id)
                    case .scenes:
                        ScenesView(home: home, app: app)
                    }
                }
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView(app: app)
        }
        .task { await home.refresh() }
    }
}

enum HomeRoute: Hashable {
    case light(String)
    case scenes
}

struct LightsView: View {
    let home: HomeViewModel
    let app: AppModel
    @Binding var showingSettings: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header

                if let error = home.error {
                    ErrorBanner(
                        error: error,
                        onRetry: { Task { await home.refresh() } },
                        onPairAgain: { Task { await app.unpair() } },
                        onDismiss: { home.error = nil }
                    )
                }

                if !home.hasLoaded {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                        .padding(.top, 60)
                } else if home.lights.isEmpty && home.error == nil {
                    ContentUnavailableView(
                        "No lights yet",
                        systemImage: "lightbulb.slash",
                        description: Text("Add lights in the Hue app, then pull down to refresh.")
                    )
                    .padding(.top, 40)
                } else {
                    ForEach(home.sections) { section in
                        VStack(alignment: .leading, spacing: 8) {
                            SectionHeader(title: section.title, trailing: section.summary)
                            VStack(spacing: 0) {
                                ForEach(Array(section.lights.enumerated()), id: \.element.id) { index, light in
                                    if index > 0 {
                                        Divider().overlay(Theme.surfaceRaised).padding(.leading, 66)
                                    }
                                    LightRow(light: light) { isOn in
                                        Task { await home.setPower(isOn, for: light.id) }
                                    }
                                }
                            }
                            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous))
                        }
                    }
                }

                if home.hasLoaded {
                    Text("Pull down to refresh")
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 8)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .refreshable { await home.refresh() }
        .background(Theme.background.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }

    private var header: some View {
        HStack {
            Text("Lights")
                .font(.system(size: 32, weight: .bold))
                .foregroundStyle(Theme.textPrimary)
            Spacer()
            NavigationLink(value: HomeRoute.scenes) {
                CircleIcon(systemName: "sparkles")
            }
            .accessibilityLabel("Scenes")
            Button { showingSettings = true } label: {
                CircleIcon(systemName: "gearshape")
            }
            .accessibilityLabel("Settings")
        }
        .padding(.horizontal, 4)
        .padding(.top, 8)
    }
}

struct CircleIcon: View {
    let systemName: String

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: 18, weight: .medium))
            .foregroundStyle(Theme.textPrimary)
            .frame(width: 44, height: 44)
            .background(Theme.surface, in: Circle())
    }
}

/// One light: icon, name and state (tap for detail), plus a power switch.
struct LightRow: View {
    let light: Light
    let onToggle: (Bool) -> Void

    var body: some View {
        HStack(spacing: 12) {
            NavigationLink(value: HomeRoute.light(light.id)) {
                HStack(spacing: 12) {
                    ZStack {
                        Circle().fill(bulbBackground).frame(width: 40, height: 40)
                        BulbIcon(size: 18, color: bulbForeground)
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text(light.name)
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Theme.textPrimary)
                            .lineLimit(1)
                        Text(status)
                            .font(.footnote)
                            .foregroundStyle(light.isReachable ? Theme.textSecondary : Theme.errorText)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Toggle(isOn: Binding(get: { light.isOn }, set: onToggle)) {
                Text("Power for \(light.name)")
            }
            .labelsHidden()
            .tint(Theme.accent)
            .disabled(!light.isReachable)
            .opacity(light.isReachable ? 1 : 0.4)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(minHeight: 48)
    }

    private var status: String {
        if !light.isReachable { return "Not responding · check the wall switch" }
        guard light.isOn else { return "Off" }
        if let brightness = light.brightness { return "On · \(Int(brightness.rounded()))%" }
        return "On"
    }

    private var bulbBackground: Color {
        if !light.isReachable { return Color(hex: 0x2A1F22) }
        guard light.isOn else { return Theme.surfaceRaised }
        return light.color?.swiftUIColor ?? Color(hex: 0xFFE7B8)
    }

    private var bulbForeground: Color {
        if !light.isReachable { return Theme.errorIcon }
        return light.isOn ? Theme.onAccent : Theme.textSecondary
    }
}

#Preview {
    HomeView(app: AppModel(provider: MockLightProvider()))
        .preferredColorScheme(.dark)
}
