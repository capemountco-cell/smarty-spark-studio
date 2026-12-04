import Foundation

/// An in-memory `LightProvider` with sample data. Used by SwiftUI previews
/// and view-model tests. Errors can be injected per operation.
public actor MockLightProvider: LightProvider {
    public enum Operation: String, Sendable {
        case discover, manualHub, pair, fetchLights, fetchRooms, fetchScenes
        case setPower, setBrightness, setColor, activateScene
    }

    public nonisolated var providerID: String { "mock" }
    public nonisolated var displayName: String { "Demo lights" }

    public private(set) var lights: [Light]
    public private(set) var rooms: [Room]
    public private(set) var scenes: [LightScene]
    public private(set) var hubs: [DiscoveredHub]
    public private(set) var paired: DiscoveredHub?
    public private(set) var calls: [Operation] = []
    private var errors: [Operation: LightError] = [:]

    public init(
        paired: Bool = true,
        lights: [Light] = MockLightProvider.sampleLights,
        rooms: [Room] = MockLightProvider.sampleRooms,
        scenes: [LightScene] = MockLightProvider.sampleScenes,
        hubs: [DiscoveredHub] = [MockLightProvider.sampleHub]
    ) {
        self.lights = lights
        self.rooms = rooms
        self.scenes = scenes
        self.hubs = hubs
        self.paired = paired ? MockLightProvider.sampleHub : nil
    }

    /// Makes `operation` throw `error` until cleared with `nil`.
    public func setError(_ error: LightError?, for operation: Operation) {
        errors[operation] = error
    }

    private func record(_ operation: Operation) throws {
        calls.append(operation)
        if let error = errors[operation] { throw error }
    }

    public func discover() async throws -> [DiscoveredHub] {
        try record(.discover)
        guard !hubs.isEmpty else { throw LightError.noBridgesFound }
        return hubs
    }

    public func hub(atManualAddress address: String) async throws -> DiscoveredHub {
        try record(.manualHub)
        guard let host = HostValidator.normalize(address) else { throw LightError.invalidAddress(address) }
        return DiscoveredHub(id: "manual-bridge", name: "Hue Bridge", host: host, providerID: providerID)
    }

    public func pair(with hub: DiscoveredHub) async throws {
        try record(.pair)
        paired = hub
    }

    public func isPaired() async -> Bool { paired != nil }
    public func pairedHub() async -> DiscoveredHub? { paired }
    public func unpair() async throws { paired = nil }

    public func fetchLights() async throws -> [Light] {
        try record(.fetchLights)
        return lights
    }

    public func fetchRooms() async throws -> [Room] {
        try record(.fetchRooms)
        return rooms
    }

    public func fetchScenes() async throws -> [LightScene] {
        try record(.fetchScenes)
        return scenes
    }

    public func setPower(_ isOn: Bool, lightID: String) async throws {
        try record(.setPower)
        update(lightID) { $0.isOn = isOn }
    }

    public func setBrightness(_ brightness: Double, lightID: String) async throws {
        try record(.setBrightness)
        update(lightID) { $0.brightness = min(max(brightness, 0), 100) }
    }

    public func setColor(_ color: LightColor, lightID: String) async throws {
        try record(.setColor)
        update(lightID) { $0.color = color }
    }

    public func activateScene(id: String) async throws {
        try record(.activateScene)
        guard let scene = scenes.first(where: { $0.id == id }) else { return }
        for index in scenes.indices where scenes[index].roomID == scene.roomID {
            scenes[index].isActive = scenes[index].id == id
        }
    }

    private func update(_ lightID: String, _ change: (inout Light) -> Void) {
        guard let index = lights.firstIndex(where: { $0.id == lightID }) else { return }
        change(&lights[index])
    }
}

public extension MockLightProvider {
    static let sampleHub = DiscoveredHub(id: "001788fffe000000", name: "Hue Bridge", host: "192.0.2.10", providerID: "mock")

    static let sampleLights: [Light] = [
        Light(id: "desk", name: "Desk strip", isOn: true, brightness: 100, color: LightColor(x: 0.2, y: 0.3),
              gamut: .gamutC, capabilities: [.power, .dimming, .color], reachability: .reachable, providerID: "mock"),
        Light(id: "sofa", name: "Sofa lamp", isOn: true, brightness: 75, color: LightColor(x: 0.4573, y: 0.41),
              gamut: .gamutC, capabilities: [.power, .dimming, .color], reachability: .reachable, providerID: "mock"),
        Light(id: "hall", name: "Hallway", isOn: false, brightness: 40,
              capabilities: [.power, .dimming], reachability: .unreachable, providerID: "mock"),
        Light(id: "porch", name: "Porch", isOn: false, brightness: 30,
              capabilities: [.power, .dimming], reachability: .reachable, providerID: "mock"),
    ]

    static let sampleRooms: [Room] = [
        Room(id: "hall-room", name: "Hall", archetype: "hallway", lightIDs: ["hall"], providerID: "mock"),
        Room(id: "living", name: "Living room", archetype: "living_room", lightIDs: ["desk", "sofa"], providerID: "mock"),
    ]

    static let sampleScenes: [LightScene] = [
        LightScene(id: "bright", name: "Bright", roomID: "living", isActive: false, providerID: "mock"),
        LightScene(id: "relax", name: "Relax", roomID: "living", isActive: true, providerID: "mock"),
        LightScene(id: "night", name: "Nightlight", roomID: "hall-room", isActive: false, providerID: "mock"),
    ]
}
