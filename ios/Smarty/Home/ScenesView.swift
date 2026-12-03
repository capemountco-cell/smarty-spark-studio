import SwiftUI
import SmartyKit

struct ScenesView: View {
    let home: HomeViewModel
    let app: AppModel

    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(spacing: 6) {
                    Text("Scenes")
                        .font(Theme.title())
                        .foregroundStyle(Theme.textPrimary)
                    Text("Tap a scene to set the mood.")
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.textSecondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 8)

                if let error = home.error {
                    ErrorBanner(
                        error: error,
                        onRetry: { Task { await home.refresh() } },
                        onPairAgain: { Task { await app.unpair() } },
                        onDismiss: { home.error = nil }
                    )
                }

                if home.hasLoaded && home.sceneGroups.isEmpty {
                    ContentUnavailableView(
                        "No scenes",
                        systemImage: "sparkles",
                        description: Text("Create scenes in the Hue app, then pull down to refresh.")
                    )
                    .padding(.top, 40)
                }

                ForEach(home.sceneGroups) { group in
                    VStack(alignment: .leading, spacing: 10) {
                        StatusLabel(text: group.title, color: Theme.textSecondary, size: 12)
                            .padding(.horizontal, 6)
                            .padding(.top, 4)
                        LazyVGrid(columns: columns, spacing: 10) {
                            ForEach(group.scenes) { scene in
                                SceneTile(scene: scene, isActivating: home.activatingSceneID == scene.id) {
                                    Task { await home.activate(scene) }
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 110)
        }
        .refreshable { await home.refresh() }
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
}

private struct SceneTile: View {
    let scene: LightScene
    let isActivating: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading) {
                HStack {
                    StatusLabel(text: scene.isActive ? "Active" : "Scene",
                                color: scene.isActive ? Theme.success : Theme.textSecondary)
                    Spacer()
                    if isActivating {
                        ProgressView().tint(Theme.textPrimary).controlSize(.small)
                    }
                }
                Spacer()
                Text(scene.name)
                    .font(.system(size: 18))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 118, alignment: .leading)
            .auroraCard(glow, opacity: 0.55, from: .topTrailing)
            .overlay(
                RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous)
                    .stroke(scene.isActive ? Theme.textPrimary.opacity(0.5) : .clear, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .disabled(isActivating)
        .accessibilityLabel(scene.name)
        .accessibilityValue(scene.isActive ? "Active" : "")
    }

    /// Hue's scene list has no palette, so each scene gets a stable glow
    /// picked from Smarty's warm palette by its name.
    private var glow: Color {
        let palette: [Color] = [
            Theme.glowWarm,
            Color(red: 0.78, green: 0.43, blue: 0.27),
            Theme.glowViolet,
            Color(red: 0.35, green: 0.59, blue: 0.75),
            Theme.glowGreen,
            Color(red: 0.90, green: 0.90, blue: 0.86).opacity(0.6),
        ]
        let seed = scene.name.unicodeScalars.reduce(0) { ($0 &* 31 &+ Int($1.value)) & 0xFFFF }
        return palette[seed % palette.count]
    }
}
