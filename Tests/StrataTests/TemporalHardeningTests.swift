import Foundation
import XCTest
@testable import Strata

/// Inputs that once trapped or misordered must now throw or order correctly.
final class TemporalHardeningTests: XCTestCase {

    // MARK: - Timestamp(seconds:nanoseconds:)

    func testSecondsCarryNormalizes() throws {
        let ts = try Timestamp(seconds: 1, nanoseconds: 1_500_000_000)
        XCTAssertEqual(ts, try Timestamp(seconds: 2, nanoseconds: 500_000_000))
        XCTAssertEqual(try Timestamp(seconds: 0, nanoseconds: .max).seconds, 4)
    }

    func testSecondsCarryOverflowThrows() throws {
        XCTAssertThrowsError(try Timestamp(seconds: .max, nanoseconds: 1_000_000_000))
        XCTAssertThrowsError(try Timestamp(seconds: .max - 3, nanoseconds: .max))
        let edge = try Timestamp(seconds: .max - 4, nanoseconds: .max)
        XCTAssertEqual(edge.seconds, .max)
        XCTAssertEqual(try Timestamp(seconds: .max, nanoseconds: 999_999_999).seconds, .max)
        XCTAssertEqual(try Timestamp(seconds: .min, nanoseconds: .max).seconds, .min + 4)
    }

    // MARK: - Timestamp(Date)

    func testTimestampFromNonFiniteDateThrows() {
        for ti in [Double.nan, .infinity, -.infinity, .greatestFiniteMagnitude, -.greatestFiniteMagnitude] {
            XCTAssertThrowsError(try Timestamp(Date(timeIntervalSince1970: ti)), "\(ti)") { error in
                guard case DateTimeParseError.outOfRange = error else {
                    return XCTFail("unexpected error \(error)")
                }
            }
        }
    }

    func testTimestampFromDateAtInt64Edges() throws {
        // 2^63 is the first Double past Int64.max.
        XCTAssertThrowsError(try Timestamp(Date(timeIntervalSince1970: 9_223_372_036_854_775_808.0)))
        // The largest Double below 2^63 is 2^63 - 1024.
        let below = try Timestamp(Date(timeIntervalSince1970: 9_223_372_036_854_774_784.0))
        XCTAssertEqual(below.seconds, 9_223_372_036_854_774_784)
        // -2^63 is exactly Int64.min.
        let low = try Timestamp(Date(timeIntervalSince1970: -9_223_372_036_854_775_808.0))
        XCTAssertEqual(low.seconds, .min)
        XCTAssertEqual(low.nanoseconds, 0)
        XCTAssertThrowsError(try Timestamp(Date(timeIntervalSince1970: -9_223_372_036_854_777_856.0)))
    }

    func testTimestampFromDateRoundsUpToNextSecond() throws {
        let ts = try Timestamp(Date(timeIntervalSince1970: 0.9999999999))
        XCTAssertEqual(ts.seconds, 1)
        XCTAssertEqual(ts.nanoseconds, 0)
        let neg = try Timestamp(Date(timeIntervalSince1970: -0.5))
        XCTAssertEqual(neg.seconds, -1)
        XCTAssertEqual(neg.nanoseconds, 500_000_000)
    }

    // MARK: - DateTimeOffset(Date)

    func testDateTimeOffsetFromDateOutsideRFC3339Throws() {
        let dates = [
            Date(timeIntervalSince1970: .nan),
            Date(timeIntervalSince1970: .infinity),
            Date(timeIntervalSince1970: -62_167_219_201), // 0000-01-01T00:00:00Z minus 1 s
            Date(timeIntervalSince1970: 253_402_300_800), // 10000-01-01T00:00:00Z
            Date.distantFuture.addingTimeInterval(1e12),
        ]
        for date in dates {
            XCTAssertThrowsError(try DateTimeOffset(date), "\(date.timeIntervalSince1970)")
        }
    }

    func testDateTimeOffsetFromDateAtRangeEnds() throws {
        let low = try DateTimeOffset(Date(timeIntervalSince1970: -62_167_219_200))
        XCTAssertEqual(low.description, "0000-01-01T00:00:00Z")
        let high = try DateTimeOffset(Date(timeIntervalSince1970: 253_402_300_799))
        XCTAssertEqual(high.description, "9999-12-31T23:59:59Z")
    }

    // MARK: - DateTimeOffset.Components

    func testComponentsTimestampValidates() throws {
        let hostile: [DateTimeOffset.Components] = [
            .init(year: .max, month: 1, day: 1, hour: 0, minute: 0, second: 0),
            .init(year: .min, month: 1, day: 1, hour: 0, minute: 0, second: 0),
            .init(year: 2024, month: .min, day: 1, hour: 0, minute: 0, second: 0),
            .init(year: 2024, month: 1, day: .max, hour: 0, minute: 0, second: 0),
            .init(year: 2024, month: 1, day: 1, hour: .max, minute: 0, second: 0),
            .init(year: 2024, month: 1, day: 1, hour: 0, minute: .min, second: 0),
            .init(year: 2024, month: 1, day: 1, hour: 0, minute: 0, second: .max),
            .init(year: 2024, month: 1, day: 1, hour: 0, minute: 0, second: 0, nanosecond: -1),
            .init(year: 2024, month: 1, day: 1, hour: 0, minute: 0, second: 0, nanosecond: .max),
            .init(year: 2024, month: 1, day: 1, hour: 0, minute: 0, second: 0, offsetSeconds: .min),
        ]
        for c in hostile {
            XCTAssertThrowsError(try c.timestamp, "\(c)")
            XCTAssertThrowsError(try c.foundationDate, "\(c)")
        }
    }

    /// Comparing components with fields out of range must not trap, and the
    /// order must stay consistent with `==`.
    func testHostileComponentsCompareWithoutTrapping() {
        let values: [DateTimeOffset.Components] = [
            .init(year: .max, month: .max, day: .max, hour: .max, minute: .max, second: .max,
                  nanosecond: .max, offsetSeconds: .min),
            .init(year: .min, month: .min, day: .min, hour: .min, minute: .min, second: .min,
                  nanosecond: .min, offsetSeconds: .max),
            .init(year: 2024, month: 1, day: 1, hour: 0, minute: 0, second: 0),
        ]
        for a in values {
            for b in values {
                let lt = a < b, gt = b < a, eq = a == b
                XCTAssertEqual([lt, gt, eq].filter { $0 }.count, 1, "\(a) vs \(b)")
            }
        }
    }

    // MARK: - Leap-second ordering

    func testLeapSecondOrdersBeforeNextMinute() throws {
        let leap = try DateTimeOffset("2016-12-31T23:59:60Z", leapSecond: .accept)
        let next = try DateTimeOffset("2017-01-01T00:00:00Z")
        let before = try DateTimeOffset("2016-12-31T23:59:59Z")
        XCTAssertEqual(leap.timestamp, next.timestamp)
        XCTAssertNotEqual(leap, next)
        XCTAssertLessThan(leap, next)
        XCTAssertFalse(next < leap)
        XCTAssertLessThan(before, leap)
        XCTAssertEqual([next, leap, before].sorted(), [before, leap, next])
    }

    /// Exactly one of `<`, `>`, `==` holds for every pair, so sorting and
    /// binary search behave.
    func testOrderIsTotalAcrossOffsetsAndLeapSeconds() throws {
        let strings = [
            "2016-12-31T23:59:60Z", "2017-01-01T00:00:00Z", "2016-12-31T23:59:59Z",
            "2017-01-01T05:30:00+05:30", "2017-01-01T05:29:60+05:30",
            "2016-12-31T23:59:60.5Z", "2017-01-01T00:00:00.5Z", "2017-01-01T00:00:00.25Z",
        ]
        let values = try strings.map { try DateTimeOffset($0, leapSecond: .accept) }
        for a in values {
            for b in values {
                let count = [a < b, b < a, a == b].filter { $0 }.count
                XCTAssertEqual(count, 1, "\(a) vs \(b)")
                if a < b { XCTAssertLessThanOrEqual(a.timestamp, b.timestamp, "\(a) vs \(b)") }
                for c in values where a < b && b < c {
                    XCTAssertLessThan(a, c, "\(a) < \(b) < \(c)")
                }
            }
        }
    }
}
