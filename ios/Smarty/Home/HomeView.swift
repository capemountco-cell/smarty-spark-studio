import SwiftUI
import SmartyKit

enum HomeTab: Hashable {
    case lights
    case scenes
}

enum HomeRoute: Hashable {
    case light(String)
}

/// Lights and Scenes tabs with a floating pill tab bar; Light detail is pushed.
struct HomeView: View {
    let app: AppModel
    @State private var home: HomeViewModel
    @State private var tab: HomeTab = .lights
    @State private var showingSettings = false

    init(app: AppModel) {
        self.app = app
        _home = State(initialValue: HomeViewModel(provider: app.provider))
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                Group {
                    switch tab {
                    case .lights:
                        LightsView(home: home, app: app, tab: $tab, showingSettings: $showingSettings)
                    case .scenes:
                        ScenesView(home: home, app: app)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                FloatingTabBar(tab: $tab)
                    .padding(.bottom, 8)
            }
            .background(Theme.background.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: HomeRoute.self) { route in
                switch route {
                case .light(let id):
                    LightDetailView(home: home, app: app, lightID: id)
                }
            }
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView(app: app)
        }
        .task { await home.refresh() }
    }
}

/// Floating pill with Lights and Scenes.
struct FloatingTabBar: View {
    @Binding var tab: HomeTab

    var body: some View {
        HStack(spacing: 4) {
            item(.lights, title: "Lights", systemImage: "lightbulb")
            item(.scenes, title: "Scenes", systemImage: "sparkles")
        }
        .padding(6)
        .background(Color(hex: 0x1E2025).opacity(0.94), in: Capsule())
        .shadow(color: .black.opacity(0.6), radius: 15, y: 10)
    }

    private func item(_ value: HomeTab, title: String, systemImage: String) -> some View {
        let selected = tab == value
        return Button {
            tab = value
        } label: {
            HStack(spacing: 8) {
                Image(systemName: systemImage)
                    .font(.system(size: 15, weight: .medium))
                Text(title)
                    .font(.system(size: 15, weight: selected ? .medium : .regular))
            }
            .foregroundStyle(selected ? Theme.background : Color(hex: 0xC8CBD1))
            .padding(.horizontal, 20)
            .frame(height: 46)
            .background(selected ? Theme.textPrimary : .clear, in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

struct LightsView: View {
    let home: HomeViewModel
    let app: AppModel
    @Binding var tab: HomeTab
    @Binding var showingSettings: Bool

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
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
                        .tint(Theme.textPrimary)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 80)
                } else if home.lights.isEmpty && home.error == nil {
                    ContentUnavailableView(
                        "No lights yet",
                        systemImage: "lightbulb.slash",
                        description: Text("Add lights in the Hue app, then pull down to refresh.")
                    )
                    .padding(.top, 40)
                } else {
                    if !home.lights.isEmpty { hero }
                    ForEach(home.sections) { section in
                        RoomCard(section: section) { light, isOn in
                            Task { await home.setPower(isOn, for: light.id) }
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 110)
        }
        .refreshable { await home.refresh() }
    }

    private var header: some View {
        HStack {
            Color.clear.frame(width: 44, height: 44)
            Spacer()
            Wordmark()
            Spacer()
            Button { showingSettings = true } label: {
                CircleIcon(systemName: "gearshape")
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Settings")
        }
        .padding(.horizontal, 4)
    }

    private var onCount: Int { home.lights.filter { $0.isOn && $0.isReachable }.count }

    private var activeSceneLine: String? {
        guard let scene = home.scenes.first(where: \.isActive) else { return nil }
        if let roomID = scene.roomID, let room = home.rooms.first(where: { $0.id == roomID }) {
            return "“\(scene.name)” is on in \(room.name)"
        }
        return "“\(scene.name)” is on"
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 6) {
            StatusLabel(text: "At home", color: Theme.accent, size: 12)
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("\(onCount)")
                    .font(.system(size: 56, weight: .light))
                    .foregroundStyle(Theme.textPrimary)
                Text("of \(home.lights.count) light\(home.lights.count == 1 ? "" : "s") on")
                    .font(.system(size: 17))
                    .foregroundStyle(Color(hex: 0xC8CBD1))
            }
            .accessibilityElement(children: .combine)
            if let activeSceneLine {
                Text(activeSceneLine)
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.textSecondary)
            }
            HStack(spacing: 8) {
                heroButton("All off") { allOff() }
                    .disabled(onCount == 0)
                    .opacity(onCount == 0 ? 0.5 : 1)
                heroButton("Scenes") { tab = .scenes }
            }
            .padding(.top, 10)
        }
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .auroraCard(Theme.glowWarm, opacity: 0.42, from: UnitPoint(x: 0.85, y: 0.1),
                    second: Theme.glowViolet, secondOpacity: 0.30, radius: 26)
    }

    private func heroButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14))
                .foregroundStyle(Theme.textPrimary)
                .padding(.horizontal, 16)
                .frame(height: 38)
                .background(Theme.textPrimary.opacity(0.12), in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private func allOff() {
        let ids = home.lights.filter { $0.isOn && $0.isReachable }.map(\.id)
        Task {
            for id in ids { await home.setPower(false, for: id) }
        }
    }
}

/// One room: name, coloured status and its lights.
private struct RoomCard: View {
    let section: HomeViewModel.LightSection
    let onToggle: (Light, Bool) -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(section.title)
                    .font(.system(size: 17))
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                StatusLabel(text: section.summary, color: statusColor, size: 12)
            }
            .padding(.horizontal, 18)
            .padding(.top, 16)
            .padding(.bottom, 6)

            ForEach(section.lights) { light in
                LightRow(light: light) { isOn in onToggle(light, isOn) }
            }
        }
        .padding(.bottom, 6)
        .background(Theme.surfaceAlt, in: RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous))
    }

    private var statusColor: Color {
        if section.lights.contains(where: { !$0.isReachable }) { return Theme.coral }
        if section.lights.contains(where: \.isOn) { return Theme.accent }
        return Theme.textMuted
    }
}

/// One light: glowing chip, name and state (tap for detail), plus a power switch.
struct LightRow: View {
    let light: Light
    let onToggle: (Bool) -> Void

    var body: some View {
        HStack(spacing: 14) {
            NavigationLink(value: HomeRoute.light(light.id)) {
                HStack(spacing: 14) {
                    LightChip(light: light)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(light.name)
                            .font(.system(size: 16))
                            .foregroundStyle(Theme.textPrimary)
                            .lineLimit(1)
                        StatusLabel(text: status, color: statusColor)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            PowerSwitch(isOn: light.isOn, isEnabled: light.isReachable, label: "Power for \(light.name)", onChange: onToggle)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 6)
        .frame(minHeight: 56)
    }

    private var status: String {
        if !light.isReachable { return "Not responding" }
        guard light.isOn else { return "Off" }
        if let brightness = light.brightness { return "On · \(Int(brightness.rounded()))%" }
        return "On"
    }

    private var statusColor: Color {
        if !light.isReachable { return Theme.coral }
        return light.isOn ? Theme.accent : Theme.textMuted
    }
}

#Preview {
    HomeView(app: AppModel(provider: MockLightProvider()))
        .preferredColorScheme(.dark)
}
