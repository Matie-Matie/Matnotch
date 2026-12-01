import XCTest
@testable import Mattch

final class HoverIntentTests: XCTestCase {
    private let notch = CGRect(x: 400, y: 960, width: 190, height: 40)
    private let island = CGRect(x: 215, y: 616, width: 560, height: 384)
    private let top = CGPoint(x: 495, y: 980)
    private let body = CGPoint(x: 495, y: 750)
    private let outside = CGPoint(x: 495, y: 560)

    private func makeIntent() -> HoverIntent {
        HoverIntent(hotZone: notch, islandZone: island)
    }

    func testClosingFootprintCannotReopen() {
        var intent = makeIntent()
        intent.setExpanded(true, mouse: top)
        XCTAssertNil(intent.sample(mouse: outside, now: 0))
        XCTAssertEqual(intent.sample(mouse: outside, now: 0.15), .close)
        intent.setExpanded(false, mouse: outside)
        // Return during close, then remain where the big island used to be.
        for time in [0.16, 0.2, 0.4, 0.7, 1.0] {
            XCTAssertNil(intent.sample(mouse: body, now: time))
        }
        XCTAssertEqual(intent.sample(mouse: top, now: 1.01), .open)
    }

    func testEscapeUnderPointerRequiresFreshEntry() {
        var intent = makeIntent()
        intent.setExpanded(true, mouse: top)
        intent.setExpanded(false, mouse: top)
        XCTAssertNil(intent.sample(mouse: top, now: 1))
        XCTAssertNil(intent.sample(mouse: top, now: 2))
        XCTAssertNil(intent.sample(mouse: body, now: 3))
        XCTAssertEqual(intent.sample(mouse: top, now: 3.1), .open)
    }

    func testBriefExitDoesNotCloseAndReturnCancelsDeadline() {
        var intent = makeIntent()
        intent.setExpanded(true, mouse: top)
        XCTAssertNil(intent.sample(mouse: outside, now: 0))
        XCTAssertNil(intent.sample(mouse: outside, now: 0.08))
        XCTAssertNil(intent.sample(mouse: body, now: 0.1))
        XCTAssertNil(intent.sample(mouse: outside, now: 0.2))
        XCTAssertNil(intent.sample(mouse: outside, now: 0.3))
        XCTAssertEqual(intent.sample(mouse: outside, now: 0.35), .close)
    }

    func testNearNotchDoesNotOpen() {
        var intent = makeIntent()
        for point in [CGPoint(x: 390, y: 980), CGPoint(x: 600, y: 980),
                      CGPoint(x: 495, y: 955), body] {
            XCTAssertNil(intent.sample(mouse: point, now: 0))
        }
        XCTAssertEqual(intent.sample(mouse: top, now: 0.01), .open)
        XCTAssertNil(intent.sample(mouse: top, now: 0.02))
    }

    func testGenuineNotchReentryCanInterruptClosingRepeatedly() {
        var intent = makeIntent()
        for cycle in 0..<20 {
            let time = Double(cycle)
            XCTAssertEqual(intent.sample(mouse: top, now: time), .open)
            intent.setExpanded(true, mouse: top)
            XCTAssertNil(intent.sample(mouse: outside, now: time + 0.01))
            XCTAssertEqual(intent.sample(mouse: outside, now: time + 0.16), .close)
            intent.setExpanded(false, mouse: outside)
            XCTAssertNil(intent.sample(mouse: body, now: time + 0.17))
        }
    }
}
