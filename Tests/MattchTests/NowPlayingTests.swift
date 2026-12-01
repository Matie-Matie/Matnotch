import XCTest
@testable import Mattch

final class NowPlayingTests: XCTestCase {
    func testPipeSplitsArtworkAndMultipleEventsWithoutLosingBytes() {
        var buffer = MediaLineBuffer()
        let first = Data("{\"payload\":{\"title\":\"A🎵\"}}\n".utf8)
        let second = Data("{\"payload\":{}}\n".utf8)
        let split = first.count - 5
        XCTAssertTrue(buffer.append(first.prefix(split)).isEmpty)
        let lines = buffer.append(first.suffix(first.count - split) + second)
        XCTAssertEqual(lines, [Data(first.dropLast()), Data(second.dropLast())])
    }

    func testPlayingProgressUsesEpochTimestampAndStopsAtDuration() throws {
        let data = Data(#"{"title":"Track","playing":true,"durationMicros":120000000,"elapsedTimeMicros":20000000,"timestampEpochMicros":1000000000,"playbackRate":1}"#.utf8)
        let track = try JSONDecoder().decode(MediaTrack.self, from: data)
        XCTAssertTrue(track.isValid)
        XCTAssertEqual(track.elapsed(at: Date(timeIntervalSince1970: 1005)), 25)
        XCTAssertEqual(track.elapsed(at: Date(timeIntervalSince1970: 2000)), 120)
    }

    func testPauseDoesNotAdvanceAndEmptyEventClearsTrack() throws {
        let paused = try JSONDecoder().decode(MediaTrack.self, from: Data(#"{"title":"Track","playing":false,"durationMicros":120000000,"elapsedTimeMicros":20000000,"timestampEpochMicros":1000000000}"#.utf8))
        XCTAssertEqual(paused.elapsed(at: Date(timeIntervalSince1970: 2000)), 20)
        let empty = try JSONDecoder().decode(MediaTrack.self, from: Data("{}".utf8))
        XCTAssertFalse(empty.isValid)
        XCTAssertEqual(empty.elapsed(at: .now), 0)
    }
}
