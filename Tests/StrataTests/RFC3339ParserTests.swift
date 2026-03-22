import XCTest
import Strata

// Disambiguate Strata.Date from Foundation.Date in tests
typealias StrataDate = Strata.Date

// MARK: - DateTime Tests

final class DateTimeTests: XCTestCase {

    // MARK: - Parsing

    func testBasicDateTimeUTC() throws {
        let dt = try DateTime("2024-01-15T08:30:00Z")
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
        let dt = try DateTime("2024-01-15T08:30:00z")
        XCTAssertEqual(dt.offsetSeconds, 0)
    }

    func testLowercaseT() throws {
        let dt = try DateTime("2024-01-15t08:30:00Z")
        XCTAssertEqual(dt.hour, 8)
    }

    func testPositiveOffset() throws {
        let dt = try DateTime("2024-06-15T14:30:00+05:30")
        XCTAssertEqual(dt.offsetSeconds, 5 * 3600 + 30 * 60)
    }

    func testNegativeOffset() throws {
        let dt = try DateTime("2024-12-31T23:59:59-08:00")
        XCTAssertEqual(dt.hour, 23)
        XCTAssertEqual(dt.offsetSeconds, -8 * 3600)
    }

    func testZeroPositiveOffset() throws {
        let dt = try DateTime("2024-01-01T00:00:00+00:00")
        XCTAssertEqual(dt.offsetSeconds, 0)
    }

    func testZeroNegativeOffset() throws {
        let dt = try DateTime("2024-01-01T00:00:00-00:00")
        XCTAssertEqual(dt.offsetSeconds, 0)
    }

    func testMaxPositiveOffset() throws {
        let dt = try DateTime("2024-01-15T08:30:00+23:59")
        XCTAssertEqual(dt.offsetSeconds, 23 * 3600 + 59 * 60)
    }

    func testMaxNegativeOffset() throws {
        let dt = try DateTime("2024-01-15T08:30:00-23:59")
        XCTAssertEqual(dt.offsetSeconds, -(23 * 3600 + 59 * 60))
    }

    // MARK: - Fractional Seconds (1-9+ digits)

    func testFractional1Digit() throws {
        XCTAssertEqual(try DateTime("2024-01-15T08:30:00.1Z").nanosecond, 100_000_000)
    }

    func testFractional2Digits() throws {
        XCTAssertEqual(try DateTime("2024-01-15T08:30:00.12Z").nanosecond, 120_000_000)
    }

    func testFractional3Digits() throws {
        XCTAssertEqual(try DateTime("2024-01-15T08:30:00.123Z").nanosecond, 123_000_000)
    }

    func testFractional4Digits() throws {
        XCTAssertEqual(try DateTime("2024-01-15T08:30:00.1234Z").nanosecond, 123_400_000)
    }

    func testFractional5Digits() throws {
        XCTAssertEqual(try DateTime("2024-01-15T08:30:00.12345Z").nanosecond, 123_450_000)
    }

    func testFractional6Digits() throws {
        XCTAssertEqual(try DateTime("2024-01-15T08:30:00.123456Z").nanosecond, 123_456_000)
    }

    func testFractional7Digits() throws {
        XCTAssertEqual(try DateTime("2024-01-15T08:30:00.1234567Z").nanosecond, 123_456_700)
    }

    func testFractional8Digits() throws {
        XCTAssertEqual(try DateTime("2024-01-15T08:30:00.12345678Z").nanosecond, 123_456_780)
    }

    func testFractional9Digits() throws {
        XCTAssertEqual(try DateTime("2024-01-15T08:30:00.123456789Z").nanosecond, 123_456_789)
    }

    func testFractionalMoreThan9Digits() throws {
        XCTAssertEqual(try DateTime("2024-01-15T08:30:00.123456789012Z").nanosecond, 123_456_789)
    }

    func testFractionalAllZeros() throws {
        XCTAssertEqual(try DateTime("2024-01-15T08:30:00.000Z").nanosecond, 0)
    }

    func testFractionalLeadingZeros() throws {
        XCTAssertEqual(try DateTime("2024-01-15T08:30:00.001Z").nanosecond, 1_000_000)
    }

    func testFractionalTrailingZeros() throws {
        XCTAssertEqual(try DateTime("2024-01-15T08:30:00.100Z").nanosecond, 100_000_000)
    }

    func testFractionalWithOffset() throws {
        let dt = try DateTime("2024-01-15T08:30:00.5+05:30")
        XCTAssertEqual(dt.nanosecond, 500_000_000)
        XCTAssertEqual(dt.offsetSeconds, 5 * 3600 + 30 * 60)
    }

    // MARK: - Leap Second

    func testLeapSecond() throws {
        XCTAssertEqual(try DateTime("2016-12-31T23:59:60Z").second, 60)
    }

    // MARK: - Foundation Date Conversion

    func testFoundationDate() throws {
        let dt = try DateTime("2024-01-15T00:00:00Z")
        XCTAssertEqual(dt.foundationDate.timeIntervalSince1970, 1705276800, accuracy: 0.001)
    }

    func testFoundationDateWithOffset() throws {
        let dt = try DateTime("2024-01-15T00:00:00+05:30")
        // 2024-01-15T00:00:00+05:30 = 2024-01-14T18:30:00Z
        XCTAssertEqual(dt.foundationDate.timeIntervalSince1970, 1705257000, accuracy: 0.001)
    }

    func testFoundationDateWithNanos() throws {
        let dt = try DateTime("2024-01-15T00:00:00.5Z")
        XCTAssertEqual(dt.foundationDate.timeIntervalSince1970, 1705276800.5, accuracy: 0.000001)
    }

    func testUnixEpoch() throws {
        let dt = try DateTime("1970-01-01T00:00:00Z")
        XCTAssertEqual(dt.foundationDate.timeIntervalSince1970, 0, accuracy: 0.001)
    }

    func testPreEpochDate() throws {
        let dt = try DateTime("1969-12-31T23:59:59Z")
        XCTAssertEqual(dt.foundationDate.timeIntervalSince1970, -1, accuracy: 0.001)
    }

    func testInitFromFoundationDate() {
        let date = Foundation.Date(timeIntervalSince1970: 1718458245.123)
        let dt = DateTime(date)
        XCTAssertEqual(dt.year, 2024)
        XCTAssertEqual(dt.month, 6)
        XCTAssertEqual(dt.day, 15)
        XCTAssertEqual(dt.hour, 13)
        XCTAssertEqual(dt.minute, 30)
        XCTAssertEqual(dt.second, 45)
        XCTAssertEqual(dt.offsetSeconds, 0)
        XCTAssertEqual(Double(dt.nanosecond) / 1_000_000_000, 0.123, accuracy: 0.001)
    }

    func testInitFromFoundationDateEpoch() {
        let dt = DateTime(Foundation.Date(timeIntervalSince1970: 0))
        XCTAssertEqual(dt.year, 1970)
        XCTAssertEqual(dt.month, 1)
        XCTAssertEqual(dt.day, 1)
        XCTAssertEqual(dt.hour, 0)
    }

    // MARK: - Date/Time Decomposition

    func testDatePortion() throws {
        let dt = try DateTime("2024-06-15T14:30:00Z")
        let date = dt.date
        XCTAssertEqual(date.year, 2024)
        XCTAssertEqual(date.month, 6)
        XCTAssertEqual(date.day, 15)
    }

    func testTimePortion() throws {
        let dt = try DateTime("2024-06-15T14:30:45.123Z")
        let time = dt.time
        XCTAssertEqual(time.hour, 14)
        XCTAssertEqual(time.minute, 30)
        XCTAssertEqual(time.second, 45)
        XCTAssertEqual(time.nanosecond, 123_000_000)
    }

    // MARK: - CustomStringConvertible

    func testDescription() throws {
        let dt = try DateTime("2024-01-15T08:30:00Z")
        XCTAssertEqual(dt.description, "2024-01-15T08:30:00Z")
    }

    func testDescriptionWithNanos() throws {
        let dt = try DateTime("2024-01-15T08:30:00.123456789Z")
        XCTAssertEqual(dt.description, "2024-01-15T08:30:00.123456789Z")
    }

    func testDescriptionWithOffset() throws {
        let dt = try DateTime("2024-06-15T14:30:00+05:30")
        XCTAssertEqual(dt.description, "2024-06-15T14:30:00+05:30")
    }

    func testDescriptionTrimsTrailingZeros() throws {
        let dt = try DateTime("2024-01-15T08:30:00.100Z")
        XCTAssertEqual(dt.description, "2024-01-15T08:30:00.1Z")
    }

    // MARK: - Equatable

    func testEqual() throws {
        let a = try DateTime("2024-01-15T08:30:00Z")
        let b = try DateTime("2024-01-15T08:30:00Z")
        XCTAssertEqual(a, b)
    }

    func testNotEqual() throws {
        let a = try DateTime("2024-01-15T08:30:00Z")
        let b = try DateTime("2024-01-15T08:30:01Z")
        XCTAssertNotEqual(a, b)
    }

    // MARK: - Comparable

    func testSortable() throws {
        let c = try DateTime("2024-06-15T12:00:00Z")
        let a = try DateTime("2024-01-01T00:00:00Z")
        let b = try DateTime("2024-03-15T08:00:00Z")
        let sorted = [c, a, b].sorted()
        XCTAssertEqual(sorted, [a, b, c])
    }

    func testComparableAcrossOffsets() throws {
        // Same instant: 14:30 +05:30 == 09:00 UTC
        let india = try DateTime("2024-01-15T14:30:00+05:30")
        let utc = try DateTime("2024-01-15T09:00:00Z")
        // They represent the same instant so neither is less
        XCTAssertFalse(india < utc)
        XCTAssertFalse(utc < india)
    }

    // MARK: - Hashable

    func testHashable() throws {
        let a = try DateTime("2024-01-15T08:30:00Z")
        let b = try DateTime("2024-01-15T08:30:00Z")
        var set = Set<DateTime>()
        set.insert(a)
        set.insert(b)
        XCTAssertEqual(set.count, 1)
    }

    func testHashableAsKey() throws {
        let dt = try DateTime("2024-01-15T08:30:00Z")
        var dict: [DateTime: String] = [:]
        dict[dt] = "event"
        XCTAssertEqual(dict[dt], "event")
    }

    // MARK: - Codable

    func testCodableRoundTrip() throws {
        let original = try DateTime("2024-01-15T08:30:00.123Z")
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(DateTime.self, from: data)
        XCTAssertEqual(original.components, decoded.components)
    }

    func testCodableInStruct() throws {
        struct Event: Codable, Equatable {
            let name: String
            let created: DateTime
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
            try JSONDecoder().decode(DateTime.self, from: json.data(using: .utf8)!)
        )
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
            let dt = try DateTime(input)
            let reparsed = try DateTime(dt.description)
            XCTAssertEqual(dt, reparsed, "Round-trip failed for: \(input)")
        }
    }

    func testFoundationDateRoundTrip() throws {
        let dt = try DateTime("2024-06-15T14:30:45.123Z")
        let date = dt.foundationDate
        let roundTripped = DateTime(date)
        XCTAssertEqual(
            dt.foundationDate.timeIntervalSince1970,
            roundTripped.foundationDate.timeIntervalSince1970,
            accuracy: 0.000001
        )
    }

    // MARK: - Invalid Inputs

    func testEmptyString() {
        XCTAssertThrowsError(try DateTime(""))
    }

    func testMissingOffset() {
        XCTAssertThrowsError(try DateTime("2024-01-15T08:30:00"))
    }

    func testMissingT() {
        XCTAssertThrowsError(try DateTime("2024-01-15 08:30:00Z"))
    }

    func testTrailingGarbage() {
        XCTAssertThrowsError(try DateTime("2024-01-15T08:30:00Zfoo"))
    }

    func testFractionalDotNoDigits() {
        XCTAssertThrowsError(try DateTime("2024-01-15T08:30:00.Z"))
    }

    // MARK: - Real-World API Timestamps

    func testGitHubAPI() throws {
        let dt = try DateTime("2024-03-15T09:26:53Z")
        XCTAssertEqual(dt.year, 2024)
        XCTAssertEqual(dt.month, 3)
    }

    func testAWSTimestamp() throws {
        XCTAssertEqual(try DateTime("2024-01-15T08:30:00.000Z").nanosecond, 0)
    }

    func testGoogleAPITimestamp() throws {
        XCTAssertEqual(try DateTime("2024-01-15T08:30:00.123456789Z").nanosecond, 123_456_789)
    }

    func testIndiaOffset() throws {
        XCTAssertEqual(try DateTime("2024-01-15T13:30:00+05:30").offsetSeconds, 19800)
    }

    func testNepalOffset() throws {
        XCTAssertEqual(try DateTime("2024-01-15T13:45:00+05:45").offsetSeconds, 20700)
    }

    func testNewfoundlandOffset() throws {
        XCTAssertEqual(try DateTime("2024-01-15T08:00:00-03:30").offsetSeconds, -(3 * 3600 + 30 * 60))
    }
}

// MARK: - Date Tests

final class DateTests: XCTestCase {

    func testParsing() throws {
        let d = try StrataDate("2024-01-15")
        XCTAssertEqual(d.year, 2024)
        XCTAssertEqual(d.month, 1)
        XCTAssertEqual(d.day, 15)
    }

    func testComponentInit() throws {
        let d = try StrataDate(year: 2024, month: 6, day: 15)
        XCTAssertEqual(d.year, 2024)
        XCTAssertEqual(d.month, 6)
        XCTAssertEqual(d.day, 15)
    }

    func testDescription() throws {
        XCTAssertEqual(try StrataDate("2024-01-15").description, "2024-01-15")
    }

    func testDescriptionPadded() throws {
        let d = try StrataDate(year: 5, month: 3, day: 9)
        XCTAssertEqual(d.description, "0005-03-09")
    }

    func testFoundationDate() throws {
        let d = try StrataDate("2024-01-15")
        XCTAssertEqual(d.foundationDate.timeIntervalSince1970, 1705276800, accuracy: 1)
    }

    // MARK: - Comparable

    func testSortable() throws {
        let c = try StrataDate("2024-12-31")
        let a = try StrataDate("2024-01-01")
        let b = try StrataDate("2024-06-15")
        XCTAssertEqual([c, a, b].sorted(), [a, b, c])
    }

    func testLessThan() throws {
        let a = try StrataDate("2024-01-15")
        let b = try StrataDate("2024-01-16")
        XCTAssertTrue(a < b)
    }

    // MARK: - Hashable

    func testHashable() throws {
        let a = try StrataDate("2024-01-15")
        let b = try StrataDate("2024-01-15")
        XCTAssertEqual(Set([a, b]).count, 1)
    }

    // MARK: - Codable

    func testCodableRoundTrip() throws {
        let original = try StrataDate("2024-01-15")
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(StrataDate.self, from: data)
        XCTAssertEqual(original, decoded)
    }

    func testCodableInStruct() throws {
        struct Birthday: Codable, Equatable {
            let name: String
            let date: StrataDate
        }
        let json = #"{"name":"Alice","date":"2024-06-15"}"#
        let b = try JSONDecoder().decode(Birthday.self, from: json.data(using: .utf8)!)
        XCTAssertEqual(b.date.month, 6)
    }

    func testDecodingInvalid() {
        let json = #""not-a-date""#
        XCTAssertThrowsError(
            try JSONDecoder().decode(StrataDate.self, from: json.data(using: .utf8)!)
        )
    }

    // MARK: - String Round-Trip

    func testStringRoundTrip() throws {
        for input in ["2024-01-15", "2000-02-29", "1999-12-31", "0001-01-01"] {
            let d = try StrataDate(input)
            let reparsed = try StrataDate(d.description)
            XCTAssertEqual(d, reparsed, "Round-trip failed for: \(input)")
        }
    }

    // MARK: - Leap Year Validation

    func testLeapDay() throws {
        XCTAssertEqual(try StrataDate("2024-02-29").day, 29)
    }

    func testNonLeapYear() {
        XCTAssertThrowsError(try StrataDate("2023-02-29"))
    }

    func testCenturyNonLeap() {
        XCTAssertThrowsError(try StrataDate("1900-02-29"))
    }

    func test400YearLeap() throws {
        XCTAssertEqual(try StrataDate("2000-02-29").day, 29)
    }

    // MARK: - Calendar Boundaries

    func testApril30() throws {
        XCTAssertEqual(try StrataDate("2024-04-30").day, 30)
    }

    func testApril31() {
        XCTAssertThrowsError(try StrataDate("2024-04-31"))
    }

    func testJune30() throws {
        XCTAssertEqual(try StrataDate("2024-06-30").day, 30)
    }

    func testJune31() {
        XCTAssertThrowsError(try StrataDate("2024-06-31"))
    }

    // MARK: - Invalid Inputs

    func testTooShort() {
        XCTAssertThrowsError(try StrataDate("2024-01"))
    }

    func testInvalidMonth() {
        XCTAssertThrowsError(try StrataDate("2024-13-01"))
    }

    func testInvalidDay() {
        XCTAssertThrowsError(try StrataDate("2024-01-32"))
    }

    func testMonth00() {
        XCTAssertThrowsError(try StrataDate("2024-00-15"))
    }

    func testDay00() {
        XCTAssertThrowsError(try StrataDate("2024-01-00"))
    }

    func testTrailingGarbage() {
        XCTAssertThrowsError(try StrataDate("2024-01-15X"))
    }

    func testLettersInDate() {
        XCTAssertThrowsError(try StrataDate("20ab-01-15"))
    }
}

// MARK: - Time Tests

final class TimeTests: XCTestCase {

    func testParsing() throws {
        let t = try Time("08:30:00Z")
        XCTAssertEqual(t.hour, 8)
        XCTAssertEqual(t.minute, 30)
        XCTAssertEqual(t.second, 0)
        XCTAssertEqual(t.nanosecond, 0)
        XCTAssertEqual(t.offsetSeconds, 0)
    }

    func testComponentInit() throws {
        let t = try Time(hour: 14, minute: 30, second: 0)
        XCTAssertEqual(t.hour, 14)
        XCTAssertEqual(t.minute, 30)
    }

    func testWithFractional() throws {
        let t = try Time("14:30:00.123456Z")
        XCTAssertEqual(t.nanosecond, 123_456_000)
    }

    func testWithOffset() throws {
        let t = try Time("23:59:59+05:30")
        XCTAssertEqual(t.offsetSeconds, 5 * 3600 + 30 * 60)
    }

    func testMidnight() throws {
        let t = try Time("00:00:00Z")
        XCTAssertEqual(t.hour, 0)
        XCTAssertEqual(t.minute, 0)
        XCTAssertEqual(t.second, 0)
    }

    func testLeapSecond() throws {
        XCTAssertEqual(try Time("23:59:60Z").second, 60)
    }

    // MARK: - CustomStringConvertible

    func testDescription() throws {
        XCTAssertEqual(try Time("08:30:00Z").description, "08:30:00Z")
    }

    func testDescriptionWithFractional() throws {
        XCTAssertEqual(try Time("14:30:00.123456Z").description, "14:30:00.123456Z")
    }

    func testDescriptionWithOffset() throws {
        XCTAssertEqual(try Time("23:59:59+05:30").description, "23:59:59+05:30")
    }

    // MARK: - Comparable

    func testSortable() throws {
        let c = try Time("23:59:59Z")
        let a = try Time("00:00:00Z")
        let b = try Time("12:00:00Z")
        XCTAssertEqual([c, a, b].sorted(), [a, b, c])
    }

    func testComparableAcrossOffsets() throws {
        // 12:00:00+05:30 (06:30 UTC) < 08:00:00Z (08:00 UTC)
        let india = try Time("12:00:00+05:30")
        let utc = try Time("08:00:00Z")
        XCTAssertTrue(india < utc)
    }

    // MARK: - Hashable

    func testHashable() throws {
        let a = try Time("08:30:00Z")
        let b = try Time("08:30:00Z")
        XCTAssertEqual(Set([a, b]).count, 1)
    }

    // MARK: - Codable

    func testCodableRoundTrip() throws {
        let original = try Time("14:30:00.123Z")
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(Time.self, from: data)
        XCTAssertEqual(original, decoded)
    }

    func testCodableInStruct() throws {
        struct Schedule: Codable, Equatable {
            let event: String
            let time: Time
        }
        let json = #"{"event":"standup","time":"09:00:00Z"}"#
        let s = try JSONDecoder().decode(Schedule.self, from: json.data(using: .utf8)!)
        XCTAssertEqual(s.time.hour, 9)
    }

    func testDecodingInvalid() {
        let json = #""not-a-time""#
        XCTAssertThrowsError(
            try JSONDecoder().decode(Time.self, from: json.data(using: .utf8)!)
        )
    }

    // MARK: - String Round-Trip

    func testStringRoundTrip() throws {
        for input in ["08:30:00Z", "14:30:00.123456Z", "23:59:59+05:30", "00:00:00-08:00"] {
            let t = try Time(input)
            let reparsed = try Time(t.description)
            XCTAssertEqual(t, reparsed, "Round-trip failed for: \(input)")
        }
    }

    // MARK: - Invalid Inputs

    func testMissingOffset() {
        XCTAssertThrowsError(try Time("08:30:00"))
    }

    func testInvalidHour() {
        XCTAssertThrowsError(try Time("25:00:00Z"))
    }

    func testInvalidMinute() {
        XCTAssertThrowsError(try Time("08:60:00Z"))
    }

    func testInvalidSecond() {
        XCTAssertThrowsError(try Time("08:30:61Z"))
    }
}
