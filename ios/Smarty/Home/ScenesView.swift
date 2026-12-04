import SwiftUI
import SmartyKit

/// Scenes per room. The glow is the selected room's lights; the active
/// scene is shown in white.
struct ScenesView: View {
    let home: HomeViewModel
    let app: AppModel

    @State private var selectedGroupID: String?

    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    private var groups: [HomeViewModel.SceneGroup] { home.sceneGroups }
    private var group: HomeViewModel.SceneGroup? {
        groups.first { $0.id == selectedGroupID } ?? groups.first
    }
    private var roomLights: [Light] {
        guard let group else { return home.lights }
        return home.sections.first { $0.id == group.id }?.lights ?? []
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Spacer()
                    ScreenTitle(text: "Scenes")
                    Spacer()
                }
                .frame(height: 44)

                if let error = home.error {
                    ErrorBanner(
                        error: error,
                        onRetry: { Task { await home.refresh() } },
                        onPairAgain: { Task { await app.unpair() } },
                        onDismiss: { home.error = nil }
                    )
                }

                if home.hasLoaded && groups.isEmpty {
                    ContentUnavailableView(
                        "No scenes",
                        systemImage: "sparkles",
                        description: Text("Create scenes in the Hue app, then pull down to refresh.")
                    )
                    .padding(.top, 40)
                }

                if groups.count > 1 { roomPicker }

                if let group {
                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(group.scenes) { scene in
                            SceneTile(scene: scene, isActivating: home.activatingSceneID == scene.id) {
                                Task { await home.activate(scene) }
                            }
                        }
                    }

                    if let active = group.scenes.first(where: \.isActive) {
                        HStack(spacing: 12) {
                            Image(systemName: "checkmark")
                                .font(.system(size: 15, weight: .semibold))
                            Text("\(active.name) is on in \(group.title)")
                                .font(.smarty(14))
                                .lineLimit(1)
                            Spacer()
                        }
                        .foregroundStyle(Theme.textPrimary)
                        .padding(.horizontal, 16)
                        .frame(height: 52)
                        .glass(radius: 18, fill: Color(red: 0.08, green: 0.07, blue: 0.06).opacity(0.45), border: Color.white.opacity(0.10))
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 110)
        }
        .refreshable { await home.refresh() }
        .background(GlowBackground(tint: LightMix.color(of: roomLights)))
        .overlay(alignment: .bottom) {
            if let toast = home.toast {
                Toast(message: toast)
                    .padding(.bottom, 84)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(duration: 0.3), value: home.toast)
        .task(id: home.toast) {
            guard home.toast != nil else { return }
            try? await Task.sleep(for: .seconds(2.5))
            home.toast = nil
        }
    }

    private var roomPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 0) {
                ForEach(groups) { item in
                    let selected = item.id == group?.id
                    Button {
                        selectedGroupID = item.id
                    } label: {
                        Text(item.title)
                            .font(.smarty(14, .medium))
                            .foregroundStyle(selected ? Theme.onAccent : Theme.textSecondary)
                            .lineLimit(1)
                            .padding(.horizontal, 18)
                            .frame(minWidth: 96)
                            .frame(height: 42)
                            .background(selected ? Theme.textPrimary : .clear, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            .padding(5)
        }
        .glass(radius: 26)
    }
}

private struct SceneTile: View {
    let scene: LightScene
    let isActivating: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading) {
                HStack {
                    Image(systemName: scene.isActive ? "checkmark" : "sparkles")
                        .font(.system(size: 15, weight: .medium))
                    Spacer()
                    if isActivating {
                        ProgressView()
                            .tint(scene.isActive ? Theme.onAccent : Theme.textPrimary)
                            .controlSize(.small)
                    }
                }
                Spacer()
                VStack(alignment: .leading, spacing: 2) {
                    Text(scene.name)
                        .font(.smarty(17, .semibold))
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    Text(scene.isActive ? "Active" : "Tap to set")
                        .font(.smarty(12))
                        .foregroundStyle(scene.isActive ? Color(hex: 0x55534E) : Theme.textSecondary)
                }
            }
            .foregroundStyle(scene.isActive ? Theme.onAccent : Theme.textPrimary)
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 120, alignment: .leading)
            .glass(fill: scene.isActive ? Theme.textPrimary : Theme.glassFill,
                   border: scene.isActive ? Theme.textPrimary : Theme.glassBorder)
        }
        .buttonStyle(.plain)
        .disabled(isActivating)
        .accessibilityLabel(scene.name)
        .accessibilityValue(scene.isActive ? "Active" : "")
    }
}
