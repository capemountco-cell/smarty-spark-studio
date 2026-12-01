import SwiftUI
import SmartyKit

/// Placeholder root view. The real screens (Discovery/Pairing, Rooms & Lights,
/// Light Detail, Scenes) are built after the text mockup is approved.
struct ContentView: View {
    var body: some View {
        ContentUnavailableView(
            "Smarty",
            systemImage: "lightbulb.led",
            description: Text("Networking layer ready. UI coming next.")
        )
    }
}

#Preview {
    ContentView()
}
