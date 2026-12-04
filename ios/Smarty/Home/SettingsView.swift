import SwiftUI
import SmartyKit

struct SettingsView: View {
    let app: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var confirmingUnpair = false

    var body: some View {
        NavigationStack {
            List {
                Section("Bridge") {
                    LabeledContent("Name", value: app.pairedHub?.name ?? "—")
                    LabeledContent("Address", value: app.pairedHub?.host ?? "—")
                    LabeledContent("Lights from", value: app.provider.displayName)
                }
                Section {
                    Button("Unpair bridge", role: .destructive) { confirmingUnpair = true }
                } footer: {
                    Text("Removes the pairing key from this iPhone's Keychain. You'll need to press the link button again to reconnect.")
                }
                Section("About") {
                    LabeledContent("Version", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—")
                }
            }
            .scrollContentBackground(.hidden)
            .listRowBackground(Theme.glassFill)
            .background(Theme.background)
            .tint(Theme.accent)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .confirmationDialog("Unpair this bridge?", isPresented: $confirmingUnpair, titleVisibility: .visible) {
                Button("Unpair", role: .destructive) {
                    dismiss()
                    Task { await app.unpair() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
