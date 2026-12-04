import Foundation

/// Philips Hue implementation of `LightProvider`, using the CLIP v2 API on
/// the local network.
public actor HueProvider: LightProvider {
    public nonisolated var providerID: String { "hue" }
    public nonisolated var displayName: String { "Philips Hue" }

    /// Sent as `devicetype` when pairing. Shows up in the Hue app's list of
    /// connected apps.
    public static let deviceType = "smarty#iphone"

    private let secrets: SecretStore
    private let records: BridgeRecordStore
    private let discovery: HueDiscoveryService
    private let makeTransport: @Sendable (String) -> HTTPTransport

    /// One transport (and URLSession) per bridge host, reused across calls.
    private var cachedTransport: (host: String, transport: HTTPTransport)?

    /// Latest known name/reachability/gamut per light, used to fail fast on
    /// unreachable bulbs and to clamp colours.
    private struct LightInfo {
        var name: String
        var reachability: Reachability
        var gamut: ColorGamut?
    }
    private var lightInfo: [String: LightInfo] = [:]

    public init(
        secrets: SecretStore = HueProvider.defaultSecretStore(),
        records: BridgeRecordStore = UserDefaultsBridgeRecordStore(),
        discovery: HueDiscoveryService = HueDiscoveryService(),
        makeTransport: @escaping @Sendable (String) -> HTTPTransport = { URLSessionTransport.bridge(host: $0) }
    ) {
        self.secrets = secrets
        self.records = records
        self.discovery = discovery
        self.makeTransport = makeTransport
    }

    public static func defaultSecretStore() -> SecretStore {
        #if canImport(Security)
        return KeychainSecretStore()
        #else
        return InMemorySecretStore()
        #endif
    }

    // MARK: Setup

    public func discover() async throws -> [DiscoveredHub] {
        let bridges = try await discovery.discover()
        guard !bridges.isEmpty else { throw LightError.noBridgesFound }
        return bridges.map {
            DiscoveredHub(id: $0.id.lowercased(), name: "Hue Bridge", host: $0.internalipaddress, providerID: providerID)
        }
    }

    public func hub(atManualAddress address: String) async throws -> DiscoveredHub {
        guard let host = HostValidator.normalize(address) else {
            throw LightError.invalidAddress(address)
        }
        let client = try HueBridgeClient(host: host, applicationKey: nil, transport: transport(for: host))
        let config = try await client.bridgeConfig()
        return DiscoveredHub(
            id: (config.bridgeid ?? "").lowercased(),
            name: config.name ?? "Hue Bridge",
            host: host,
            providerID: providerID
        )
    }

    public func pair(with hub: DiscoveredHub) async throws {
        guard let host = HostValidator.normalize(hub.host) else {
            throw LightError.invalidAddress(hub.host)
        }
        let client = try HueBridgeClient(host: host, applicationKey: nil, transport: transport(for: host))
        let key = try await client.createApplicationKey(deviceType: Self.deviceType)
        try secrets.write(key, account: Self.keychainAccount(forBridge: hub.id))
        records.save(HueBridgeRecord(bridgeID: hub.id, host: host, name: hub.name))
        lightInfo = [:]
    }

    public func isPaired() -> Bool {
        guard let record = records.load() else { return false }
        let key = try? secrets.read(account: Self.keychainAccount(forBridge: record.bridgeID))
        return key != nil
    }

    public func pairedHub() -> DiscoveredHub? {
        records.load().map { DiscoveredHub(id: $0.bridgeID, name: $0.name, host: $0.host, providerID: providerID) }
    }

    public func unpair() throws {
        if let record = records.load() {
            try secrets.delete(account: Self.keychainAccount(forBridge: record.bridgeID))
        }
        records.clear()
        cachedTransport = nil
        lightInfo = [:]
    }

    // MARK: Reading state

    public func fetchLights() async throws -> [Light] {
        let client = try pairedClient()
        async let lightsRequest: [HueLightDTO] = client.resources(.light)
        async let connectivityRequest: [HueZigbeeConnectivityDTO] = client.resources(.zigbeeConnectivity)

        let lightDTOs = try await lightsRequest
        // Reachability is best effort: if it fails, show lights as "unknown"
        // rather than failing the whole list.
        let connectivity = (try? await connectivityRequest) ?? []

        var reachabilityByDevice: [String: Reachability] = [:]
        for entry in connectivity {
            reachabilityByDevice[entry.owner.rid] = entry.reachability
        }

        let lights = lightDTOs
            .map { $0.toLight(reachability: reachabilityByDevice[$0.owner.rid] ?? .unknown, providerID: providerID) }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }

        lightInfo = Dictionary(
            lights.map { ($0.id, LightInfo(name: $0.name, reachability: $0.reachability, gamut: $0.gamut)) },
            uniquingKeysWith: { first, _ in first }
        )
        return lights
    }

    public func fetchRooms() async throws -> [Room] {
        let client = try pairedClient()
        async let roomsRequest: [HueRoomDTO] = client.resources(.room)
        async let lightsRequest: [HueLightDTO] = client.resources(.light)
        let roomDTOs = try await roomsRequest
        let lightDTOs = try await lightsRequest

        return roomDTOs.map { room in
            // Room children are devices; a light belongs to the room that
            // contains its owning device. Light children are accepted too.
            let deviceIDs = Set(room.children.filter { $0.rtype == "device" }.map(\.rid))
            let directLightIDs = Set(room.children.filter { $0.rtype == "light" }.map(\.rid))
            let lightIDs = lightDTOs
                .filter { deviceIDs.contains($0.owner.rid) || directLightIDs.contains($0.id) }
                .sorted { $0.metadata.name.localizedCaseInsensitiveCompare($1.metadata.name) == .orderedAscending }
                .map(\.id)
            return Room(
                id: room.id,
                name: room.metadata.name,
                archetype: room.metadata.archetype,
                lightIDs: lightIDs,
                providerID: providerID
            )
        }
        .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    public func fetchScenes() async throws -> [LightScene] {
        let scenes: [HueSceneDTO] = try await pairedClient().resources(.scene)
        return scenes
            .map {
                LightScene(
                    id: $0.id,
                    name: $0.metadata.name,
                    roomID: $0.group.rid,
                    isActive: ($0.status?.active ?? "inactive") != "inactive",
                    providerID: providerID
                )
            }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    // MARK: Controls

    public func setPower(_ isOn: Bool, lightID: String) async throws {
        try ensureReachable(lightID)
        try await pairedClient().update(.light, id: lightID, body: HueLightUpdate(on: .init(on: isOn)))
    }

    public func setBrightness(_ brightness: Double, lightID: String) async throws {
        try ensureReachable(lightID)
        let clamped = min(max(brightness, 0), 100)
        try await pairedClient().update(.light, id: lightID, body: HueLightUpdate(dimming: .init(brightness: clamped)))
    }

    public func setColor(_ color: LightColor, lightID: String) async throws {
        try ensureReachable(lightID)
        let target = lightInfo[lightID]?.gamut?.clamped(color) ?? color
        let body = HueLightUpdate(color: .init(xy: .init(x: target.x, y: target.y)))
        try await pairedClient().update(.light, id: lightID, body: body)
    }

    public func activateScene(id: String) async throws {
        try await pairedClient().update(.scene, id: id, body: HueSceneRecall.activate)
    }

    // MARK: Helpers

    static func keychainAccount(forBridge bridgeID: String) -> String {
        "hue-bridge-\(bridgeID.lowercased())"
    }

    private func pairedClient() throws -> HueBridgeClient {
        guard let record = records.load(),
              let key = try secrets.read(account: Self.keychainAccount(forBridge: record.bridgeID))
        else {
            throw LightError.notPaired
        }
        return try HueBridgeClient(host: record.host, applicationKey: key, transport: transport(for: record.host))
    }

    private func transport(for host: String) -> HTTPTransport {
        if let cachedTransport, cachedTransport.host == host {
            return cachedTransport.transport
        }
        let transport = makeTransport(host)
        cachedTransport = (host, transport)
        return transport
    }

    private func ensureReachable(_ lightID: String) throws {
        if let info = lightInfo[lightID], info.reachability == .unreachable {
            throw LightError.lightUnreachable(lightName: info.name)
        }
    }
}
