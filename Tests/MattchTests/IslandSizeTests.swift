import XCTest
@testable import Mattch

final class IslandSizeTests: XCTestCase {
    func testSizePersistsAndResetRestoresDefaults() {
        let name = "MattchSizeTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        let size = IslandSize(defaults: defaults)
        size.width = 720
        size.height = 520
        let restored = IslandSize(defaults: defaults)
        XCTAssertEqual(restored.width, 720)
        XCTAssertEqual(restored.height, 520)
        restored.reset()
        let reset = IslandSize(defaults: defaults)
        XCTAssertEqual(reset.width, 560)
        XCTAssertEqual(reset.height, 384)
    }

    func testSizeFitsSmallDisplayAndRejectsInvalidValues() {
        let name = "MattchSizeTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        defaults.set(9999.0, forKey: "islandWidth")
        defaults.set(-5.0, forKey: "islandHeight")
        let size = IslandSize(defaults: defaults)
        XCTAssertEqual(size.width, 820)
        XCTAssertEqual(size.height, 300)
        size.height = 650
        let fitted = size.fitted(to: CGSize(width: 800, height: 600))
        XCTAssertEqual(fitted.width, 736)
        XCTAssertEqual(fitted.height, 552)
        XCTAssertEqual(IslandSize.clamp(.nan, to: IslandSize.widthRange, fallback: 560), 560)
    }
}
