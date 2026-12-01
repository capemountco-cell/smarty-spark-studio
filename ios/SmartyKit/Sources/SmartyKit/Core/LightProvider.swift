import Foundation

/// A source of lights: one brand, one protocol. The UI and view models only
/// use this protocol, so adding a brand means adding a provider, not
/// rewriting screens.
///
/// Control methods take the light's ID because one provider controls many
/// lights.
public protocol LightProvider: Sendable {
    /// Stable identifier, for example "hue".
    var providerID: String { get }
    /// Human-readable name, for example "Philips Hue".
    var displayName: String { get }

    // MARK: Setup

    /// Looks for hubs/bridges on the local network.
    func discover() async throws -> [DiscoveredHub]
    /// Checks a manually entered address and returns the hub found there.
    func hub(atManualAddress address: String) async throws -> DiscoveredHub
    /// Pairs with a hub and stores its credentials securely.
    func pair(with hub: DiscoveredHub) async throws
    /// Whether a hub is paired and its credentials are available.
    func isPaired() async -> Bool
    /// The currently paired hub, if any.
    func pairedHub() async -> DiscoveredHub?
    /// Forgets the paired hub and deletes its credentials.
    func unpair() async throws

    // MARK: Reading state

    func fetchLights() async throws -> [Light]
    func fetchRooms() async throws -> [Room]
    func fetchScenes() async throws -> [LightScene]

    // MARK: Controls

    func setPower(_ isOn: Bool, lightID: String) async throws
    /// - Parameter brightness: percent, clamped to 0...100.
    func setBrightness(_ brightness: Double, lightID: String) async throws
    func setColor(_ color: LightColor, lightID: String) async throws
    func activateScene(id: String) async throws
}

public extension LightProvider {
    /// Providers without rooms put every light in one implicit group.
    func fetchRooms() async throws -> [Room] { [] }
    /// Providers without scenes return none.
    func fetchScenes() async throws -> [LightScene] { [] }
    func activateScene(id: String) async throws {
        throw LightError.unsupported("Scenes")
    }
}
