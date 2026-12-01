import XCTest
@testable import SmartyKit

final class HueModelDecodingTests: XCTestCase {
    private func decode<T: Decodable>(_ type: T.Type, _ json: String) throws -> T {
        try HueBridgeClient.decoder().decode(T.self, from: Data(json.utf8))
    }

    func testDecodesColorLight() throws {
        let envelope = try decode(HueEnvelope<HueLightDTO>.self, Fixtures.lights)
        XCTAssertTrue(envelope.errors.isEmpty)
        XCTAssertEqual(envelope.data.count, 3)

        let sofa = try XCTUnwrap(envelope.data.first { $0.id == Fixtures.sofaLampID })
        XCTAssertEqual(sofa.metadata.name, "Sofa lamp")
        XCTAssertEqual(sofa.owner, HueResourceIdentifier(rid: Fixtures.sofaDeviceID, rtype: "device"))
        XCTAssertTrue(sofa.on.on)
        XCTAssertEqual(sofa.dimming?.brightness, 75.5)
        XCTAssertEqual(sofa.dimming?.minDimLevel, 0.2)
        XCTAssertEqual(sofa.color?.xy.x, 0.4573)
        XCTAssertEqual(sofa.color?.gamutType, "C")
        XCTAssertEqual(sofa.color?.gamut?.green.y, 0.7)
        XCTAssertNil(sofa.colorTemperature?.mirek)
        XCTAssertEqual(sofa.colorTemperature?.mirekValid, false)
    }

    func testDecodesWhiteOnlyLightWithoutColor() throws {
        let envelope = try decode(HueEnvelope<HueLightDTO>.self, Fixtures.lights)
        let hallway = try XCTUnwrap(envelope.data.first { $0.id == Fixtures.hallwayID })
        XCTAssertNil(hallway.color)
        XCTAssertNil(hallway.colorTemperature)
        XCTAssertFalse(hallway.on.on)
    }

    func testMapsLightToDomainModel() throws {
        let envelope = try decode(HueEnvelope<HueLightDTO>.self, Fixtures.lights)

        let sofa = try XCTUnwrap(envelope.data.first { $0.id == Fixtures.sofaLampID })
            .toLight(reachability: .reachable, providerID: "hue")
        XCTAssertTrue(sofa.supportsColor)
        XCTAssertTrue(sofa.supportsDimming)
        XCTAssertEqual(sofa.gamut, .gamutC)
        XCTAssertEqual(sofa.color, LightColor(x: 0.4573, y: 0.41))

        let hallway = try XCTUnwrap(envelope.data.first { $0.id == Fixtures.hallwayID })
            .toLight(reachability: .unreachable, providerID: "hue")
        XCTAssertFalse(hallway.supportsColor, "White-only bulbs must not offer colour controls")
        XCTAssertTrue(hallway.supportsDimming)
        XCTAssertNil(hallway.color)
        XCTAssertFalse(hallway.isReachable)

        // Gamut falls back to the named gamut type when no triangle is sent.
        let desk = try XCTUnwrap(envelope.data.first { $0.id == Fixtures.deskStripID })
            .toLight(reachability: .reachable, providerID: "hue")
        XCTAssertEqual(desk.gamut, .gamutB)
    }

    func testDecodesRooms() throws {
        let envelope = try decode(HueEnvelope<HueRoomDTO>.self, Fixtures.rooms)
        XCTAssertEqual(envelope.data.map(\.metadata.name), ["Living room", "Hall"])
        let living = try XCTUnwrap(envelope.data.first)
        XCTAssertEqual(living.metadata.archetype, "living_room")
        XCTAssertEqual(living.children.map(\.rtype), ["device", "device"])
        XCTAssertEqual(living.services?.first?.rtype, "grouped_light")
    }

    func testDecodesScenes() throws {
        let envelope = try decode(HueEnvelope<HueSceneDTO>.self, Fixtures.scenes)
        XCTAssertEqual(envelope.data.count, 2)
        XCTAssertEqual(envelope.data[0].metadata.name, "Relax")
        XCTAssertEqual(envelope.data[0].group.rid, Fixtures.livingRoomID)
        XCTAssertEqual(envelope.data[0].status?.active, "static")
        XCTAssertEqual(envelope.data[1].status?.active, "inactive")
    }

    func testDecodesZigbeeConnectivity() throws {
        let envelope = try decode(HueEnvelope<HueZigbeeConnectivityDTO>.self, Fixtures.zigbeeConnectivity)
        XCTAssertEqual(envelope.data.map(\.reachability), [.reachable, .unreachable, .reachable])
    }

    func testDecodesDiscoveryAndConfig() throws {
        let bridges = try JSONDecoder().decode([HueDiscoveredBridgeDTO].self, from: Data(Fixtures.discovery.utf8))
        XCTAssertEqual(bridges.first?.id, Fixtures.bridgeID)
        XCTAssertEqual(bridges.first?.internalipaddress, Fixtures.bridgeHost)
        XCTAssertEqual(bridges.first?.port, 443)

        let config = try decode(HueBridgeConfigDTO.self, Fixtures.bridgeConfig)
        XCTAssertEqual(config.bridgeid, "001788FFFE000000")
        XCTAssertEqual(config.modelid, "BSB002")
    }

    func testDecodesPairingResults() throws {
        let success = try decode([HuePairingResultDTO].self, Fixtures.pairingSuccess)
        XCTAssertEqual(success.first?.success?.username, Fixtures.applicationKey)

        let failure = try decode([HuePairingResultDTO].self, Fixtures.pairingLinkButtonNotPressed)
        XCTAssertEqual(failure.first?.error?.type, 101)
    }

    func testEnvelopeWithErrorsAndNoData() throws {
        let envelope = try decode(HueEnvelope<HueLightDTO>.self, Fixtures.unauthorized)
        XCTAssertEqual(envelope.errors.first?.description, "unauthorized user")
        XCTAssertTrue(envelope.data.isEmpty)
    }

    func testEncodesLightUpdatesWithoutNullFields() throws {
        let body = try JSONEncoder().encode(HueLightUpdate(dimming: .init(brightness: 42)))
        let object = try XCTUnwrap(try JSONSerialization.jsonObject(with: body) as? [String: Any])
        XCTAssertEqual(Set(object.keys), ["dimming"])
        XCTAssertEqual((object["dimming"] as? [String: Any])?["brightness"] as? Double, 42)
    }
}
