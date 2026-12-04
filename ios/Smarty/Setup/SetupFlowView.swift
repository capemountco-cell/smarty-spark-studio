import SwiftUI
import SmartyKit

/// Find your bridge → Pair → Connected.
struct SetupFlowView: View {
    let app: AppModel
    @State private var model: SetupViewModel
    @State private var showingConnected = false

    init(app: AppModel) {
        self.app = app
        _model = State(initialValue: SetupViewModel(provider: app.provider))
    }

    var body: some View {
        @Bindable var model = model
        NavigationStack {
            DiscoveryView(model: model)
                .navigationDestination(item: $model.selectedHub) { hub in
                    PairingView(model: model, hub: hub) {
                        showingConnected = true
                    }
                    .navigationDestination(isPresented: $showingConnected) {
                        ConnectedView(provider: app.provider) {
                            Task { await app.didPair() }
                        }
                    }
                }
        }
    }
}
