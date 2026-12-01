import Foundation

/// A group of lights in one physical space.
public struct Room: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public var name: String
    /// Provider-specific room type, for example "living_room". Optional.
    public var archetype: String?
    /// IDs of the `Light`s in this room, sorted by light name.
    public var lightIDs: [String]
    public var providerID: String

    public init(id: String, name: String, archetype: String? = nil, lightIDs: [String], providerID: String) {
        self.id = id
        self.name = name
        self.archetype = archetype
        self.lightIDs = lightIDs
        self.providerID = providerID
    }
}
