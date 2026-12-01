import Foundation

/// A bridge, hub or controller found on the network that lights are reached
/// through. For Hue this is the Hue Bridge.
public struct DiscoveredHub: Identifiable, Codable, Hashable, Sendable {
    /// Stable hardware ID (for Hue: the 16-character bridge ID, lowercase).
    public let id: String
    public var name: String
    /// IPv4 address or local hostname. Never logged or committed.
    public var host: String
    public var providerID: String

    public init(id: String, name: String, host: String, providerID: String) {
        self.id = id
        self.name = name
        self.host = host
        self.providerID = providerID
    }
}
