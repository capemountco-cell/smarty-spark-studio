import SwiftUI
import SmartyKit

struct RootView: View {
    let app: AppModel

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            switch app.phase {
            case .launching:
                ProgressView()
            case .setup:
                SetupFlowView(app: app)
                    .transition(.opacity)
            case .home:
                HomeView(app: app)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: app.phase)
        .task { await app.start() }
    }
}

#Preview("Paired") {
    RootView(app: AppModel(provider: MockLightProvider()))
        .preferredColorScheme(.dark)
}

#Preview("Setup") {
    RootView(app: AppModel(provider: MockLightProvider(paired: false)))
        .preferredColorScheme(.dark)
}
