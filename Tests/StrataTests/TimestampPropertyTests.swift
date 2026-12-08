import Foundation
import XCTest
@testable import Strata

/// Deterministic generator, so a failure reproduces.
private struct SplitMix64: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

final class TimestampPropertyTests: XCTestCase {

    private let iterations = 20_000

    private func randomTimestamp(_ rng: inout SplitMix64) throws -> Timestamp {
        let seconds = Int64.random(
            in: Timestamp.rfc3339Min.seconds...Timestamp.rfc3339Max.seconds, using: &rng
        )
        let nanos: UInt32
        switch Int.random(in: 0..<4, using: &rng) {
        case 0: nanos = 0
        case 1: nanos = UInt32.random(in: 0..<1_000, using: &rng) * 1_000_000
        case 2: nanos = UInt32.random(in: 0..<1_000_000, using: &rng) * 1_000
        default: nanos = UInt32.random(in: 0..<1_000_000_000, using: &rng)
        }
        return try Timestamp(seconds: seconds, nanoseconds: nanos)
    }

    /// Every instant in range formats, parses back to itself, and re-formats identically.
    func testStringRoundTripAcrossTheWholeRange() throws {
        var rng = SplitMix64(state: 1)
        for _ in 0..<iterations {
            let ts = try randomTimestamp(&rng)
            let s = try XCTUnwrap(ts.rfc3339String(), "\(ts.seconds)")
            let parsed = try Timestamp(s)
            XCTAssertEqual(parsed, ts, s)
            XCTAssertEqual(parsed.rfc3339String(), s)
            let grouped = try XCTUnwrap(ts.rfc3339String(fractional: .ifNeededInGroupsOfThree))
            XCTAssertEqual(try Timestamp(grouped), ts, grouped)
        }
    }

    /// The same instant written with any valid offset decodes to the same Timestamp.
    func testOffsetsNormalize() throws {
        var rng = SplitMix64(state: 2)
        for _ in 0..<iterations {
            let ts = try randomTimestamp(&rng)
            let offsetMinutes = Int.random(in: -(23 * 60 + 59)...(23 * 60 + 59), using: &rng)
            let shifted = try Timestamp(seconds: ts.seconds + Int64(offsetMinutes * 60), nanoseconds: ts.nanoseconds)
            // Write the local reading at that offset by hand.
            var local = RFC3339Parser.timestampToComponents(shifted)
            local.offsetSeconds = offsetMinutes * 60
            guard (0...9999).contains(local.year) else { continue }
            let s = RFC3339Parser.formatDateTime(local)
            XCTAssertEqual(try Timestamp(s), ts, s)
            XCTAssertEqual(try DateTimeOffset(s).timestamp, ts, s)
        }
    }

    /// The civil-from-days conversion agrees with Foundation's Gregorian calendar.
    func testComponentsAgreeWithFoundationCalendar() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "UTC"))
        var rng = SplitMix64(state: 3)
        // Foundation's calendar switches to Julian before 1582, so stay after it.
        let start: Int64 = -12_219_292_800 // 1582-10-15T00:00:00Z
        for _ in 0..<iterations {
            let seconds = Int64.random(in: start...Timestamp.rfc3339Max.seconds, using: &rng)
            let c = RFC3339Parser.timestampToComponents(try Timestamp(seconds: seconds, nanoseconds: 0))
            let f = calendar.dateComponents(
                [.year, .month, .day, .hour, .minute, .second],
                from: Date(timeIntervalSince1970: TimeInterval(seconds))
            )
            XCTAssertEqual(
                [c.year, c.month, c.day, c.hour, c.minute, c.second],
                [f.year, f.month, f.day, f.hour, f.minute, f.second].map { $0 ?? -1 },
                "seconds \(seconds)"
            )
        }
    }

    /// Offset-free values round-trip through their string form.
    func testDateTimeAndTimeRoundTrip() throws {
        var rng = SplitMix64(state: 4)
        for _ in 0..<iterations {
            let ts = try randomTimestamp(&rng)
            let c = RFC3339Parser.timestampToComponents(ts)
            let dt = try DateTime(
                year: c.year, month: c.month, day: c.day,
                hour: c.hour, minute: c.minute, second: c.second, nanosecond: c.nanosecond
            )
            XCTAssertEqual(try DateTime(dt.description), dt, dt.description)
            XCTAssertEqual(try Time(dt.time.description), dt.time, dt.time.description)
            XCTAssertEqual(try GregorianDate(dt.date.description), dt.date)
        }
    }

    /// Invalid inputs throw instead of trapping.
    func testHostileInputsThrow() throws {
        XCTAssertThrowsError(try DateTimeOffset(
            year: 2024, month: 1, day: 1, hour: 0, minute: 0, second: 0, offsetSeconds: Int.min
        ))
        XCTAssertThrowsError(try DateTimeOffset(
            year: 2024, month: 1, day: 1, hour: 0, minute: 0, second: 0, offsetSeconds: Int.max
        ))
        XCTAssertThrowsError(try DateTimeOffset(
            year: Int.max, month: 1, day: 1, hour: 0, minute: 0, second: 0
        ))
        XCTAssertThrowsError(try DateTimeOffset(
            year: 2024, month: 1, day: 1, hour: 0, minute: 0, second: 0, nanosecond: Int.min
        ))
        XCTAssertThrowsError(try Timestamp(String(repeating: "9", count: 10_000)))
        XCTAssertThrowsError(try Timestamp("2024-01-01T00:00:00." + String(repeating: "9", count: 10_000)))
        XCTAssertEqual(
            try Timestamp("2024-01-01T00:00:00." + String(repeating: "9", count: 100) + "Z").nanoseconds,
            999_999_999
        )
        XCTAssertThrowsError(try Timestamp("2024-01-01T00:00:00Z\u{0}"))
        XCTAssertThrowsError(try Timestamp("２０２４-01-01T00:00:00Z"))
    }
}
