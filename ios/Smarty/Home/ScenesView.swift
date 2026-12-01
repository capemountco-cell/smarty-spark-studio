import SwiftUI
import SmartyKit

struct ScenesView: View {
    let home: HomeViewModel
    let app: AppModel

    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Scenes")
                        .font(.system(size: 32, weight: .bold))
                        .foregroundStyle(Theme.textPrimary)
                    Text("Tap a scene to switch it on.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                }
                .padding(.horizontal, 4)

                if let error = home.error {
                    ErrorBanner(
                        error: error,
                        onRetry: { Task { await home.refresh() } },
                        onPairAgain: { Task { await app.unpair() } },
                        onDismiss: { home.error = nil }
                    )
                }

                if home.sceneGroups.isEmpty {
                    ContentUnavailableView(
                        "No scenes",
                        systemImage: "sparkles",
                        description: Text("Create scenes in the Hue app, then come back here.")
                    )
                    .padding(.top, 40)
                }

                ForEach(home.sceneGroups) { group in
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: group.title)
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
            .padding(.bottom, 90)
        }
        .refreshable { await home.refresh() }
        .background(Theme.background.ignoresSafeArea())
        .overlay(alignment: .bottom) {
            if let toast = home.toast {
                Toast(message: toast)
                    .padding(.bottom, 24)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(duration: 0.3), value: home.toast)
        .task(id: home.toast) {
            guard home.toast != nil else { return }
            try? await Task.sleep(for: .seconds(2.5))
            home.toast = nil
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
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
                    HStack(spacing: 4) {
                        ForEach(0..<3, id: \.self) { index in
                            Circle().fill(dotColor(index)).frame(width: 14, height: 14)
                        }
                    }
                    Spacer()
                    if isActivating {
                        ProgressView().tint(scene.isActive ? Theme.onAccent : Theme.textPrimary)
                    } else if scene.isActive {
                        Image(systemName: "checkmark")
                            .font(.headline.weight(.bold))
                            .foregroundStyle(Theme.onAccent)
                            .accessibilityHidden(true)
                    }
                }
                Spacer()
                VStack(alignment: .leading, spacing: 2) {
                    Text(scene.name)
                        .font(.headline.weight(.bold))
                        .lineLimit(1)
                    Text(scene.isActive ? "Active" : "Tap to activate")
                        .font(.footnote)
                        .opacity(0.8)
                }
            }
            .foregroundStyle(scene.isActive ? Theme.onAccent : Theme.textPrimary)
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 112, alignment: .leading)
            .background(scene.isActive ? Theme.accent : Theme.surface,
                        in: RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(isActivating)
        .accessibilityLabel(scene.name)
        .accessibilityValue(scene.isActive ? "Active" : "")
    }

    /// Hue doesn't give a palette in the scene list, so derive three stable
    /// warm/cool dots from the scene name.
    private func dotColor(_ index: Int) -> Color {
        let seed = scene.name.unicodeScalars.reduce(0) { ($0 &* 31 &+ Int($1.value)) & 0xFFFF }
        let hue = Double((seed + index * 37) % 360) / 360
        return Color(hue: hue, saturation: 0.45, brightness: 1)
    }
}
