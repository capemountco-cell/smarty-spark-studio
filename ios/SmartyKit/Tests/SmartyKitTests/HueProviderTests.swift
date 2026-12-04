import XCTest
@testable import SmartyKit

final class HueProviderTests: XCTestCase {
    private var bridge: MockBridge!
    private var discovery: MockBridge!
    private var secrets: InMemorySecretStore!
    private var records: InMemoryBridgeRecordStore!

    override func setUp() {
        super.setUp()
        bridge = MockBridge()
        discovery = MockBridge()
        secrets = InMemorySecretStore()
        records = InMemoryBridgeRecordStore()
    }

    private func makeProvider(paired: Bool = true) throws -> HueProvider {
        if paired {
            try secrets.write(Fixtures.applicationKey, account: HueProvider.keychainAccount(forBridge: Fixtures.bridgeID))
            records.save(HueBridgeRecord(bridgeID: Fixtures.bridgeID, host: Fixtures.bridgeHost, name: "Hue Bridge"))
        }
        let bridge = self.bridge!
        return HueProvider(
            secrets: secrets,
            records: records,
            discovery: HueDiscoveryService(transport: discovery),
            makeTransport: { _ in bridge }
        )
    }

    // MARK: Discovery and pairing

    func testDiscoverReturnsHubs() async throws {
        discovery.stub("GET", "/", json: Fixtures.discovery)
        let hubs = try await makeProvider(paired: false).discover()
        XCTAssertEqual(hubs, [DiscoveredHub(id: Fixtures.bridgeID, name: "Hue Bridge", host: Fixtures.bridgeHost, providerID: "hue")])
    }

    func testDiscoverWithNoResultsThrowsNoBridgesFound() async throws {
        discovery.stub("GET", "/", json: "[]")
        let provider = try makeProvider(paired: false)
        await assertThrows(.noBridgesFound) { _ = try await provider.discover() }
    }

    func testManualAddressReadsBridgeID() async throws {
        bridge.stub("GET", "/api/0/config", json: Fixtures.bridgeConfig)
        let hub = try await makeProvider(paired: false).hub(atManualAddress: "  192.0.2.10 ")
        XCTAssertEqual(hub.id, Fixtures.bridgeID)
        XCTAssertEqual(hub.host, Fixtures.bridgeHost)
    }

    func testManualAddressRejectsGarbage() async throws {
        let provider = try makeProvider(paired: false)
        await assertThrows(.invalidAddress("not an ip!")) { _ = try await provider.hub(atManualAddress: "not an ip!") }
        XCTAssertTrue(bridge.requests.isEmpty)
    }

    func testPairStoresKeyInSecretStoreOnly() async throws {
        bridge.stub("POST", "/api", json: Fixtures.pairingSuccess)
        let provider = try makeProvider(paired: false)
        let hub = DiscoveredHub(id: Fixtures.bridgeID, name: "Hue Bridge", host: Fixtures.bridgeHost, providerID: "hue")

        let pairedBefore = await provider.isPaired()
        XCTAssertFalse(pairedBefore)
        try await provider.pair(with: hub)
        let pairedAfter = await provider.isPaired()
        XCTAssertTrue(pairedAfter)

        XCTAssertEqual(
            try secrets.read(account: HueProvider.keychainAccount(forBridge: Fixtures.bridgeID)),
            Fixtures.applicationKey
        )
        let record = try XCTUnwrap(records.load())
        XCTAssertEqual(record.host, Fixtures.bridgeHost)
        // The non-secret record must not contain the key.
        let encoded = try String(decoding: JSONEncoder().encode(record), as: UTF8.self)
        XCTAssertFalse(encoded.contains(Fixtures.applicationKey))
    }

    func testPairBeforeLinkButtonDoesNotStoreAnything() async throws {
        bridge.stub("POST", "/api", json: Fixtures.pairingLinkButtonNotPressed)
        let provider = try makeProvider(paired: false)
        let hub = DiscoveredHub(id: Fixtures.bridgeID, name: "Hue Bridge", host: Fixtures.bridgeHost, providerID: "hue")
        await assertThrows(.linkButtonNotPressed) { try await provider.pair(with: hub) }
        XCTAssertNil(records.load())
        let paired = await provider.isPaired()
        XCTAssertFalse(paired)
    }

    func testUnpairDeletesKey() async throws {
        let provider = try makeProvider()
        try await provider.unpair()
        XCTAssertNil(try secrets.read(account: HueProvider.keychainAccount(forBridge: Fixtures.bridgeID)))
        XCTAssertNil(records.load())
    }

    func testFetchWithoutPairingThrowsNotPaired() async throws {
        let provider = try makeProvider(paired: false)
        await assertThrows(.notPaired) { _ = try await provider.fetchLights() }
    }

    // MARK: Reading state

    func testFetchLightsMapsReachabilityAndCapabilities() async throws {
        bridge.stubStandardResources()
        let lights = try await makeProvider().fetchLights()

        XCTAssertEqual(lights.map(\.name), ["Desk strip", "Hallway", "Sofa lamp"])
        let byID = Dictionary(uniqueKeysWithValues: lights.map { ($0.id, $0) })
        XCTAssertEqual(byID[Fixtures.sofaLampID]?.reachability, .reachable)
        XCTAssertEqual(byID[Fixtures.hallwayID]?.reachability, .unreachable)
        XCTAssertEqual(byID[Fixtures.hallwayID]?.supportsColor, false)
        XCTAssertEqual(byID[Fixtures.sofaLampID]?.supportsColor, true)
        XCTAssertEqual(byID[Fixtures.sofaLampID]?.brightness, 75.5)
    }

    func testFetchLightsSurvivesMissingConnectivity() async throws {
        bridge.stub("GET", "/clip/v2/resource/light", json: Fixtures.lights)
        bridge.fail("GET", "/clip/v2/resource/zigbee_connectivity", with: URLError(.timedOut))
        let lights = try await makeProvider().fetchLights()
        XCTAssertEqual(lights.count, 3)
        XCTAssertTrue(lights.allSatisfy { $0.reachability == .unknown })
    }

    func testFetchRoomsGroupsLightsByOwningDevice() async throws {
        bridge.stubStandardResources()
        let rooms = try await makeProvider().fetchRooms()

        XCTAssertEqual(rooms.map(\.name), ["Hall", "Living room"])
        XCTAssertEqual(rooms[0].lightIDs, [Fixtures.hallwayID])
        XCTAssertEqual(rooms[1].lightIDs, [Fixtures.deskStripID, Fixtures.sofaLampID])
    }

    func testFetchScenes() async throws {
        bridge.stubStandardResources()
        let scenes = try await makeProvider().fetchScenes()
        XCTAssertEqual(scenes.map(\.name), ["Bright", "Relax"])
        XCTAssertEqual(scenes.map(\.isActive), [false, true])
        XCTAssertEqual(scenes.first?.roomID, Fixtures.livingRoomID)
    }

    // MARK: Controls

    func testSetPowerSendsOnBody() async throws {
        bridge.stubStandardResources()
        bridge.stub("PUT", "/clip/v2/resource/light/\(Fixtures.sofaLampID)", json: Fixtures.putSuccess)
        try await makeProvider().setPower(false, lightID: Fixtures.sofaLampID)

        let put = try XCTUnwrap(bridge.recordedRequests("PUT", "/clip/v2/resource/light/\(Fixtures.sofaLampID)").first)
        XCTAssertEqual((put.jsonBody?["on"] as? [String: Any])?["on"] as? Bool, false)
        XCTAssertEqual(put.value(forHTTPHeaderField: "hue-application-key"), Fixtures.applicationKey)
    }

    func testSetBrightnessClampsTo0Through100() async throws {
        bridge.stub("PUT", "/clip/v2/resource/light/\(Fixtures.sofaLampID)", json: Fixtures.putSuccess)
        let provider = try makeProvider()
        try await provider.setBrightness(140, lightID: Fixtures.sofaLampID)
        try await provider.setBrightness(-5, lightID: Fixtures.sofaLampID)

        let values = bridge.recordedRequests("PUT", "/clip/v2/resource/light/\(Fixtures.sofaLampID)")
            .compactMap { ($0.jsonBody?["dimming"] as? [String: Any])?["brightness"] as? Double }
        XCTAssertEqual(values, [100, 0])
    }

    func testSetColorClampsToBulbGamut() async throws {
        bridge.stubStandardResources()
        bridge.stub("PUT", "/clip/v2/resource/light/\(Fixtures.sofaLampID)", json: Fixtures.putSuccess)
        let provider = try makeProvider()
        _ = try await provider.fetchLights() // learns the gamut
        try await provider.setColor(LightColor(x: 0.8, y: 0.1), lightID: Fixtures.sofaLampID)

        let put = try XCTUnwrap(bridge.recordedRequests("PUT", "/clip/v2/resource/light/\(Fixtures.sofaLampID)").first)
        let xy = try XCTUnwrap((put.jsonBody?["color"] as? [String: Any])?["xy"] as? [String: Double])
        XCTAssertEqual(xy["x"] ?? 0, 0.6915, accuracy: 0.0001)
        XCTAssertEqual(xy["y"] ?? 0, 0.3083, accuracy: 0.0001)
    }

    func testControllingUnreachableLightFailsFast() async throws {
        bridge.stubStandardResources()
        let provider = try makeProvider()
        _ = try await provider.fetchLights()

        await assertThrows(.lightUnreachable(lightName: "Hallway")) {
            try await provider.setPower(true, lightID: Fixtures.hallwayID)
        }
        XCTAssertTrue(bridge.recordedRequests("PUT", "/clip/v2/resource/light/\(Fixtures.hallwayID)").isEmpty)
    }

    func testActivateSceneSendsRecall() async throws {
        bridge.stub("PUT", "/clip/v2/resource/scene/\(Fixtures.relaxSceneID)", json: Fixtures.putSuccess)
        try await makeProvider().activateScene(id: Fixtures.relaxSceneID)

        let put = try XCTUnwrap(bridge.recordedRequests("PUT", "/clip/v2/resource/scene/\(Fixtures.relaxSceneID)").first)
        XCTAssertEqual((put.jsonBody?["recall"] as? [String: Any])?["action"] as? String, "active")
    }

    func testUnauthorizedDuringFetchIsReported() async throws {
        bridge.stub("GET", "/clip/v2/resource/light", status: 403, json: Fixtures.unauthorized)
        bridge.stub("GET", "/clip/v2/resource/zigbee_connectivity", status: 403, json: Fixtures.unauthorized)
        let provider = try makeProvider()
        await assertThrows(.unauthorized) { _ = try await provider.fetchLights() }
    }

    // MARK: Generic stub

    func testGenericProviderIsNotImplemented() async {
        let provider = GenericLEDProvider()
        await assertThrows(.unsupported("Bluetooth LED lights")) { _ = try await provider.fetchLights() }
        let scenes = try? await provider.fetchScenes()
        XCTAssertEqual(scenes, [])
    }
}
