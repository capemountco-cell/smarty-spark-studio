import SwiftUI
import SmartyKit

enum HomeTab: Hashable {
    case home
    case scenes
}

enum HomeRoute: Hashable {
    case room(String)
    case light(String)
}

/// Home and Scenes tabs with a glass dock; rooms and lights are pushed.
struct HomeView: View {
    let app: AppModel
    @State private var home: HomeViewModel
    @State private var tab: HomeTab = .home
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
                    case .home:
                        HomeScreen(home: home, app: app, tab: $tab, showingSettings: $showingSettings)
                    case .scenes:
                        ScenesView(home: home, app: app)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                Dock(tab: $tab, showingSettings: $showingSettings)
                    .padding(.bottom, 8)
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: HomeRoute.self) { route in
                switch route {
                case .room(let id):
                    RoomView(home: home, app: app, sectionID: id)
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

/// Glass dock of square buttons; the selected one is white.
struct Dock: View {
    @Binding var tab: HomeTab
    @Binding var showingSettings: Bool

    var body: some View {
        HStack(spacing: 6) {
            item("house", label: "Home", selected: tab == .home) { tab = .home }
            item("sparkles", label: "Scenes", selected: tab == .scenes) { tab = .scenes }
            item("slider.horizontal.3", label: "Settings", selected: false) { showingSettings = true }
        }
        .padding(6)
        .background(.ultraThinMaterial.opacity(0.6), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .background(Color(red: 0.12, green: 0.11, blue: 0.10).opacity(0.55), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Color.white.opacity(0.14)))
        .environment(\.colorScheme, .dark)
    }

    private func item(_ systemImage: String, label: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 19, weight: .medium))
                .foregroundStyle(selected ? Theme.onAccent : Theme.textPrimary)
                .frame(width: 56, height: 50)
                .background(selected ? Theme.textPrimary : Theme.glassRaised,
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

// MARK: - Home

struct HomeScreen: View {
    let home: HomeViewModel
    let app: AppModel
    @Binding var tab: HomeTab
    @Binding var showingSettings: Bool

    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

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
                    summary
                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(home.sections) { section in
                            RoomTile(section: section) { isOn in
                                setRoom(section, on: isOn)
                            }
                        }
                    }
                    if let line = activeSceneLine {
                        Button { tab = .scenes } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "sparkles")
                                    .font(.system(size: 15, weight: .medium))
                                Text(line)
                                    .font(.smarty(14))
                                    .lineLimit(1)
                                Spacer()
                                Text("Scenes")
                                    .font(.smarty(14))
                                    .foregroundStyle(Theme.textSecondary)
                            }
                            .foregroundStyle(Theme.textPrimary)
                            .padding(.horizontal, 16)
                            .frame(height: 52)
                            .glass(radius: 18)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 110)
        }
        .refreshable { await home.refresh() }
        .background(GlowBackground(tint: LightMix.color(of: home.lights)))
    }

    private var header: some View {
        HStack {
            Color.clear.frame(width: 44, height: 44)
            Spacer()
            Wordmark()
            Spacer()
            Button { showingSettings = true } label: { GlassIcon(systemName: "slider.horizontal.3") }
                .buttonStyle(.plain)
                .accessibilityLabel("Settings")
        }
    }

    private var lit: [Light] { home.lights.filter(\.isLit) }

    private var summary: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Lit right now")
                    .font(.smarty(14))
                    .foregroundStyle(Theme.textSecondary)
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("\(lit.count)")
                        .font(.smarty(54, .light, relativeTo: .largeTitle))
                        .foregroundStyle(Theme.textPrimary)
                    Text("of \(home.lights.count) light\(home.lights.count == 1 ? "" : "s")")
                        .font(.smarty(18))
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .accessibilityElement(children: .combine)
            Spacer()
            HStack(spacing: 6) {
                ForEach(lit.prefix(8)) { LightDot(light: $0, size: 12) }
            }
            .padding(.bottom, 16)
        }
        .padding(.horizontal, 4)
    }

    private var activeSceneLine: String? {
        guard let scene = home.scenes.first(where: \.isActive) else { return nil }
        if let roomID = scene.roomID, let room = home.rooms.first(where: { $0.id == roomID }) {
            return "\(scene.name) is on in \(room.name)"
        }
        return "\(scene.name) is on"
    }

    private func setRoom(_ section: HomeViewModel.LightSection, on: Bool) {
        let ids = section.lights.filter { $0.isReachable && $0.isOn != on }.map(\.id)
        Task {
            for id in ids { await home.setPower(on, for: id) }
        }
    }
}

/// A room: its lights as dots, a room switch, and a glow in the colour of
/// what is lit there. No glow when the room is off.
private struct RoomTile: View {
    let section: HomeViewModel.LightSection
    let onToggle: (Bool) -> Void

    private var isOn: Bool { section.lights.contains(where: \.isLit) }
    private var unreachable: Int { section.lights.filter { !$0.isReachable }.count }

    var body: some View {
        NavigationLink(value: HomeRoute.room(section.id)) {
            VStack(alignment: .leading) {
                HStack(alignment: .top) {
                    HStack(spacing: 5) {
                        ForEach(section.lights.prefix(6)) { LightDot(light: $0) }
                    }
                    .padding(.top, 8)
                    Spacer()
                    PowerSwitch(isOn: isOn, isEnabled: section.lights.contains(where: \.isReachable), width: 40,
                                label: "Power for \(section.title)", onChange: onToggle)
                        .offset(x: 4, y: -6)
                }
                Spacer()
                VStack(alignment: .leading, spacing: 3) {
                    Text(section.title)
                        .font(.smarty(17, .medium))
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(1)
                    Text(subtitle)
                        .font(.smarty(13))
                        .foregroundStyle(unreachable > 0 ? Theme.coral : Theme.textSecondary)
                        .lineLimit(1)
                }
            }
            .padding(14)
            .padding(.leading, 2)
            .frame(maxWidth: .infinity, minHeight: 150, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous)
                    .fill(isOn ? Theme.glassFill : Color.white.opacity(0.03))
                    .overlay {
                        if let glow = LightMix.color(of: section.lights) {
                            RadialGradient(colors: [glow.opacity(0.38), glow.opacity(0)],
                                           center: UnitPoint(x: 0.5, y: 1.2), startRadius: 0, endRadius: 150)
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous))
            }
            .overlay(RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous).stroke(Theme.glassBorder))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(section.title), \(subtitle)")
    }

    private var subtitle: String {
        if unreachable > 0 { return "\(unreachable) not responding" }
        let lit = section.lights.filter(\.isLit)
        guard !lit.isEmpty else { return "All off" }
        let levels = lit.compactMap(\.brightness)
        if levels.isEmpty { return "\(lit.count) on" }
        let average = Int((levels.reduce(0, +) / Double(levels.count)).rounded())
        return "\(lit.count) on · \(average)%"
    }
}

// MARK: - Room

/// The lights in one room.
struct RoomView: View {
    let home: HomeViewModel
    let app: AppModel
    let sectionID: String

    private var section: HomeViewModel.LightSection? { home.sections.first { $0.id == sectionID } }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                BackButton(label: "Back to home")
                Spacer()
                ScreenTitle(text: section?.title ?? "Room")
                Spacer()
                Color.clear.frame(width: 44, height: 44)
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)

            ScrollView {
                VStack(spacing: 10) {
                    if let error = home.error {
                        ErrorBanner(
                            error: error,
                            onRetry: { Task { await home.refresh() } },
                            onPairAgain: { Task { await app.unpair() } },
                            onDismiss: { home.error = nil }
                        )
                    }
                    ForEach(section?.lights ?? []) { light in
                        LightRow(light: light) { isOn in
                            Task { await home.setPower(isOn, for: light.id) }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 30)
            }
            .refreshable { await home.refresh() }
        }
        .background(GlowBackground(tint: section.flatMap { LightMix.color(of: $0.lights) }))
        .toolbar(.hidden, for: .navigationBar)
    }
}

/// One light: its colour dot, name and state (tap for detail), plus a switch.
struct LightRow: View {
    let light: Light
    let onToggle: (Bool) -> Void

    var body: some View {
        HStack(spacing: 14) {
            NavigationLink(value: HomeRoute.light(light.id)) {
                HStack(spacing: 14) {
                    LightDot(light: light, size: 14)
                        .frame(width: 44, height: 44)
                        .glass(radius: 14, fill: Theme.glassRaised)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(light.name)
                            .font(.smarty(16, .medium))
                            .foregroundStyle(Theme.textPrimary)
                            .lineLimit(1)
                        Text(light.stateText)
                            .font(.smarty(13))
                            .foregroundStyle(light.isReachable ? Theme.textSecondary : Theme.coral)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            PowerSwitch(isOn: light.isOn, isEnabled: light.isReachable, label: "Power for \(light.name)", onChange: onToggle)
        }
        .padding(.leading, 12)
        .padding(.trailing, 10)
        .padding(.vertical, 10)
        .glass(radius: 20)
    }
}

#Preview {
    HomeView(app: AppModel(provider: MockLightProvider()))
        .preferredColorScheme(.dark)
}
