import Foundation

/// Whether a light currently answers commands.
public enum Reachability: String, Codable, Hashable, Sendable {
    case reachable
    case unreachable
    case unknown
}

/// What a light can do. Views use this to show or hide controls.
public struct LightCapabilities: OptionSet, Codable, Hashable, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }

    public static let power = LightCapabilities(rawValue: 1 << 0)
    public static let dimming = LightCapabilities(rawValue: 1 << 1)
    public static let color = LightCapabilities(rawValue: 1 << 2)
    public static let colorTemperature = LightCapabilities(rawValue: 1 << 3)
}

/// A brand-neutral light. Providers map their own data into this type.
public struct Light: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public var name: String
    public var isOn: Bool
    /// Brightness in percent, 0...100. `nil` when the light isn't dimmable.
    public var brightness: Double?
    /// Current colour in CIE xy space. `nil` for white-only lights.
    public var color: LightColor?
    /// Colour gamut the bulb supports, used to clamp requested colours.
    public var gamut: ColorGamut?
    public var capabilities: LightCapabilities
    public var reachability: Reachability
    /// Which provider owns this light, for example "hue".
    public var providerID: String

    public init(
        id: String,
        name: String,
        isOn: Bool,
        brightness: Double? = nil,
        color: LightColor? = nil,
        gamut: ColorGamut? = nil,
        capabilities: LightCapabilities = [.power],
        reachability: Reachability = .unknown,
        providerID: String
    ) {
        self.id = id
        self.name = name
        self.isOn = isOn
        self.brightness = brightness
        self.color = color
        self.gamut = gamut
        self.capabilities = capabilities
        self.reachability = reachability
        self.providerID = providerID
    }

    public var supportsDimming: Bool { capabilities.contains(.dimming) }
    public var supportsColor: Bool { capabilities.contains(.color) }
    public var isReachable: Bool { reachability != .unreachable }
}
