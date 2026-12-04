import Foundation

/// Placeholder for a future Bluetooth LE / generic LED provider.
///
/// NOT IMPLEMENTED. It exists to show where a second brand plugs in: implement
/// these methods (for example with CoreBluetooth) and map devices to `Light`.
/// It is not registered in the app. Only official, documented protocols should
/// be used when it is implemented.
public struct GenericLEDProvider: LightProvider {
    public var providerID: String { "generic-led" }
    public var displayName: String { "Bluetooth LED (coming later)" }

    public init() {}

    public func discover() async throws -> [DiscoveredHub] { throw notImplemented }
    public func hub(atManualAddress address: String) async throws -> DiscoveredHub { throw notImplemented }
    public func pair(with hub: DiscoveredHub) async throws { throw notImplemented }
    public func isPaired() async -> Bool { false }
    public func pairedHub() async -> DiscoveredHub? { nil }
    public func unpair() async throws {}
    public func fetchLights() async throws -> [Light] { throw notImplemented }
    public func setPower(_ isOn: Bool, lightID: String) async throws { throw notImplemented }
    public func setBrightness(_ brightness: Double, lightID: String) async throws { throw notImplemented }
    public func setColor(_ color: LightColor, lightID: String) async throws { throw notImplemented }

    private var notImplemented: LightError { .unsupported("Bluetooth LED lights") }
}
