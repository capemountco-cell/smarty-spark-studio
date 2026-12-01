import SwiftUI
import SmartyKit

/// Find your bridge → Pair.
struct SetupFlowView: View {
    let app: AppModel
    @State private var model: SetupViewModel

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
                        Task { await app.didPair() }
                    }
                }
        }
    }
}
