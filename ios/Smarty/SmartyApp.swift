import SwiftUI
import SmartyKit

@main
struct SmartyApp: App {
    @State private var app = AppModel(provider: HueProvider())

    var body: some Scene {
        WindowGroup {
            RootView(app: app)
                .preferredColorScheme(.dark)
                .tint(Theme.accent)
        }
    }
}
