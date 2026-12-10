import XCTest
@testable import Strata

// MARK: - DateTimeOffset Tests

final class DateTimeOffsetTests: XCTestCase {

    // MARK: - Parsing

    func testBasicDateTimeUTC() throws {
        let dt = try DateTimeOffset("2024-01-15T08:30:00Z")
        XCTAssertEqual(dt.year, 2024)
        XCTAssertEqual(dt.month, 1)
        XCTAssertEqual(dt.day, 15)
        XCTAssertEqual(dt.hour, 8)
        XCTAssertEqual(dt.minute, 30)
        XCTAssertEqual(dt.second, 0)
        XCTAssertEqual(dt.nanosecond, 0)
        XCTAssertEqual(dt.offsetSeconds, 0)
    }

    func testLowercaseZ() throws {
        let dt = try DateTimeOffset("2024-01-15T08:30:00z")
        XCTAssertEqual(dt.offsetSeconds, 0)
    }

    func testLowercaseT() throws {
        let dt = try DateTimeOffset("2024-01-15t08:30:00Z")
        XCTAssertEqual(dt.hour, 8)
    }

    func testPositiveOffset() throws {
        let dt = try DateTimeOffset("2024-06-15T14:30:00+05:30")
        XCTAssertEqual(dt.offsetSeconds, 5 * 3600 + 30 * 60)
    }

    func testNegativeOffset() throws {
        let dt = try DateTimeOffset("2024-12-31T23:59:59-08:00")
        XCTAssertEqual(dt.hour, 23)
        XCTAssertEqual(dt.offsetSeconds, -8 * 3600)
    }

    func testZeroPositiveOffset() throws {
        let dt = try DateTimeOffset("2024-01-01T00:00:00+00:00")
        XCTAssertEqual(dt.offsetSeconds, 0)
    }

    func testZeroNegativeOffset() throws {
        let dt = try DateTimeOffset("2024-01-01T00:00:00-00:00")
        XCTAssertEqual(dt.offsetSeconds, 0)
    }

    func testMaxPositiveOffset() throws {
        let dt = try DateTimeOffset("2024-01-15T08:30:00+23:59")
        XCTAssertEqual(dt.offsetSeconds, 23 * 3600 + 59 * 60)
    }

    func testMaxNegativeOffset() throws {
        let dt = try DateTimeOffset("2024-01-15T08:30:00-23:59")
        XCTAssertEqual(dt.offsetSeconds, -(23 * 3600 + 59 * 60))
    }

    func testInvalidOffsetHour() {
        XCTAssertThrowsError(try DateTimeOffset("2024-01-15T08:30:00+24:00"))
    }

    func testInvalidOffsetMinute() {
        XCTAssertThrowsError(try DateTimeOffset("2024-01-15T08:30:00+00:60"))
    }

    func testInvalidOffsetMinute99() {
        XCTAssertThrowsError(try DateTimeOffset("2024-01-15T08:30:00+00:99"))
    }

    // MARK: - Fractional Seconds (1-9+ digits)

    func testFractional1Digit() throws {
        XCTAssertEqual(try DateTimeOffset("2024-01-15T08:30:00.1Z").nanosecond, 100_000_000)
    }

    func testFractional2Digits() throws {
        XCTAssertEqual(try DateTimeOffset("2024-01-15T08:30:00.12Z").nanosecond, 120_000_000)
    }

    func testFractional3Digits() throws {
        XCTAssertEqual(try DateTimeOffset("2024-01-15T08:30:00.123Z").nanosecond, 123_000_000)
    }

    func testFractional4Digits() throws {
        XCTAssertEqual(try DateTimeOffset("2024-01-15T08:30:00.1234Z").nanosecond, 123_400_000)
    }

    func testFractional5Digits() throws {
        XCTAssertEqual(try DateTimeOffset("2024-01-15T08:30:00.12345Z").nanosecond, 123_450_000)
    }

    func testFractional6Digits() throws {
        XCTAssertEqual(try DateTimeOffset("2024-01-15T08:30:00.123456Z").nanosecond, 123_456_000)
    }

    func testFractional7Digits() throws {
        XCTAssertEqual(try DateTimeOffset("2024-01-15T08:30:00.1234567Z").nanosecond, 123_456_700)
    }

    func testFractional8Digits() throws {
        XCTAssertEqual(try DateTimeOffset("2024-01-15T08:30:00.12345678Z").nanosecond, 123_456_780)
    }

    func testFractional9Digits() throws {
        XCTAssertEqual(try DateTimeOffset("2024-01-15T08:30:00.123456789Z").nanosecond, 123_456_789)
    }

    func testFractionalMoreThan9Digits() throws {
        XCTAssertEqual(try DateTimeOffset("2024-01-15T08:30:00.123456789012Z").nanosecond, 123_456_789)
    }

    func testFractionalAllZeros() throws {
        XCTAssertEqual(try DateTimeOffset("2024-01-15T08:30:00.000Z").nanosecond, 0)
    }

    func testFractionalLeadingZeros() throws {
        XCTAssertEqual(try DateTimeOffset("2024-01-15T08:30:00.001Z").nanosecond, 1_000_000)
    }

    func testFractionalTrailingZeros() throws {
        XCTAssertEqual(try DateTimeOffset("2024-01-15T08:30:00.100Z").nanosecond, 100_000_000)
    }

    func testFractionalWithOffset() throws {
        let dt = try DateTimeOffset("2024-01-15T08:30:00.5+05:30")
        XCTAssertEqual(dt.nanosecond, 500_000_000)
        XCTAssertEqual(dt.offsetSeconds, 5 * 3600 + 30 * 60)
    }

    // MARK: - Leap Second

    func testLeapSecondRejectedByDefault() {
        XCTAssertThrowsError(try DateTimeOffset("2016-12-31T23:59:60Z")) { error in
            guard case DateTimeParseError.invalidValue(field: "second", value: 60) = error else {
                return XCTFail("Unexpected error: \(error)")
            }
        }
        XCTAssertThrowsError(try DateTimeOffset("2017-01-01T00:59:60+01:00"))
    }

    func testLeapSecond() throws {
        XCTAssertEqual(
            try DateTimeOffset("2016-12-31T23:59:60Z", leapSecond: .accept).second, 60
        )
    }

    func testLeapSecondDecodingFollowsUserInfoPolicy() throws {
        let json = Data(#"["2016-12-31T23:59:60Z"]"#.utf8)
        XCTAssertThrowsError(try JSONDecoder().decode([DateTimeOffset].self, from: json))

        let accepting = JSONDecoder()
        accepting.userInfo[.strataLeapSecondPolicy] = LeapSecondPolicy.accept
        XCTAssertEqual(try accepting.decode([DateTimeOffset].self, from: json)[0].second, 60)

        let rejecting = JSONDecoder()
        rejecting.userInfo[.strataLeapSecondPolicy] = LeapSecondPolicy.reject
        XCTAssertThrowsError(try rejecting.decode([DateTimeOffset].self, from: json))
    }

    func testLeapSecondTimestamp() throws {
        // Leap second maps to second 0 of the next minute
        let dt = try DateTimeOffset("2016-12-31T23:59:60Z", leapSecond: .accept)
        let normal = try DateTimeOffset("2017-01-01T00:00:00Z")
        XCTAssertEqual(dt.timestamp.seconds, normal.timestamp.seconds)
    }

    // MARK: - Component Init

    func testComponentInit() throws {
        let dt = try DateTimeOffset(
            year: 2024, month: 6, day: 15,
            hour: 14, minute: 30, second: 0
        )
        XCTAssertEqual(dt.year, 2024)
        XCTAssertEqual(dt.month, 6)
        XCTAssertEqual(dt.day, 15)
        XCTAssertEqual(dt.hour, 14)
        XCTAssertEqual(dt.minute, 30)
        XCTAssertEqual(dt.second, 0)
        XCTAssertEqual(dt.nanosecond, 0)
        XCTAssertEqual(dt.offsetSeconds, 0)
    }

    func testComponentInitWithNanosAndOffset() throws {
        let dt = try DateTimeOffset(
            year: 2024, month: 1, day: 15,
            hour: 8, minute: 30, second: 0,
            nanosecond: 500_000_000, offsetSeconds: 19800
        )
        XCTAssertEqual(dt.nanosecond, 500_000_000)
        XCTAssertEqual(dt.offsetSeconds, 19800)
    }

    func testComponentInitInvalidMonth() {
        XCTAssertThrowsError(try DateTimeOffset(
            year: 2024, month: 13, day: 1,
            hour: 0, minute: 0, second: 0
        ))
    }

    func testComponentInitInvalidDay() {
        XCTAssertThrowsError(try DateTimeOffset(
            year: 2024, month: 2, day: 30,
            hour: 0, minute: 0, second: 0
        ))
    }

    func testComponentInitInvalidHour() {
        XCTAssertThrowsError(try DateTimeOffset(
            year: 2024, month: 1, day: 1,
            hour: 24, minute: 0, second: 0
        ))
    }

    func testComponentInitInvalidMinute() {
        XCTAssertThrowsError(try DateTimeOffset(
            year: 2024, month: 1, day: 1,
            hour: 0, minute: 60, second: 0
        ))
    }

    func testComponentInitInvalidSecond() {
        XCTAssertThrowsError(try DateTimeOffset(
            year: 2024, month: 1, day: 1,
            hour: 0, minute: 0, second: 61
        ))
    }

    func testComponentInitInvalidNanosecond() {
        XCTAssertThrowsError(try DateTimeOffset(
            year: 2024, month: 1, day: 1,
            hour: 0, minute: 0, second: 0,
            nanosecond: -1
        ))
    }

    func testComponentInitNanosecondTooLarge() {
        XCTAssertThrowsError(try DateTimeOffset(
            year: 2024, month: 1, day: 1,
            hour: 0, minute: 0, second: 0,
            nanosecond: 1_000_000_000
        ))
    }

    func testComponentInitNonMinuteOffset() {
        // Offsets must be minute-granularity
        XCTAssertThrowsError(try DateTimeOffset(
            year: 2024, month: 1, day: 1,
            hour: 0, minute: 0, second: 0,
            offsetSeconds: 1
        ))
    }

    func testComponentInitOffsetTooLarge() {
        // Max is ±23:59 = ±86340
        XCTAssertThrowsError(try DateTimeOffset(
            year: 2024, month: 1, day: 1,
            hour: 0, minute: 0, second: 0,
            offsetSeconds: 86400
        ))
    }

    func testComponentInitLeapSecondRejectedByDefault() {
        XCTAssertThrowsError(try DateTimeOffset(
            year: 2016, month: 12, day: 31,
            hour: 23, minute: 59, second: 60
        ))
    }

    func testComponentInitLeapSecondAllowed() throws {
        let dt = try DateTimeOffset(
            year: 2016, month: 12, day: 31,
            hour: 23, minute: 59, second: 60,
            leapSecond: .accept
        )
        XCTAssertEqual(dt.second, 60)
    }

    // MARK: - Foundation Date Conversion

    func testFoundationDate() throws {
        let dt = try DateTimeOffset("2024-01-15T00:00:00Z")
        XCTAssertEqual(dt.foundationDate.timeIntervalSince1970, 1705276800, accuracy: 0.001)
    }

    func testFoundationDateWithOffset() throws {
        let dt = try DateTimeOffset("2024-01-15T00:00:00+05:30")
        // 2024-01-15T00:00:00+05:30 = 2024-01-14T18:30:00Z
        XCTAssertEqual(dt.foundationDate.timeIntervalSince1970, 1705257000, accuracy: 0.001)
    }

    func testFoundationDateWithNanos() throws {
        let dt = try DateTimeOffset("2024-01-15T00:00:00.5Z")
        XCTAssertEqual(dt.foundationDate.timeIntervalSince1970, 1705276800.5, accuracy: 0.000001)
    }

    func testUnixEpoch() throws {
        let dt = try DateTimeOffset("1970-01-01T00:00:00Z")
        XCTAssertEqual(dt.foundationDate.timeIntervalSince1970, 0, accuracy: 0.001)
    }

    func testPreEpochDate() throws {
        let dt = try DateTimeOffset("1969-12-31T23:59:59Z")
        XCTAssertEqual(dt.foundationDate.timeIntervalSince1970, -1, accuracy: 0.001)
    }

    func testInitFromFoundationDate() throws {
        let date = Foundation.Date(timeIntervalSince1970: 1718458245.123)
        let dt = try DateTimeOffset(date)
        XCTAssertEqual(dt.year, 2024)
        XCTAssertEqual(dt.month, 6)
        XCTAssertEqual(dt.day, 15)
        XCTAssertEqual(dt.hour, 13)
        XCTAssertEqual(dt.minute, 30)
        XCTAssertEqual(dt.second, 45)
        XCTAssertEqual(dt.offsetSeconds, 0)
        XCTAssertEqual(Double(dt.nanosecond) / 1_000_000_000, 0.123, accuracy: 0.001)
    }

    func testInitFromFoundationDateEpoch() throws {
        let dt = try DateTimeOffset(Foundation.Date(timeIntervalSince1970: 0))
        XCTAssertEqual(dt.year, 1970)
        XCTAssertEqual(dt.month, 1)
        XCTAssertEqual(dt.day, 1)
        XCTAssertEqual(dt.hour, 0)
    }

    func testInitFromFoundationDatePreEpoch() throws {
        let dt = try DateTimeOffset(Foundation.Date(timeIntervalSince1970: -86400))
        XCTAssertEqual(dt.year, 1969)
        XCTAssertEqual(dt.month, 12)
        XCTAssertEqual(dt.day, 31)
    }

    // MARK: - Date/Time Decomposition

    func testDatePortion() throws {
        let dt = try DateTimeOffset("2024-06-15T14:30:00Z")
        let date = dt.date
        XCTAssertEqual(date.year, 2024)
        XCTAssertEqual(date.month, 6)
        XCTAssertEqual(date.day, 15)
    }

    func testTimePortion() throws {
        let dt = try DateTimeOffset("2024-06-15T14:30:45.123Z")
        let time = dt.time
        XCTAssertEqual(time.hour, 14)
        XCTAssertEqual(time.minute, 30)
        XCTAssertEqual(time.second, 45)
        XCTAssertEqual(time.nanosecond, 123_000_000)
    }

    func testTimePortionIsTheClockReadingAtTheOffset() throws {
        let dt = try DateTimeOffset("2024-06-15T14:30:00+05:30")
        XCTAssertEqual(dt.time, try Time("14:30:00"))
    }

    func testDateTimePortionDropsTheOffset() throws {
        let dt = try DateTimeOffset("2024-06-15T14:30:00.5+05:30")
        XCTAssertEqual(dt.dateTime, try DateTime("2024-06-15T14:30:00.5"))
    }

    func testLeapSecondClampsInTimeAndDateTimePortions() throws {
        let dt = try DateTimeOffset("2016-12-31T23:59:60Z", leapSecond: .accept)
        XCTAssertEqual(dt.time.second, 59)
        XCTAssertEqual(dt.dateTime.second, 59)
    }

    // MARK: - CustomStringConvertible

    func testDescription() throws {
        let dt = try DateTimeOffset("2024-01-15T08:30:00Z")
        XCTAssertEqual(dt.description, "2024-01-15T08:30:00Z")
    }

    func testDescriptionWithNanos() throws {
        let dt = try DateTimeOffset("2024-01-15T08:30:00.123456789Z")
        XCTAssertEqual(dt.description, "2024-01-15T08:30:00.123456789Z")
    }

    func testDescriptionWithOffset() throws {
        let dt = try DateTimeOffset("2024-06-15T14:30:00+05:30")
        XCTAssertEqual(dt.description, "2024-06-15T14:30:00+05:30")
    }

    func testDescriptionWithNegativeOffset() throws {
        let dt = try DateTimeOffset("2024-06-15T14:30:00-08:00")
        XCTAssertEqual(dt.description, "2024-06-15T14:30:00-08:00")
    }

    func testDescriptionTrimsTrailingZeros() throws {
        let dt = try DateTimeOffset("2024-01-15T08:30:00.100Z")
        XCTAssertEqual(dt.description, "2024-01-15T08:30:00.1Z")
    }

    // MARK: - Equatable

    func testEqual() throws {
        let a = try DateTimeOffset("2024-01-15T08:30:00Z")
        let b = try DateTimeOffset("2024-01-15T08:30:00Z")
        XCTAssertEqual(a, b)
    }

    func testNotEqual() throws {
        let a = try DateTimeOffset("2024-01-15T08:30:00Z")
        let b = try DateTimeOffset("2024-01-15T08:30:01Z")
        XCTAssertNotEqual(a, b)
    }

    // MARK: - Comparable

    func testSortable() throws {
        let c = try DateTimeOffset("2024-06-15T12:00:00Z")
        let a = try DateTimeOffset("2024-01-01T00:00:00Z")
        let b = try DateTimeOffset("2024-03-15T08:00:00Z")
        let sorted = [c, a, b].sorted()
        XCTAssertEqual(sorted, [a, b, c])
    }

    func testComparableAcrossOffsets() throws {
        // Same instant: 14:30 +05:30 == 09:00 UTC
        let india = try DateTimeOffset("2024-01-15T14:30:00+05:30")
        let utc = try DateTimeOffset("2024-01-15T09:00:00Z")
        // Same instant, but different offsets → not equal, deterministic order by offset
        XCTAssertNotEqual(india, utc)
        // Offset 0 < 19800, so utc sorts before india
        XCTAssertTrue(utc < india)
    }

    func testComparableAcrossOffsetsIsSameInstant() throws {
        let india = try DateTimeOffset("2024-01-15T14:30:00+05:30")
        let utc = try DateTimeOffset("2024-01-15T09:00:00Z")
        XCTAssertTrue(india.isSameInstant(as: utc))
    }

    func testIsSameInstantDifferentTimes() throws {
        let a = try DateTimeOffset("2024-01-15T08:00:00Z")
        let b = try DateTimeOffset("2024-01-15T09:00:00Z")
        XCTAssertFalse(a.isSameInstant(as: b))
    }

    func testIsSameInstantIdentical() throws {
        let a = try DateTimeOffset("2024-01-15T08:30:00Z")
        let b = try DateTimeOffset("2024-01-15T08:30:00Z")
        XCTAssertTrue(a.isSameInstant(as: b))
        XCTAssertEqual(a, b) // same components too
    }

    func testComparableContractConsistency() throws {
        // Verify: a == b iff !(a < b) && !(b < a)
        let a = try DateTimeOffset("2024-01-15T14:30:00+05:30")
        let b = try DateTimeOffset("2024-01-15T09:00:00Z")
        // Different offsets → not equal
        XCTAssertNotEqual(a, b)
        // Comparable must also distinguish them
        XCTAssertTrue(a < b || b < a)
    }

    // MARK: - Hashable

    func testHashable() throws {
        let a = try DateTimeOffset("2024-01-15T08:30:00Z")
        let b = try DateTimeOffset("2024-01-15T08:30:00Z")
        var set = Set<DateTimeOffset>()
        set.insert(a)
        set.insert(b)
        XCTAssertEqual(set.count, 1)
    }

    func testHashableAsKey() throws {
        let dt = try DateTimeOffset("2024-01-15T08:30:00Z")
        var dict: [DateTimeOffset: String] = [:]
        dict[dt] = "event"
        XCTAssertEqual(dict[dt], "event")
    }

    // MARK: - Codable

    func testCodableRoundTrip() throws {
        let original = try DateTimeOffset("2024-01-15T08:30:00.123Z")
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(DateTimeOffset.self, from: data)
        XCTAssertEqual(original.components, decoded.components)
    }

    func testCodableInStruct() throws {
        struct Event: Codable, Equatable {
            let name: String
            let created: DateTimeOffset
        }
        let json = #"{"name":"test","created":"2024-01-15T08:30:00Z"}"#
        let event = try JSONDecoder().decode(Event.self, from: json.data(using: .utf8)!)
        XCTAssertEqual(event.name, "test")
        XCTAssertEqual(event.created.year, 2024)

        let reencoded = try JSONEncoder().encode(event)
        let redecoded = try JSONDecoder().decode(Event.self, from: reencoded)
        XCTAssertEqual(event, redecoded)
    }

    func testDecodingInvalidString() {
        let json = #""not-a-date""#
        XCTAssertThrowsError(
            try JSONDecoder().decode(DateTimeOffset.self, from: json.data(using: .utf8)!)
        )
    }

    func testCodableWithOffset() throws {
        let original = try DateTimeOffset("2024-06-15T14:30:00+05:30")
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(DateTimeOffset.self, from: data)
        XCTAssertEqual(decoded.offsetSeconds, 19800)
        XCTAssertEqual(original, decoded)
    }

    // MARK: - String Round-Trip

    func testStringRoundTrip() throws {
        let inputs = [
            "2024-01-15T08:30:00Z",
            "2024-06-15T14:30:00+05:30",
            "2024-12-31T23:59:59-08:00",
            "2024-01-15T08:30:00.123456789Z",
            "2000-02-29T12:00:00Z",
        ]
        for input in inputs {
            let dt = try DateTimeOffset(input)
            let reparsed = try DateTimeOffset(dt.description)
            XCTAssertEqual(dt, reparsed, "Round-trip failed for: \(input)")
        }
    }

    func testFoundationDateRoundTrip() throws {
        let dt = try DateTimeOffset("2024-06-15T14:30:45.123Z")
        let date = dt.foundationDate
        let roundTripped = try DateTimeOffset(date)
        XCTAssertEqual(
            dt.foundationDate.timeIntervalSince1970,
            roundTripped.foundationDate.timeIntervalSince1970,
            accuracy: 0.000001
        )
    }

    // MARK: - Invalid Inputs

    func testEmptyString() {
        XCTAssertThrowsError(try DateTimeOffset(""))
    }

    func testMissingOffset() {
        XCTAssertThrowsError(try DateTimeOffset("2024-01-15T08:30:00"))
    }

    func testMissingT() {
        XCTAssertThrowsError(try DateTimeOffset("2024-01-15 08:30:00Z"))
    }

    func testTrailingGarbage() {
        XCTAssertThrowsError(try DateTimeOffset("2024-01-15T08:30:00Zfoo"))
    }

    func testFractionalDotNoDigits() {
        XCTAssertThrowsError(try DateTimeOffset("2024-01-15T08:30:00.Z"))
    }

    func testInvalidMonthInDateTime() {
        XCTAssertThrowsError(try DateTimeOffset("2024-13-15T08:30:00Z"))
    }

    func testInvalidDayInDateTime() {
        XCTAssertThrowsError(try DateTimeOffset("2024-02-30T08:30:00Z"))
    }

    func testInvalidHourInDateTime() {
        XCTAssertThrowsError(try DateTimeOffset("2024-01-15T25:30:00Z"))
    }

    func testInvalidMinuteInDateTime() {
        XCTAssertThrowsError(try DateTimeOffset("2024-01-15T08:60:00Z"))
    }

    func testInvalidSecondInDateTime() {
        XCTAssertThrowsError(try DateTimeOffset("2024-01-15T08:30:61Z"))
    }

    // MARK: - Real-World API Timestamps

    func testGitHubAPI() throws {
        let dt = try DateTimeOffset("2024-03-15T09:26:53Z")
        XCTAssertEqual(dt.year, 2024)
        XCTAssertEqual(dt.month, 3)
    }

    func testAWSTimestamp() throws {
        XCTAssertEqual(try DateTimeOffset("2024-01-15T08:30:00.000Z").nanosecond, 0)
    }

    func testGoogleAPITimestamp() throws {
        XCTAssertEqual(try DateTimeOffset("2024-01-15T08:30:00.123456789Z").nanosecond, 123_456_789)
    }

    func testIndiaOffset() throws {
        XCTAssertEqual(try DateTimeOffset("2024-01-15T13:30:00+05:30").offsetSeconds, 19800)
    }

    func testNepalOffset() throws {
        XCTAssertEqual(try DateTimeOffset("2024-01-15T13:45:00+05:45").offsetSeconds, 20700)
    }

    func testNewfoundlandOffset() throws {
        XCTAssertEqual(try DateTimeOffset("2024-01-15T08:00:00-03:30").offsetSeconds, -(3 * 3600 + 30 * 60))
    }

    // MARK: - Timestamp Access

    func testTimestampFromDateTime() throws {
        let dt = try DateTimeOffset("2024-01-15T00:00:00Z")
        XCTAssertEqual(dt.timestamp.seconds, 1705276800)
        XCTAssertEqual(dt.timestamp.nanoseconds, 0)
    }

    func testTimestampWithNanos() throws {
        let dt = try DateTimeOffset("2024-01-15T00:00:00.5Z")
        XCTAssertEqual(dt.timestamp.nanoseconds, 500_000_000)
    }

    func testTimestampWithOffset() throws {
        let utc = try DateTimeOffset("2024-01-15T09:00:00Z")
        let india = try DateTimeOffset("2024-01-15T14:30:00+05:30")
        XCTAssertEqual(utc.timestamp, india.timestamp)
    }
}

// MARK: - GregorianDate Tests

final class GregorianDateTests: XCTestCase {

    func testParsing() throws {
        let d = try GregorianDate("2024-01-15")
        XCTAssertEqual(d.year, 2024)
        XCTAssertEqual(d.month, 1)
        XCTAssertEqual(d.day, 15)
    }

    func testComponentInit() throws {
        let d = try GregorianDate(year: 2024, month: 6, day: 15)
        XCTAssertEqual(d.year, 2024)
        XCTAssertEqual(d.month, 6)
        XCTAssertEqual(d.day, 15)
    }

    func testComponentInitInvalidMonth() {
        XCTAssertThrowsError(try GregorianDate(year: 2024, month: 13, day: 1))
    }

    func testComponentInitMonthZero() {
        XCTAssertThrowsError(try GregorianDate(year: 2024, month: 0, day: 1))
    }

    func testComponentInitInvalidDay() {
        XCTAssertThrowsError(try GregorianDate(year: 2024, month: 1, day: 32))
    }

    func testComponentInitDayZero() {
        XCTAssertThrowsError(try GregorianDate(year: 2024, month: 1, day: 0))
    }

    func testComponentInitFeb29NonLeap() {
        XCTAssertThrowsError(try GregorianDate(year: 2023, month: 2, day: 29))
    }

    func testComponentInitFeb29Leap() throws {
        let d = try GregorianDate(year: 2024, month: 2, day: 29)
        XCTAssertEqual(d.day, 29)
    }

    func testDescription() throws {
        XCTAssertEqual(try GregorianDate("2024-01-15").description, "2024-01-15")
    }

    func testDescriptionPadded() throws {
        let d = try GregorianDate(year: 5, month: 3, day: 9)
        XCTAssertEqual(d.description, "0005-03-09")
    }

    func testFoundationDate() throws {
        let d = try GregorianDate("2024-01-15")
        XCTAssertEqual(d.foundationDate.timeIntervalSince1970, 1705276800, accuracy: 1)
    }

    // MARK: - Comparable

    func testSortable() throws {
        let c = try GregorianDate("2024-12-31")
        let a = try GregorianDate("2024-01-01")
        let b = try GregorianDate("2024-06-15")
        XCTAssertEqual([c, a, b].sorted(), [a, b, c])
    }

    func testLessThan() throws {
        let a = try GregorianDate("2024-01-15")
        let b = try GregorianDate("2024-01-16")
        XCTAssertTrue(a < b)
    }

    func testLessThanByMonth() throws {
        let a = try GregorianDate("2024-01-31")
        let b = try GregorianDate("2024-02-01")
        XCTAssertTrue(a < b)
    }

    func testLessThanByYear() throws {
        let a = try GregorianDate("2023-12-31")
        let b = try GregorianDate("2024-01-01")
        XCTAssertTrue(a < b)
    }

    // MARK: - Hashable

    func testHashable() throws {
        let a = try GregorianDate("2024-01-15")
        let b = try GregorianDate("2024-01-15")
        XCTAssertEqual(Set([a, b]).count, 1)
    }

    func testHashableDifferentValues() throws {
        let a = try GregorianDate("2024-01-15")
        let b = try GregorianDate("2024-01-16")
        XCTAssertEqual(Set([a, b]).count, 2)
    }

    // MARK: - Codable

    func testCodableRoundTrip() throws {
        let original = try GregorianDate("2024-01-15")
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(GregorianDate.self, from: data)
        XCTAssertEqual(original, decoded)
    }

    func testCodableInStruct() throws {
        struct Birthday: Codable, Equatable {
            let name: String
            let date: GregorianDate
        }
        let json = #"{"name":"Alice","date":"2024-06-15"}"#
        let b = try JSONDecoder().decode(Birthday.self, from: json.data(using: .utf8)!)
        XCTAssertEqual(b.date.month, 6)
    }

    func testDecodingInvalid() {
        let json = #""not-a-date""#
        XCTAssertThrowsError(
            try JSONDecoder().decode(GregorianDate.self, from: json.data(using: .utf8)!)
        )
    }

    func testDecodingInvalidDate() {
        let json = #""2024-02-30""#
        XCTAssertThrowsError(
            try JSONDecoder().decode(GregorianDate.self, from: json.data(using: .utf8)!)
        )
    }

    // MARK: - String Round-Trip

    func testStringRoundTrip() throws {
        for input in ["2024-01-15", "2000-02-29", "1999-12-31", "0001-01-01"] {
            let d = try GregorianDate(input)
            let reparsed = try GregorianDate(d.description)
            XCTAssertEqual(d, reparsed, "Round-trip failed for: \(input)")
        }
    }

    // MARK: - Leap Year Validation

    func testLeapDay() throws {
        XCTAssertEqual(try GregorianDate("2024-02-29").day, 29)
    }

    func testNonLeapYear() {
        XCTAssertThrowsError(try GregorianDate("2023-02-29"))
    }

    func testCenturyNonLeap() {
        XCTAssertThrowsError(try GregorianDate("1900-02-29"))
    }

    func test400YearLeap() throws {
        XCTAssertEqual(try GregorianDate("2000-02-29").day, 29)
    }

    func testFeb28NonLeap() throws {
        XCTAssertEqual(try GregorianDate("2023-02-28").day, 28)
    }

    // MARK: - Calendar Boundaries

    func testJanuary31() throws {
        XCTAssertEqual(try GregorianDate("2024-01-31").day, 31)
    }

    func testFebruary28() throws {
        XCTAssertEqual(try GregorianDate("2023-02-28").day, 28)
    }

    func testMarch31() throws {
        XCTAssertEqual(try GregorianDate("2024-03-31").day, 31)
    }

    func testApril30() throws {
        XCTAssertEqual(try GregorianDate("2024-04-30").day, 30)
    }

    func testApril31() {
        XCTAssertThrowsError(try GregorianDate("2024-04-31"))
    }

    func testMay31() throws {
        XCTAssertEqual(try GregorianDate("2024-05-31").day, 31)
    }

    func testJune30() throws {
        XCTAssertEqual(try GregorianDate("2024-06-30").day, 30)
    }

    func testJune31() {
        XCTAssertThrowsError(try GregorianDate("2024-06-31"))
    }

    func testJuly31() throws {
        XCTAssertEqual(try GregorianDate("2024-07-31").day, 31)
    }

    func testAugust31() throws {
        XCTAssertEqual(try GregorianDate("2024-08-31").day, 31)
    }

    func testSeptember30() throws {
        XCTAssertEqual(try GregorianDate("2024-09-30").day, 30)
    }

    func testSeptember31() {
        XCTAssertThrowsError(try GregorianDate("2024-09-31"))
    }

    func testOctober31() throws {
        XCTAssertEqual(try GregorianDate("2024-10-31").day, 31)
    }

    func testNovember30() throws {
        XCTAssertEqual(try GregorianDate("2024-11-30").day, 30)
    }

    func testNovember31() {
        XCTAssertThrowsError(try GregorianDate("2024-11-31"))
    }

    func testDecember31() throws {
        XCTAssertEqual(try GregorianDate("2024-12-31").day, 31)
    }

    // MARK: - Invalid Inputs

    func testTooShort() {
        XCTAssertThrowsError(try GregorianDate("2024-01"))
    }

    func testInvalidMonth() {
        XCTAssertThrowsError(try GregorianDate("2024-13-01"))
    }

    func testInvalidDay() {
        XCTAssertThrowsError(try GregorianDate("2024-01-32"))
    }

    func testMonth00() {
        XCTAssertThrowsError(try GregorianDate("2024-00-15"))
    }

    func testDay00() {
        XCTAssertThrowsError(try GregorianDate("2024-01-00"))
    }

    func testTrailingGarbage() {
        XCTAssertThrowsError(try GregorianDate("2024-01-15X"))
    }

    func testLettersInDate() {
        XCTAssertThrowsError(try GregorianDate("20ab-01-15"))
    }

    func testEmptyString() {
        XCTAssertThrowsError(try GregorianDate(""))
    }

    // MARK: - Year Boundaries

    func testYear0001() throws {
        let d = try GregorianDate("0001-01-01")
        XCTAssertEqual(d.year, 1)
    }

    func testYear9999() throws {
        let d = try GregorianDate("9999-12-31")
        XCTAssertEqual(d.year, 9999)
        XCTAssertEqual(d.description, "9999-12-31")
    }

    func testYear0000() throws {
        let d = try GregorianDate("0000-01-01")
        XCTAssertEqual(d.year, 0)
    }

    func testComponentInitNegativeYear() {
        XCTAssertThrowsError(try GregorianDate(year: -1, month: 1, day: 1))
    }

    func testComponentInitYear10000() {
        XCTAssertThrowsError(try GregorianDate(year: 10000, month: 1, day: 1))
    }

    func testDateTimeComponentInitNegativeYear() {
        XCTAssertThrowsError(try DateTimeOffset(
            year: -1, month: 1, day: 1,
            hour: 0, minute: 0, second: 0
        ))
    }

    func testDateTimeComponentInitYear10000() {
        XCTAssertThrowsError(try DateTimeOffset(
            year: 10000, month: 1, day: 1,
            hour: 0, minute: 0, second: 0
        ))
    }
}

// MARK: - Timestamp Tests

final class TimestampTests: XCTestCase {

    func testBasicConstruction() throws {
        let ts = try Timestamp(seconds: 1705276800, nanoseconds: 0)
        XCTAssertEqual(ts.seconds, 1705276800)
        XCTAssertEqual(ts.nanoseconds, 0)
    }

    func testWithNanoseconds() throws {
        let ts = try Timestamp(seconds: 1705276800, nanoseconds: 123_456_789)
        XCTAssertEqual(ts.nanoseconds, 123_456_789)
    }

    func testTimeIntervalSince1970() throws {
        let ts = try Timestamp(seconds: 1705276800, nanoseconds: 500_000_000)
        XCTAssertEqual(ts.timeIntervalSince1970, 1705276800.5, accuracy: 0.000001)
    }

    func testFoundationDateConversion() throws {
        let ts = try Timestamp(seconds: 1705276800, nanoseconds: 0)
        XCTAssertEqual(ts.foundationDate.timeIntervalSince1970, 1705276800, accuracy: 0.001)
    }

    func testFromFoundationDate() throws {
        let date = Foundation.Date(timeIntervalSince1970: 1705276800.5)
        let ts = try Timestamp(date)
        XCTAssertEqual(ts.seconds, 1705276800)
        XCTAssertEqual(ts.nanoseconds, 500_000_000)
    }

    func testFromFoundationDateEpoch() throws {
        let ts = try Timestamp(Foundation.Date(timeIntervalSince1970: 0))
        XCTAssertEqual(ts.seconds, 0)
        XCTAssertEqual(ts.nanoseconds, 0)
    }

    func testFromFoundationDatePreEpoch() throws {
        let date = Foundation.Date(timeIntervalSince1970: -1.5)
        let ts = try Timestamp(date)
        XCTAssertEqual(ts.seconds, -2)
        XCTAssertEqual(ts.nanoseconds, 500_000_000)
    }

    func testNanosecondOverflowClamping() throws {
        // When rounding nanos hits exactly 1_000_000_000, it should roll over
        let date = Foundation.Date(timeIntervalSince1970: 0.9999999999)
        let ts = try Timestamp(date)
        XCTAssertTrue(ts.nanoseconds < 1_000_000_000)
    }

    func testNanosecondNormalization() throws {
        // 1_500_000_000 nanos = 1 second + 500_000_000 nanos
        let ts = try Timestamp(seconds: 100, nanoseconds: 1_500_000_000)
        XCTAssertEqual(ts.seconds, 101)
        XCTAssertEqual(ts.nanoseconds, 500_000_000)
    }

    func testNanosecondNormalizationExact() throws {
        let ts = try Timestamp(seconds: 100, nanoseconds: 1_000_000_000)
        XCTAssertEqual(ts.seconds, 101)
        XCTAssertEqual(ts.nanoseconds, 0)
    }

    func testNanosecondNoNormalizationNeeded() throws {
        let ts = try Timestamp(seconds: 100, nanoseconds: 999_999_999)
        XCTAssertEqual(ts.seconds, 100)
        XCTAssertEqual(ts.nanoseconds, 999_999_999)
    }

    // MARK: - Equatable

    func testEqual() throws {
        let a = try Timestamp(seconds: 100, nanoseconds: 500)
        let b = try Timestamp(seconds: 100, nanoseconds: 500)
        XCTAssertEqual(a, b)
    }

    func testNotEqualSeconds() throws {
        let a = try Timestamp(seconds: 100, nanoseconds: 0)
        let b = try Timestamp(seconds: 101, nanoseconds: 0)
        XCTAssertNotEqual(a, b)
    }

    func testNotEqualNanos() throws {
        let a = try Timestamp(seconds: 100, nanoseconds: 0)
        let b = try Timestamp(seconds: 100, nanoseconds: 1)
        XCTAssertNotEqual(a, b)
    }

    // MARK: - Comparable

    func testLessThanBySeconds() throws {
        let a = try Timestamp(seconds: 99, nanoseconds: 999_999_999)
        let b = try Timestamp(seconds: 100, nanoseconds: 0)
        XCTAssertTrue(a < b)
    }

    func testLessThanByNanos() throws {
        let a = try Timestamp(seconds: 100, nanoseconds: 0)
        let b = try Timestamp(seconds: 100, nanoseconds: 1)
        XCTAssertTrue(a < b)
    }

    func testSortable() throws {
        let c = try Timestamp(seconds: 300, nanoseconds: 0)
        let a = try Timestamp(seconds: 100, nanoseconds: 0)
        let b = try Timestamp(seconds: 200, nanoseconds: 0)
        XCTAssertEqual([c, a, b].sorted(), [a, b, c])
    }

    func testNegativeTimestamp() throws {
        let a = try Timestamp(seconds: -100, nanoseconds: 0)
        let b = try Timestamp(seconds: 0, nanoseconds: 0)
        XCTAssertTrue(a < b)
    }

    // MARK: - Hashable

    func testHashable() throws {
        let a = try Timestamp(seconds: 100, nanoseconds: 500)
        let b = try Timestamp(seconds: 100, nanoseconds: 500)
        XCTAssertEqual(Set([a, b]).count, 1)
    }

    // MARK: - Round-Trip

    func testFoundationDateRoundTrip() throws {
        let original = try Timestamp(seconds: 1705276800, nanoseconds: 123_000_000)
        let date = original.foundationDate
        let roundTripped = try Timestamp(date)
        XCTAssertEqual(original.seconds, roundTripped.seconds)
        // Allow some nanosecond precision loss from Double round-trip
        XCTAssertEqual(
            Double(original.nanoseconds),
            Double(roundTripped.nanoseconds),
            accuracy: 1000 // microsecond precision via Double
        )
    }
}

// MARK: - FractionalSecondsPolicy Tests

final class FractionalSecondsPolicyTests: XCTestCase {

    func testNeverPolicy() throws {
        let c = DateTimeOffset.Components(
            year: 2024, month: 1, day: 15,
            hour: 8, minute: 30, second: 0,
            nanosecond: 123_456_789
        )
        let result = RFC3339Parser.formatDateTime(c, fractional: .never)
        XCTAssertEqual(result, "2024-01-15T08:30:00Z")
    }

    func testNeverPolicyTime() throws {
        let c = Time.Components(hour: 8, minute: 30, second: 0, nanosecond: 123_456_789)
        let result = RFC3339Parser.formatTime(c, fractional: .never)
        XCTAssertEqual(result, "08:30:00")
    }

    func testIfNeededPolicyWithZeroNanos() throws {
        let c = DateTimeOffset.Components(
            year: 2024, month: 1, day: 15,
            hour: 8, minute: 30, second: 0,
            nanosecond: 0
        )
        let result = RFC3339Parser.formatDateTime(c, fractional: .ifNeeded)
        XCTAssertEqual(result, "2024-01-15T08:30:00Z")
    }

    func testIfNeededPolicyWithNanos() throws {
        let c = DateTimeOffset.Components(
            year: 2024, month: 1, day: 15,
            hour: 8, minute: 30, second: 0,
            nanosecond: 123_000_000
        )
        let result = RFC3339Parser.formatDateTime(c, fractional: .ifNeeded)
        XCTAssertEqual(result, "2024-01-15T08:30:00.123Z")
    }

    func testIfNeededTrimsTrailingZeros() throws {
        let c = DateTimeOffset.Components(
            year: 2024, month: 1, day: 15,
            hour: 8, minute: 30, second: 0,
            nanosecond: 100_000_000
        )
        let result = RFC3339Parser.formatDateTime(c, fractional: .ifNeeded)
        XCTAssertEqual(result, "2024-01-15T08:30:00.1Z")
    }

    func testAlwaysPolicy3Digits() throws {
        let c = DateTimeOffset.Components(
            year: 2024, month: 1, day: 15,
            hour: 8, minute: 30, second: 0,
            nanosecond: 0
        )
        let result = RFC3339Parser.formatDateTime(c, fractional: .always(digits: 3))
        XCTAssertEqual(result, "2024-01-15T08:30:00.000Z")
    }

    func testAlwaysPolicy6Digits() throws {
        let c = DateTimeOffset.Components(
            year: 2024, month: 1, day: 15,
            hour: 8, minute: 30, second: 0,
            nanosecond: 123_456_789
        )
        let result = RFC3339Parser.formatDateTime(c, fractional: .always(digits: 6))
        XCTAssertEqual(result, "2024-01-15T08:30:00.123456Z")
    }

    func testAlwaysPolicy9Digits() throws {
        let c = DateTimeOffset.Components(
            year: 2024, month: 1, day: 15,
            hour: 8, minute: 30, second: 0,
            nanosecond: 123_456_789
        )
        let result = RFC3339Parser.formatDateTime(c, fractional: .always(digits: 9))
        XCTAssertEqual(result, "2024-01-15T08:30:00.123456789Z")
    }

    func testAlwaysPolicy1Digit() throws {
        let c = DateTimeOffset.Components(
            year: 2024, month: 1, day: 15,
            hour: 8, minute: 30, second: 0,
            nanosecond: 500_000_000
        )
        let result = RFC3339Parser.formatDateTime(c, fractional: .always(digits: 1))
        XCTAssertEqual(result, "2024-01-15T08:30:00.5Z")
    }

    func testAlwaysPolicyClampedBelow() throws {
        // digits: 0 should clamp to 1
        let c = DateTimeOffset.Components(
            year: 2024, month: 1, day: 15,
            hour: 8, minute: 30, second: 0,
            nanosecond: 100_000_000
        )
        let result = RFC3339Parser.formatDateTime(c, fractional: .always(digits: 0))
        XCTAssertEqual(result, "2024-01-15T08:30:00.1Z")
    }

    func testAlwaysPolicyClampedAbove() throws {
        // digits: 15 should clamp to 9
        let c = DateTimeOffset.Components(
            year: 2024, month: 1, day: 15,
            hour: 8, minute: 30, second: 0,
            nanosecond: 123_456_789
        )
        let result = RFC3339Parser.formatDateTime(c, fractional: .always(digits: 15))
        XCTAssertEqual(result, "2024-01-15T08:30:00.123456789Z")
    }

    func testAlwaysPolicyWithOffset() throws {
        let c = DateTimeOffset.Components(
            year: 2024, month: 1, day: 15,
            hour: 8, minute: 30, second: 0,
            nanosecond: 0, offsetSeconds: 19800
        )
        let result = RFC3339Parser.formatDateTime(c, fractional: .always(digits: 3))
        XCTAssertEqual(result, "2024-01-15T08:30:00.000+05:30")
    }

    func testNeverPolicyWithNegativeOffset() throws {
        let c = DateTimeOffset.Components(
            year: 2024, month: 1, day: 15,
            hour: 8, minute: 30, second: 0,
            nanosecond: 500_000_000, offsetSeconds: -28800
        )
        let result = RFC3339Parser.formatDateTime(c, fractional: .never)
        XCTAssertEqual(result, "2024-01-15T08:30:00-08:00")
    }

    // MARK: - Time Formatting Policies

    func testTimeAlwaysPolicy() throws {
        let c = Time.Components(hour: 14, minute: 30, second: 0, nanosecond: 0)
        let result = RFC3339Parser.formatTime(c, fractional: .always(digits: 3))
        XCTAssertEqual(result, "14:30:00.000")
    }

    func testTimeIfNeeded() throws {
        let c = Time.Components(hour: 14, minute: 30, second: 0, nanosecond: 100_000_000)
        let result = RFC3339Parser.formatTime(c, fractional: .ifNeeded)
        XCTAssertEqual(result, "14:30:00.1")
    }
}

// MARK: - DateTimeOffset.Components Tests

final class DateTimeOffsetComponentsTests: XCTestCase {

    func testTimestampComputation() {
        let c = DateTimeOffset.Components(
            year: 2024, month: 1, day: 15,
            hour: 0, minute: 0, second: 0
        )
        XCTAssertEqual(try c.timestamp.seconds, 1705276800)
    }

    func testTimestampWithOffset() {
        let c = DateTimeOffset.Components(
            year: 2024, month: 1, day: 15,
            hour: 5, minute: 30, second: 0,
            offsetSeconds: 19800 // +05:30
        )
        // 05:30 +05:30 = 00:00 UTC
        XCTAssertEqual(try c.timestamp.seconds, 1705276800)
    }

    func testTimestampWithNanos() {
        let c = DateTimeOffset.Components(
            year: 2024, month: 1, day: 15,
            hour: 0, minute: 0, second: 0,
            nanosecond: 123_456_789
        )
        XCTAssertEqual(try c.timestamp.nanoseconds, 123_456_789)
    }

    func testComparableByTimestamp() {
        let earlier = DateTimeOffset.Components(
            year: 2024, month: 1, day: 15,
            hour: 0, minute: 0, second: 0
        )
        let later = DateTimeOffset.Components(
            year: 2024, month: 1, day: 15,
            hour: 0, minute: 0, second: 1
        )
        XCTAssertTrue(earlier < later)
    }

    func testEpoch() {
        let c = DateTimeOffset.Components(
            year: 1970, month: 1, day: 1,
            hour: 0, minute: 0, second: 0
        )
        XCTAssertEqual(try c.timestamp.seconds, 0)
    }

    func testPreEpoch() {
        let c = DateTimeOffset.Components(
            year: 1969, month: 12, day: 31,
            hour: 23, minute: 59, second: 59
        )
        XCTAssertEqual(try c.timestamp.seconds, -1)
    }

    func testFoundationDate() {
        let c = DateTimeOffset.Components(
            year: 2024, month: 1, day: 15,
            hour: 0, minute: 0, second: 0
        )
        XCTAssertEqual(try c.foundationDate.timeIntervalSince1970, 1705276800, accuracy: 0.001)
    }
}

// MARK: - Timestamp RFC 3339 Tests

final class TimestampRFC3339Tests: XCTestCase {

    private func encode(_ ts: Timestamp) throws -> String {
        let data = try JSONEncoder().encode([ts])
        return String(decoding: data, as: UTF8.self)
    }

    private func decode(_ json: String) throws -> Timestamp {
        try JSONDecoder().decode([Timestamp].self, from: Data(json.utf8))[0]
    }

    // MARK: Parsing

    func testParseUTC() throws {
        let ts = try Timestamp("2024-01-15T00:00:00Z")
        XCTAssertEqual(ts, try Timestamp(seconds: 1_705_276_800, nanoseconds: 0))
    }

    func testParseAppliesOffset() throws {
        XCTAssertEqual(
            try Timestamp("2024-06-15T08:00:00+02:00"),
            try Timestamp("2024-06-15T06:00:00Z")
        )
    }

    func testParseNegativeOffset() throws {
        XCTAssertEqual(
            try Timestamp("2024-06-14T22:00:00-08:00"),
            try Timestamp("2024-06-15T06:00:00Z")
        )
    }

    func testParseKeepsNanoseconds() throws {
        let ts = try Timestamp("2024-01-15T00:00:00.123456789Z")
        XCTAssertEqual(ts.nanoseconds, 123_456_789)
    }

    func testParseRejectsLeapSecondByDefault() {
        XCTAssertThrowsError(try Timestamp("2016-12-31T23:59:60Z"))
        XCTAssertThrowsError(try Timestamp("2017-01-01T00:59:60+01:00"))
    }

    func testParseLeapSecondMapsToNextMinute() throws {
        XCTAssertEqual(
            try Timestamp("2016-12-31T23:59:60Z", leapSecond: .accept),
            try Timestamp("2017-01-01T00:00:00Z")
        )
    }

    func testDecodeLeapSecondFollowsUserInfoPolicy() throws {
        let json = Data(#"["2016-12-31T23:59:60Z"]"#.utf8)
        XCTAssertThrowsError(try JSONDecoder().decode([Timestamp].self, from: json))

        let accepting = JSONDecoder()
        accepting.userInfo[.strataLeapSecondPolicy] = LeapSecondPolicy.accept
        XCTAssertEqual(
            try accepting.decode([Timestamp].self, from: json)[0],
            try Timestamp("2017-01-01T00:00:00Z")
        )
    }

    func testParseRejectsMissingOffset() {
        XCTAssertThrowsError(try Timestamp("2024-01-15T00:00:00"))
    }

    func testParseRejectsDateOnly() {
        XCTAssertThrowsError(try Timestamp("2024-01-15"))
    }

    func testParseRejectsInstantBeforeYearZero() {
        // Year 0000 locally, but year -1 in UTC.
        XCTAssertThrowsError(try Timestamp("0000-01-01T00:30:00+01:00"))
    }

    func testParseRejectsInstantAfterYear9999() {
        // Year 9999 locally, but year 10000 in UTC.
        XCTAssertThrowsError(try Timestamp("9999-12-31T23:30:00-01:00"))
    }

    func testParseAcceptsRangeEnds() throws {
        XCTAssertEqual(try Timestamp("0000-01-01T00:00:00Z"), Timestamp.rfc3339Min)
        XCTAssertEqual(try Timestamp("9999-12-31T23:59:59.999999999Z"), Timestamp.rfc3339Max)
    }

    // MARK: Formatting

    func testDescriptionWholeSeconds() {
        XCTAssertEqual(
            try Timestamp(seconds: 1_705_276_800, nanoseconds: 0).description,
            "2024-01-15T00:00:00Z"
        )
    }

    func testDescriptionPadsFractionToMilliseconds() {
        XCTAssertEqual(
            try Timestamp(seconds: 1_705_276_800, nanoseconds: 500_000_000).description,
            "2024-01-15T00:00:00.500Z"
        )
    }

    func testDescriptionPadsFractionToMicroseconds() {
        XCTAssertEqual(
            try Timestamp(seconds: 1_705_276_800, nanoseconds: 123_400_000).description,
            "2024-01-15T00:00:00.123400Z"
        )
    }

    func testDescriptionDropsTrailingZeroGroups() {
        XCTAssertEqual(
            try Timestamp("2024-01-15T00:00:00.123456000Z").description,
            "2024-01-15T00:00:00.123456Z"
        )
        XCTAssertEqual(
            try Timestamp("2024-01-15T00:00:00.000Z").description,
            "2024-01-15T00:00:00Z"
        )
    }

    func testDescriptionMicroseconds() {
        XCTAssertEqual(
            try Timestamp(seconds: 1_705_276_800, nanoseconds: 1_000).description,
            "2024-01-15T00:00:00.000001Z"
        )
    }

    func testDescriptionNanoseconds() {
        XCTAssertEqual(
            try Timestamp(seconds: 1_705_276_800, nanoseconds: 123_456_789).description,
            "2024-01-15T00:00:00.123456789Z"
        )
    }

    func testDescriptionWritesOffsetInputAsUTC() throws {
        XCTAssertEqual(
            try Timestamp("2024-06-15T08:00:00.25+02:00").description,
            "2024-06-15T06:00:00.250Z"
        )
    }

    func testDescriptionPreEpoch() {
        XCTAssertEqual(
            try Timestamp(seconds: -1, nanoseconds: 500_000_000).description,
            "1969-12-31T23:59:59.500Z"
        )
    }

    func testOutOfRangeHasNoRFC3339String() throws {
        let ts = try Timestamp(seconds: Timestamp.rfc3339Max.seconds + 1, nanoseconds: 0)
        XCTAssertNil(ts.rfc3339String())
        XCTAssertEqual(ts.description, "Timestamp(seconds: 253402300800, nanoseconds: 0)")
    }

    // MARK: Codable

    func testEncode() throws {
        let ts = try Timestamp(seconds: 1_705_276_800, nanoseconds: 120_000_000)
        XCTAssertEqual(try encode(ts), #"["2024-01-15T00:00:00.120Z"]"#)
    }

    /// Encoding writes the ProtoJSON form: the UTC reading, `Z`, and the
    /// fewest of 0, 3, 6, or 9 fraction digits.
    func testEncodeCanonicalForm() throws {
        let cases: [(String, String)] = [
            ("2024-06-15T08:00:00+02:00", "2024-06-15T06:00:00Z"),
            ("2024-06-15T06:00:00+00:00", "2024-06-15T06:00:00Z"),
            ("2024-06-15T06:00:00.000Z", "2024-06-15T06:00:00Z"),
            ("2024-06-15T06:00:00.1Z", "2024-06-15T06:00:00.100Z"),
            ("2024-06-15T08:00:00.12+02:00", "2024-06-15T06:00:00.120Z"),
            ("2024-06-15T06:00:00.123456000Z", "2024-06-15T06:00:00.123456Z"),
            ("2024-06-15T06:00:00.1234Z", "2024-06-15T06:00:00.123400Z"),
            ("2024-06-15T06:00:00.000000001Z", "2024-06-15T06:00:00.000000001Z"),
            ("2024-06-15T06:00:00.1234567899Z", "2024-06-15T06:00:00.123456789Z"),
        ]
        for (input, output) in cases {
            XCTAssertEqual(try encode(decode("[\"\(input)\"]")), "[\"\(output)\"]", input)
        }
    }

    /// A `Timestamp` built from a Foundation `Date` for a local time at a
    /// non-zero offset encodes the UTC reading with `Z`.
    func testEncodeFromFoundationDateWritesUTC() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(secondsFromGMT: 2 * 3600))
        let local = try XCTUnwrap(calendar.date(from: DateComponents(
            year: 2024, month: 6, day: 15, hour: 8, minute: 0, second: 0
        )))
        XCTAssertEqual(try encode(Timestamp(local)), #"["2024-06-15T06:00:00Z"]"#)
    }

    /// `Timestamp` decodes with the parser ``DateTimeOffset`` uses, so the two
    /// accept and reject the same strings.
    func testDecodeAcceptsWhatDateTimeOffsetAccepts() throws {
        let inputs = [
            "2024-06-15t08:00:00z",
            "2024-06-15T08:00:00.1234567899+05:45",
            "2024-06-15T08:00:00-00:00",
            "2024-06-15T08:00:00+23:59",
            "2016-12-31T23:59:60Z",
            "2024-06-15T08:00:00",
            "2024-06-15 08:00:00Z",
            "2024-02-30T08:00:00Z",
            "2024-06-15T08:00:00.Z",
        ]
        for input in inputs {
            let asOffset = try? decodeDateTimeOffset("[\"\(input)\"]")
            let asTimestamp = try? decode("[\"\(input)\"]")
            XCTAssertEqual(asTimestamp != nil, asOffset != nil, input)
            if let asOffset, let asTimestamp {
                XCTAssertEqual(asTimestamp, asOffset.timestamp, input)
            }
        }
    }

    private func decodeDateTimeOffset(_ json: String) throws -> DateTimeOffset {
        try JSONDecoder().decode([DateTimeOffset].self, from: Data(json.utf8))[0]
    }

    func testDecodeWithOffset() throws {
        XCTAssertEqual(
            try decode(#"["2024-06-15T08:00:00+02:00"]"#),
            try Timestamp("2024-06-15T06:00:00Z")
        )
    }

    func testRoundTrip() throws {
        let ts = try Timestamp(seconds: 1_705_276_800, nanoseconds: 123_456_789)
        XCTAssertEqual(try decode(try encode(ts)), ts)
    }

    func testDecodeInvalidThrows() {
        XCTAssertThrowsError(try decode(#"["2024-01-15T00:00:00"]"#))
        XCTAssertThrowsError(try decode(#"[1705276800]"#))
    }

    func testEncodeRangeEnds() throws {
        XCTAssertEqual(try encode(Timestamp.rfc3339Min), #"["0000-01-01T00:00:00Z"]"#)
        XCTAssertEqual(try encode(Timestamp.rfc3339Max), #"["9999-12-31T23:59:59.999999999Z"]"#)
    }

    func testEncodeOutOfRangeThrows() throws {
        let ts = try Timestamp(seconds: Timestamp.rfc3339Min.seconds - 1, nanoseconds: 0)
        XCTAssertThrowsError(try encode(ts))
    }

    // MARK: Fraction policy

    func testRFC3339StringDefaultsToGroupsOfThree() throws {
        let ts = try Timestamp(seconds: 1_705_276_800, nanoseconds: 500_000_000)
        XCTAssertEqual(ts.rfc3339String(), "2024-01-15T00:00:00.500Z")
        XCTAssertEqual(
            ts.rfc3339String(fractional: .ifNeededInGroupsOfThree),
            "2024-01-15T00:00:00.500Z"
        )
    }

    func testRFC3339StringTakesOtherPolicies() throws {
        let ts = try Timestamp(seconds: 1_705_276_800, nanoseconds: 500_000_000)
        XCTAssertEqual(ts.rfc3339String(fractional: .ifNeeded), "2024-01-15T00:00:00.5Z")
        XCTAssertEqual(ts.rfc3339String(fractional: .never), "2024-01-15T00:00:00Z")
        XCTAssertEqual(
            ts.rfc3339String(fractional: .always(digits: 9)),
            "2024-01-15T00:00:00.500000000Z"
        )
    }

    func testGroupsOfThreePolicy() {
        let base = DateTimeOffset.Components(
            year: 2024, month: 1, day: 15, hour: 0, minute: 0, second: 0
        )
        let cases: [(Int, String)] = [
            (0, ""),
            (100_000_000, ".100"),
            (123_000_000, ".123"),
            (123_400_000, ".123400"),
            (123_456_000, ".123456"),
            (123_456_700, ".123456700"),
            (1, ".000000001"),
        ]
        for (nanos, fraction) in cases {
            var c = base
            c.nanosecond = nanos
            XCTAssertEqual(
                RFC3339Parser.formatDateTime(c, fractional: .ifNeededInGroupsOfThree),
                "2024-01-15T00:00:00\(fraction)Z",
                "nanos \(nanos)"
            )
        }
    }
}
