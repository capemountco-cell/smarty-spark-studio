import XCTest
@testable import SmartyKit

final class ColorConversionTests: XCTestCase {
    func testPrimariesMapToSRGBChromaticities() {
        let red = ColorConversion.xy(from: RGBColor(red: 1, green: 0, blue: 0))
        XCTAssertEqual(red.x, 0.6401, accuracy: 0.001)
        XCTAssertEqual(red.y, 0.3300, accuracy: 0.001)

        let white = ColorConversion.xy(from: RGBColor(red: 1, green: 1, blue: 1))
        XCTAssertEqual(white.x, 0.3127, accuracy: 0.001)
        XCTAssertEqual(white.y, 0.3290, accuracy: 0.001)
    }

    func testBlackFallsBackToWhitePoint() {
        XCTAssertEqual(ColorConversion.xy(from: RGBColor(red: 0, green: 0, blue: 0)), .white)
    }

    func testRoundTrip() {
        let orange = RGBColor(red: 1, green: 0.5, blue: 0)
        let back = ColorConversion.rgb(from: ColorConversion.xy(from: orange))
        XCTAssertEqual(back.red, 1, accuracy: 0.01)
        XCTAssertEqual(back.green, 0.5, accuracy: 0.01)
        XCTAssertEqual(back.blue, 0, accuracy: 0.01)
    }

    func testGamutContainsAndClamps() {
        let gamut = ColorGamut.gamutC
        XCTAssertTrue(gamut.contains(.white))
        XCTAssertFalse(gamut.contains(LightColor(x: 0.8, y: 0.1)))

        let clamped = gamut.clamped(LightColor(x: 0.1, y: 0.9))
        XCTAssertEqual(clamped.x, 0.17, accuracy: 0.0001)
        XCTAssertEqual(clamped.y, 0.7, accuracy: 0.0001)
        XCTAssertEqual(gamut.clamped(.white), .white)
    }

    func testLightColorClampsComponents() {
        XCTAssertEqual(LightColor(x: 1.5, y: -0.2), LightColor(x: 1, y: 0))
    }
}

final class HostValidatorTests: XCTestCase {
    func testAcceptsIPv4AndLocalHostnames() {
        XCTAssertEqual(HostValidator.normalize(" 192.0.2.10 "), "192.0.2.10")
        XCTAssertEqual(HostValidator.normalize("Hue-Bridge.local"), "hue-bridge.local")
    }

    func testRejectsBadInput() {
        for input in ["", "999.1.1.1", "192.0.2", "192.0.2.10:443", "https://192.0.2.10",
                      "192.0.2.10/api", "a..b", "-bridge", "bridge name", "1.2.3.4.5"] {
            XCTAssertNil(HostValidator.normalize(input), "Should reject \(input)")
        }
    }
}

final class LightErrorTests: XCTestCase {
    func testEveryErrorHasUserFacingText() {
        let errors: [LightError] = [
            .bridgeUnreachable, .unauthorized, .linkButtonNotPressed, .notPaired,
            .lightUnreachable(lightName: "Lamp"), .noBridgesFound, .discoveryUnavailable,
            .discoveryRateLimited, .invalidAddress("x"), .notAHueBridge, .bridgeError("x"),
            .invalidResponse("x"), .unsupported("x"), .secureStorage("x"),
        ]
        for error in errors {
            XCTAssertFalse((error.errorDescription ?? "").isEmpty, "\(error)")
        }
        XCTAssertTrue(LightError.unauthorized.requiresPairing)
        XCTAssertTrue(LightError.bridgeUnreachable.isRetryable)
        XCTAssertFalse(LightError.unauthorized.isRetryable)
    }
}
