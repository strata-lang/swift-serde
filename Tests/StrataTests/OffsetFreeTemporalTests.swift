import XCTest
@testable import Strata

// MARK: - Time

final class TimeTests: XCTestCase {

    func testParsing() throws {
        let t = try Time("08:30:00")
        XCTAssertEqual(t.hour, 8)
        XCTAssertEqual(t.minute, 30)
        XCTAssertEqual(t.second, 0)
        XCTAssertEqual(t.nanosecond, 0)
    }

    func testFractional() throws {
        XCTAssertEqual(try Time("14:30:00.123456").nanosecond, 123_456_000)
        XCTAssertEqual(try Time("14:30:00.123456789").nanosecond, 123_456_789)
        XCTAssertEqual(try Time("14:30:00.250").nanosecond, 250_000_000)
    }

    func testRangeEnds() throws {
        XCTAssertEqual(try Time("00:00:00"), try Time(hour: 0, minute: 0, second: 0))
        XCTAssertEqual(try Time("23:59:59.999999999").nanosecond, 999_999_999)
    }

    func testRejectsOffsets() {
        for input in ["08:30:00Z", "08:30:00z", "08:30:00+05:30", "08:30:00-08:00"] {
            XCTAssertThrowsError(try Time(input), input) { error in
                guard case DateTimeParseError.offsetNotAllowed = error else {
                    return XCTFail("\(input): expected offsetNotAllowed, got \(error)")
                }
            }
        }
    }

    func testRejectsLeapSecond() {
        XCTAssertThrowsError(try Time("23:59:60"))
        XCTAssertThrowsError(try Time(hour: 23, minute: 59, second: 60))
    }

    func testRejectsInvalidInputs() {
        for input in ["", "25:00:00", "08:60:00", "08:30:61", "8:30:00", "08:30", "08:30:00.", "08:30:00x"] {
            XCTAssertThrowsError(try Time(input), input)
        }
    }

    func testComponentInitValidation() {
        XCTAssertThrowsError(try Time(hour: 24, minute: 0, second: 0))
        XCTAssertThrowsError(try Time(hour: -1, minute: 0, second: 0))
        XCTAssertThrowsError(try Time(hour: 0, minute: 60, second: 0))
        XCTAssertThrowsError(try Time(hour: 0, minute: 0, second: 0, nanosecond: -1))
        XCTAssertThrowsError(try Time(hour: 0, minute: 0, second: 0, nanosecond: 1_000_000_000))
    }

    func testDescription() throws {
        XCTAssertEqual(try Time("08:30:00").description, "08:30:00")
        XCTAssertEqual(try Time("14:30:00.120").description, "14:30:00.12")
        XCTAssertEqual(try Time(hour: 9, minute: 5, second: 7, nanosecond: 1).description, "09:05:07.000000001")
    }

    func testComparableAndHashable() throws {
        let a = try Time("00:00:00")
        let b = try Time("12:00:00")
        let c = try Time("12:00:00.000000001")
        XCTAssertEqual([c, a, b].sorted(), [a, b, c])
        XCTAssertEqual(Set([b, try Time("12:00:00.000")]).count, 1)
    }

    func testCodable() throws {
        struct Shop: Codable, Equatable {
            let opens: Time
        }
        let shop = try JSONDecoder().decode(Shop.self, from: Data(#"{"opens":"09:30:00"}"#.utf8))
        XCTAssertEqual(shop.opens, try Time(hour: 9, minute: 30, second: 0))
        XCTAssertEqual(
            String(decoding: try JSONEncoder().encode(shop), as: UTF8.self),
            #"{"opens":"09:30:00"}"#
        )
        XCTAssertThrowsError(
            try JSONDecoder().decode(Shop.self, from: Data(#"{"opens":"09:30:00Z"}"#.utf8))
        )
    }
}

// MARK: - DateTime (offset-free)

final class DateTimeTests: XCTestCase {

    func testParsing() throws {
        let dt = try DateTime("2027-03-14T09:00:00")
        XCTAssertEqual(dt.year, 2027)
        XCTAssertEqual(dt.month, 3)
        XCTAssertEqual(dt.day, 14)
        XCTAssertEqual(dt.hour, 9)
        XCTAssertEqual(dt.minute, 0)
        XCTAssertEqual(dt.second, 0)
        XCTAssertEqual(dt.nanosecond, 0)
    }

    func testLowercaseT() throws {
        XCTAssertEqual(try DateTime("2027-03-14t09:00:00"), try DateTime("2027-03-14T09:00:00"))
    }

    func testFractional() throws {
        XCTAssertEqual(try DateTime("2027-03-14T09:00:00.123456789").nanosecond, 123_456_789)
    }

    func testRejectsOffsets() {
        for input in [
            "2027-03-14T09:00:00Z", "2027-03-14T09:00:00z",
            "2027-03-14T09:00:00+00:00", "2027-03-14T09:00:00.5-08:00",
        ] {
            XCTAssertThrowsError(try DateTime(input), input) { error in
                guard case DateTimeParseError.offsetNotAllowed = error else {
                    return XCTFail("\(input): expected offsetNotAllowed, got \(error)")
                }
            }
        }
    }

    func testRejectsLeapSecond() {
        XCTAssertThrowsError(try DateTime("2016-12-31T23:59:60"))
        XCTAssertThrowsError(try DateTime(
            year: 2016, month: 12, day: 31, hour: 23, minute: 59, second: 60
        ))
    }

    func testRejectsInvalidInputs() {
        for input in [
            "", "2027-03-14", "2027-03-14 09:00:00", "2027-02-29T09:00:00",
            "2027-13-01T09:00:00", "2027-03-14T24:00:00", "2027-03-14T09:00",
        ] {
            XCTAssertThrowsError(try DateTime(input), input)
        }
    }

    func testLeapDay() throws {
        XCTAssertEqual(try DateTime("2028-02-29T00:00:00").day, 29)
    }

    func testDateAndTimeParts() throws {
        let dt = try DateTime("2027-03-14T09:15:30.5")
        XCTAssertEqual(dt.date, try GregorianDate("2027-03-14"))
        XCTAssertEqual(dt.time, try Time("09:15:30.5"))
        XCTAssertEqual(DateTime(date: dt.date, time: dt.time), dt)
    }

    func testWithOffset() throws {
        let dt = try DateTime("2024-06-15T08:00:00")
        let withOffset = try dt.withOffset(seconds: 2 * 3600)
        XCTAssertEqual(withOffset, try DateTimeOffset("2024-06-15T08:00:00+02:00"))
        XCTAssertEqual(withOffset.dateTime, dt)
        XCTAssertThrowsError(try dt.withOffset(seconds: 30))
        XCTAssertThrowsError(try dt.withOffset(seconds: .min))
        XCTAssertThrowsError(try dt.withOffset(seconds: .max))
    }

    func testDescription() throws {
        XCTAssertEqual(try DateTime("2027-03-14T09:00:00").description, "2027-03-14T09:00:00")
        XCTAssertEqual(try DateTime("2027-03-14t09:00:00.100").description, "2027-03-14T09:00:00.1")
    }

    func testComparableAndHashable() throws {
        let a = try DateTime("2027-03-14T09:00:00")
        let b = try DateTime("2027-03-14T09:00:00.000000001")
        let c = try DateTime("2027-03-15T00:00:00")
        XCTAssertEqual([c, b, a].sorted(), [a, b, c])
        XCTAssertEqual(Set([a, try DateTime("2027-03-14T09:00:00.000")]).count, 1)
    }

    func testCodable() throws {
        struct Appointment: Codable, Equatable {
            let startsAt: DateTime
        }
        let json = #"{"startsAt":"2027-03-14T09:00:00"}"#
        let appointment = try JSONDecoder().decode(Appointment.self, from: Data(json.utf8))
        XCTAssertEqual(appointment.startsAt, try DateTime("2027-03-14T09:00:00"))
        XCTAssertEqual(String(decoding: try JSONEncoder().encode(appointment), as: UTF8.self), json)
        XCTAssertThrowsError(try JSONDecoder().decode(
            Appointment.self, from: Data(#"{"startsAt":"2027-03-14T09:00:00Z"}"#.utf8)
        ))
    }

    func testDateTimeOffsetRejectsMissingOffset() {
        // The converse: a DateTime string is not a DateTimeOffset.
        XCTAssertThrowsError(try DateTimeOffset("2027-03-14T09:00:00"))
    }
}
