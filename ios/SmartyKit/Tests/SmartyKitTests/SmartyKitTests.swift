import XCTest
@testable import SmartyKit

final class SmartyKitTests: XCTestCase {
    func testVersionIsSet() {
        XCTAssertFalse(SmartyKit.version.isEmpty)
    }
}
