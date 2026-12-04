import XCTest
@testable import SmartyKit

@MainActor
final class AppModelTests: XCTestCase {
    func testStartsInSetupWhenNotPaired() async {
        let app = AppModel(provider: MockLightProvider(paired: false))
        await app.start()
        XCTAssertEqual(app.phase, .setup)
    }

    func testStartsInHomeWhenPaired() async {
        let app = AppModel(provider: MockLightProvider())
        await app.start()
        XCTAssertEqual(app.phase, .home)
        XCTAssertEqual(app.pairedHub, MockLightProvider.sampleHub)
    }

    func testUnpairReturnsToSetup() async {
        let provider = MockLightProvider()
        let app = AppModel(provider: provider)
        await app.start()
        await app.unpair()
        XCTAssertEqual(app.phase, .setup)
        let paired = await provider.isPaired()
        XCTAssertFalse(paired)
    }
}

@MainActor
final class SetupViewModelTests: XCTestCase {
    func testDiscoverListsHubs() async {
        let model = SetupViewModel(provider: MockLightProvider(paired: false))
        await model.discover()
        XCTAssertEqual(model.hubs, [MockLightProvider.sampleHub])
        XCTAssertTrue(model.hasSearched)
        XCTAssertNil(model.discoveryError)
    }

    func testDiscoveryRateLimitIsShown() async {
        let provider = MockLightProvider(paired: false)
        await provider.setError(.discoveryRateLimited, for: .discover)
        let model = SetupViewModel(provider: provider)
        await model.discover()
        XCTAssertEqual(model.discoveryError, .discoveryRateLimited)
        XCTAssertTrue(model.hubs.isEmpty)
    }

    func testManualAddressSelectsHub() async {
        let model = SetupViewModel(provider: MockLightProvider(paired: false))
        model.manualAddress = "192.0.2.10"
        await model.connectManually()
        XCTAssertEqual(model.selectedHub?.host, "192.0.2.10")
    }

    func testBadManualAddressShowsError() async {
        let model = SetupViewModel(provider: MockLightProvider(paired: false))
        model.manualAddress = "not an ip"
        await model.connectManually()
        XCTAssertEqual(model.discoveryError, .invalidAddress("not an ip"))
        XCTAssertNil(model.selectedHub)
    }

    func testPairingRequiresLinkButtonThenSucceeds() async {
        let provider = MockLightProvider(paired: false)
        await provider.setError(.linkButtonNotPressed, for: .pair)
        let model = SetupViewModel(provider: provider)
        model.selectedHub = MockLightProvider.sampleHub

        let first = await model.pair()
        XCTAssertFalse(first)
        XCTAssertEqual(model.pairingError, .linkButtonNotPressed)

        await provider.setError(nil, for: .pair)
        let second = await model.pair()
        XCTAssertTrue(second)
        XCTAssertNil(model.pairingError)
    }
}

@MainActor
final class HomeViewModelTests: XCTestCase {
    private func loadedModel(_ provider: MockLightProvider = MockLightProvider()) async -> HomeViewModel {
        let model = HomeViewModel(provider: provider)
        await model.refresh()
        return model
    }

    func testSectionsGroupByRoomWithOtherLast() async {
        let model = await loadedModel()
        XCTAssertEqual(model.sections.map(\.title), ["Hall", "Living room", "Other"])
        XCTAssertEqual(model.sections[1].lights.map(\.name), ["Desk strip", "Sofa lamp"])
        XCTAssertEqual(model.sections[2].lights.map(\.name), ["Porch"])
        XCTAssertEqual(model.sections[0].summary, "1 not responding")
        XCTAssertEqual(model.sections[1].summary, "2 on")
        XCTAssertEqual(model.roomName(forLightID: "sofa"), "Living room")
    }

    func testRefreshFailureShowsBridgeUnreachable() async {
        let provider = MockLightProvider()
        await provider.setError(.bridgeUnreachable, for: .fetchLights)
        let model = await loadedModel(provider)
        XCTAssertEqual(model.error, .bridgeUnreachable)
        XCTAssertTrue(model.hasLoaded)

        await provider.setError(nil, for: .fetchLights)
        await model.refresh()
        XCTAssertNil(model.error)
        XCTAssertEqual(model.lights.count, 4)
    }

    func testRoomFailureStillShowsLights() async {
        let provider = MockLightProvider()
        await provider.setError(.bridgeError("busy"), for: .fetchRooms)
        let model = await loadedModel(provider)
        XCTAssertNil(model.error)
        XCTAssertEqual(model.sections.map(\.title), ["Other"])
    }

    func testUnauthorizedIsSurfacedForRepairing() async {
        let provider = MockLightProvider()
        await provider.setError(.unauthorized, for: .fetchLights)
        let model = await loadedModel(provider)
        XCTAssertEqual(model.error, .unauthorized)
        XCTAssertEqual(model.error?.requiresPairing, true)
    }

    func testSetPowerUpdatesOptimistically() async {
        let provider = MockLightProvider()
        let model = await loadedModel(provider)
        await model.setPower(true, for: "porch")
        XCTAssertEqual(model.light(id: "porch")?.isOn, true)
        let stored = await provider.lights.first { $0.id == "porch" }?.isOn
        XCTAssertEqual(stored, true)
    }

    func testFailedControlRollsBack() async {
        let provider = MockLightProvider()
        let model = await loadedModel(provider)
        await provider.setError(.lightUnreachable(lightName: "Sofa lamp"), for: .setPower)
        await model.setPower(false, for: "sofa")
        XCTAssertEqual(model.light(id: "sofa")?.isOn, true, "State should roll back")
        XCTAssertEqual(model.error, .lightUnreachable(lightName: "Sofa lamp"))
    }

    func testBrightnessIsClamped() async {
        let provider = MockLightProvider()
        let model = await loadedModel(provider)
        await model.setBrightness(150, for: "sofa")
        XCTAssertEqual(model.light(id: "sofa")?.brightness, 100)
    }

    func testColorIsClampedToGamut() async {
        let model = await loadedModel()
        await model.setColor(LightColor(x: 0.8, y: 0.1), for: "sofa")
        let color = try? XCTUnwrap(model.light(id: "sofa")?.color)
        XCTAssertEqual(color?.x ?? 0, 0.6915, accuracy: 0.0001)
    }

    func testScenesGroupAndActivate() async {
        let provider = MockLightProvider()
        let model = await loadedModel(provider)
        XCTAssertEqual(model.sceneGroups.map(\.title), ["Hall", "Living room"])

        let bright = try? XCTUnwrap(model.scenes.first { $0.id == "bright" })
        await model.activate(bright!)
        XCTAssertEqual(model.scenes.first { $0.id == "bright" }?.isActive, true)
        XCTAssertEqual(model.scenes.first { $0.id == "relax" }?.isActive, false)
        XCTAssertEqual(model.scenes.first { $0.id == "night" }?.isActive, false)
        XCTAssertEqual(model.toast, "“Bright” is on in Living room")
    }

    func testSceneActivationFailureShowsError() async {
        let provider = MockLightProvider()
        let model = await loadedModel(provider)
        await provider.setError(.bridgeUnreachable, for: .activateScene)
        await model.activate(model.scenes[0])
        XCTAssertEqual(model.error, .bridgeUnreachable)
        XCTAssertNil(model.toast)
    }
}
