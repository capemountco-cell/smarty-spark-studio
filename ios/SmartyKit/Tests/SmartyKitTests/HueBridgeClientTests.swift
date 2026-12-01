import XCTest
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
@testable import SmartyKit

final class HueBridgeClientTests: XCTestCase {
    private var bridge: MockBridge!

    override func setUp() {
        super.setUp()
        bridge = MockBridge()
    }

    private func client(key: String? = Fixtures.applicationKey) throws -> HueBridgeClient {
        try HueBridgeClient(host: Fixtures.bridgeHost, applicationKey: key, transport: bridge)
    }

    func testGetSendsApplicationKeyHeaderOverHTTPS() async throws {
        bridge.stubStandardResources()
        let lights: [HueLightDTO] = try await client().resources(.light)
        XCTAssertEqual(lights.count, 3)

        let request = try XCTUnwrap(bridge.requests.first)
        XCTAssertEqual(request.httpMethod, "GET")
        XCTAssertEqual(request.url?.absoluteString, "https://192.0.2.10/clip/v2/resource/light")
        XCTAssertEqual(request.value(forHTTPHeaderField: "hue-application-key"), Fixtures.applicationKey)
    }

    func testAuthenticatedRequestWithoutKeyThrowsNotPaired() async throws {
        do {
            let _: [HueLightDTO] = try await client(key: nil).resources(.light)
            XCTFail("Expected notPaired")
        } catch let error as LightError {
            XCTAssertEqual(error, .notPaired)
        }
        XCTAssertTrue(bridge.requests.isEmpty, "Nothing should be sent without a key")
    }

    func testForbiddenMapsToUnauthorized() async throws {
        bridge.stub("GET", "/clip/v2/resource/light", status: 403, json: Fixtures.unauthorized)
        await assertThrows(.unauthorized) { let _: [HueLightDTO] = try await self.client().resources(.light) }
    }

    func testUnauthorizedStatusMapsToUnauthorized() async throws {
        bridge.stub("GET", "/clip/v2/resource/room", status: 401, json: Fixtures.unauthorized)
        await assertThrows(.unauthorized) { let _: [HueRoomDTO] = try await self.client().resources(.room) }
    }

    func testConnectionFailureMapsToBridgeUnreachable() async throws {
        bridge.fail("GET", "/clip/v2/resource/light", with: URLError(.cannotConnectToHost))
        await assertThrows(.bridgeUnreachable) { let _: [HueLightDTO] = try await self.client().resources(.light) }
    }

    func testTimeoutMapsToBridgeUnreachable() async throws {
        bridge.fail("GET", "/clip/v2/resource/light", with: URLError(.timedOut))
        await assertThrows(.bridgeUnreachable) { let _: [HueLightDTO] = try await self.client().resources(.light) }
    }

    func testErrorsInEnvelopeBecomeBridgeError() async throws {
        bridge.stub("PUT", "/clip/v2/resource/light/\(Fixtures.sofaLampID)", status: 207,
                    json: #"{"errors":[{"description":"device (light) has communication issues"}],"data":[]}"#)
        await assertThrows(.bridgeError("device (light) has communication issues")) {
            try await self.client().update(.light, id: Fixtures.sofaLampID, body: HueLightUpdate(on: .init(on: true)))
        }
    }

    func testPutSendsJSONBody() async throws {
        bridge.stub("PUT", "/clip/v2/resource/light/\(Fixtures.sofaLampID)", json: Fixtures.putSuccess)
        try await client().update(.light, id: Fixtures.sofaLampID, body: HueLightUpdate(on: .init(on: false)))

        let request = try XCTUnwrap(bridge.requests.first)
        XCTAssertEqual(request.httpMethod, "PUT")
        XCTAssertEqual(request.value(forHTTPHeaderField: "Content-Type"), "application/json")
        XCTAssertEqual((request.jsonBody?["on"] as? [String: Any])?["on"] as? Bool, false)
    }

    func testRejectsUnsafeResourceIDs() async throws {
        await assertThrows(.invalidResponse("Invalid resource ID")) {
            try await self.client().update(.light, id: "../../api", body: HueLightUpdate(on: .init(on: true)))
        }
        XCTAssertTrue(bridge.requests.isEmpty)
    }

    func testPairingSendsDeviceTypeWithoutKeyHeader() async throws {
        bridge.stub("POST", "/api", json: Fixtures.pairingSuccess)
        let key = try await client(key: nil).createApplicationKey(deviceType: "smarty#iphone")
        XCTAssertEqual(key, Fixtures.applicationKey)

        let request = try XCTUnwrap(bridge.requests.first)
        XCTAssertEqual(request.httpMethod, "POST")
        XCTAssertEqual(request.url?.absoluteString, "https://192.0.2.10/api")
        XCTAssertEqual(request.jsonBody?["devicetype"] as? String, "smarty#iphone")
        XCTAssertNil(request.value(forHTTPHeaderField: "hue-application-key"))
    }

    func testPairingBeforeLinkButtonThrows() async throws {
        bridge.stub("POST", "/api", json: Fixtures.pairingLinkButtonNotPressed)
        await assertThrows(.linkButtonNotPressed) {
            _ = try await self.client(key: nil).createApplicationKey(deviceType: "smarty#iphone")
        }
    }

    func testBridgeConfigRejectsNonHueDevices() async throws {
        bridge.stub("GET", "/api/0/config", json: #"{"hello":"router"}"#)
        await assertThrows(.notAHueBridge) { _ = try await self.client(key: nil).bridgeConfig() }
    }

    func testInvalidHostIsRejected() {
        XCTAssertThrowsError(try HueBridgeClient(host: "https://evil.example/path", applicationKey: nil, transport: bridge))
    }

    func testDiscoveryParsesBridges() async throws {
        bridge.stub("GET", "/", json: Fixtures.discovery)
        let bridges = try await HueDiscoveryService(transport: bridge).discover()
        XCTAssertEqual(bridges.map(\.internalipaddress), [Fixtures.bridgeHost])
        XCTAssertEqual(bridge.requests.first?.url, HueDiscoveryService.endpoint)
    }

    func testDiscoveryRateLimit() async throws {
        bridge.stub("GET", "/", status: 429, json: "[]")
        await assertThrows(.discoveryRateLimited) { _ = try await HueDiscoveryService(transport: self.bridge).discover() }
    }

    func testDiscoveryOffline() async throws {
        bridge.fail("GET", "/", with: URLError(.notConnectedToInternet))
        await assertThrows(.discoveryUnavailable) { _ = try await HueDiscoveryService(transport: self.bridge).discover() }
    }
}

/// Asserts that `operation` throws exactly `expected`.
func assertThrows(
    _ expected: LightError,
    file: StaticString = #filePath,
    line: UInt = #line,
    _ operation: () async throws -> Void
) async {
    do {
        try await operation()
        XCTFail("Expected \(expected) but nothing was thrown", file: file, line: line)
    } catch let error as LightError {
        XCTAssertEqual(error, expected, file: file, line: line)
    } catch {
        XCTFail("Expected \(expected) but got \(error)", file: file, line: line)
    }
}
