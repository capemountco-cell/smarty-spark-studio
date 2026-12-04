import Foundation
import Observation

/// Drives the Lights, Light detail and Scenes screens. Controls update the
/// UI immediately and roll back if the bridge rejects the change.
@MainActor
@Observable
public final class HomeViewModel {
    public struct LightSection: Identifiable, Equatable, Sendable {
        public let id: String
        public let title: String
        public let summary: String
        public let lights: [Light]
    }

    public struct SceneGroup: Identifiable, Equatable, Sendable {
        public let id: String
        public let title: String
        public let scenes: [LightScene]
    }

    public static let otherSectionID = "other"

    public private(set) var lights: [Light] = []
    public private(set) var rooms: [Room] = []
    public private(set) var scenes: [LightScene] = []
    public private(set) var isLoading = false
    public private(set) var hasLoaded = false
    public private(set) var activatingSceneID: String?

    /// Error shown in the banner. The view offers Retry or Pair again.
    public var error: LightError?
    /// Short confirmation shown at the bottom of the screen.
    public var toast: String?

    private let provider: any LightProvider

    public init(provider: any LightProvider) {
        self.provider = provider
    }

    // MARK: Derived data

    public func light(id: String) -> Light? {
        lights.first { $0.id == id }
    }

    public func roomName(forLightID id: String) -> String? {
        rooms.first { $0.lightIDs.contains(id) }?.name
    }

    /// Lights grouped by room, then an "Other" section for lights in no room.
    public var sections: [LightSection] {
        let byID = Dictionary(lights.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var placed = Set<String>()
        var result: [LightSection] = []

        for room in rooms {
            let roomLights = room.lightIDs.compactMap { byID[$0] }
            guard !roomLights.isEmpty else { continue }
            placed.formUnion(roomLights.map(\.id))
            result.append(LightSection(id: room.id, title: room.name, summary: Self.summary(for: roomLights), lights: roomLights))
        }

        let others = lights.filter { !placed.contains($0.id) }
        if !others.isEmpty {
            result.append(LightSection(id: Self.otherSectionID, title: "Other", summary: "Not in a room", lights: others))
        }
        return result
    }

    public var sceneGroups: [SceneGroup] {
        var groups: [SceneGroup] = []
        for room in rooms {
            let roomScenes = scenes.filter { $0.roomID == room.id }
            if !roomScenes.isEmpty {
                groups.append(SceneGroup(id: room.id, title: room.name, scenes: roomScenes))
            }
        }
        let roomIDs = Set(rooms.map(\.id))
        let others = scenes.filter { $0.roomID.map { !roomIDs.contains($0) } ?? true }
        if !others.isEmpty {
            groups.append(SceneGroup(id: Self.otherSectionID, title: "Other", scenes: others))
        }
        return groups
    }

    static func summary(for lights: [Light]) -> String {
        let unreachable = lights.filter { !$0.isReachable }.count
        if unreachable > 0 { return "\(unreachable) not responding" }
        let on = lights.filter(\.isOn).count
        return on == 0 ? "All off" : "\(on) on"
    }

    // MARK: Loading

    public func refresh() async {
        guard !isLoading else { return }
        isLoading = true
        defer {
            isLoading = false
            hasLoaded = true
        }

        let provider = self.provider
        async let lightsRequest = provider.fetchLights()
        async let roomsRequest = provider.fetchRooms()
        async let scenesRequest = provider.fetchScenes()

        do {
            lights = try await lightsRequest
            error = nil
        } catch {
            self.error = presentable(error)
            _ = try? await roomsRequest
            _ = try? await scenesRequest
            return
        }
        // Rooms and scenes are best effort: without them lights still show
        // under "Other".
        if let fetchedRooms = try? await roomsRequest { rooms = fetchedRooms }
        if let fetchedScenes = try? await scenesRequest { scenes = fetchedScenes }
    }

    // MARK: Controls

    public func setPower(_ isOn: Bool, for lightID: String) async {
        await change(lightID, { $0.isOn = isOn }) { [provider] in
            try await provider.setPower(isOn, lightID: lightID)
        }
    }

    public func setBrightness(_ brightness: Double, for lightID: String) async {
        let value = min(max(brightness, 0), 100)
        await change(lightID, { $0.brightness = value }) { [provider] in
            try await provider.setBrightness(value, lightID: lightID)
        }
    }

    public func setColor(_ rgb: RGBColor, for lightID: String) async {
        await setColor(ColorConversion.xy(from: rgb), for: lightID)
    }

    public func setColor(_ color: LightColor, for lightID: String) async {
        let target = light(id: lightID)?.gamut?.clamped(color) ?? color
        await change(lightID, { $0.color = target }) { [provider] in
            try await provider.setColor(target, lightID: lightID)
        }
    }

    public func activate(_ scene: LightScene) async {
        guard activatingSceneID == nil else { return }
        activatingSceneID = scene.id
        defer { activatingSceneID = nil }
        do {
            try await provider.activateScene(id: scene.id)
            for index in scenes.indices where scenes[index].roomID == scene.roomID {
                scenes[index].isActive = scenes[index].id == scene.id
            }
            let roomName = rooms.first { $0.id == scene.roomID }?.name
            toast = roomName.map { "“\(scene.name)” is on in \($0)" } ?? "“\(scene.name)” is on"
            error = nil
            // Scene changes lights; pick up their new state.
            if let updated = try? await provider.fetchLights() { lights = updated }
        } catch {
            self.error = presentable(error)
        }
    }

    /// Applies `edit` locally, sends the request, and restores the previous
    /// light if the request fails.
    private func change(
        _ lightID: String,
        _ edit: (inout Light) -> Void,
        send: @Sendable () async throws -> Void
    ) async {
        guard let index = lights.firstIndex(where: { $0.id == lightID }) else { return }
        let previous = lights[index]
        edit(&lights[index])
        do {
            try await send()
        } catch {
            if let current = lights.firstIndex(where: { $0.id == lightID }) {
                lights[current] = previous
            }
            self.error = presentable(error)
        }
    }
}
