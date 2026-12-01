import Foundation

/// A saved lighting preset.
///
/// Named `LightScene` rather than `Scene` so it doesn't clash with
/// `SwiftUI.Scene` in the app target.
public struct LightScene: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public var name: String
    /// The room (or zone) the scene belongs to, if any.
    public var roomID: String?
    public var isActive: Bool
    public var providerID: String

    public init(id: String, name: String, roomID: String? = nil, isActive: Bool = false, providerID: String) {
        self.id = id
        self.name = name
        self.roomID = roomID
        self.isActive = isActive
        self.providerID = providerID
    }
}
