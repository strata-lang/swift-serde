import Foundation

/// A point in time represented as seconds and nanoseconds since the Unix epoch (1970-01-01T00:00:00Z).
///
/// In JSON a `Timestamp` is an RFC 3339 date-time string. Decoding accepts any
/// UTC offset and keeps only the instant, so `"2024-06-15T08:00:00+02:00"` and
/// `"2024-06-15T06:00:00Z"` decode to equal values. Encoding always writes UTC
/// with `Z` and 0, 3, 6, or 9 fractional digits, the fewest that hold the
/// value exactly, as ProtoJSON writes `google.protobuf.Timestamp`. Every
/// instant therefore has one encoding, so encoded timestamps compare as text.
/// Use ``DateTimeOffset`` when the offset is part of the value.
///
/// Modeled after Protocol Buffers' `google.protobuf.Timestamp`:
/// - `seconds`: Signed seconds since epoch. Covers the full range of representable dates.
/// - `nanoseconds`: Non-negative sub-second precision, always in `0..<1_000_000_000`.
///
/// This representation avoids the precision loss inherent in `Double`-based timestamps
/// (which offer only ~microsecond precision at current epoch values) and provides exact
/// integer comparison for `Comparable`.
///
/// ```swift
/// let ts = try Timestamp(seconds: 1_705_276_800, nanoseconds: 123_456_789)
/// ts.timeIntervalSince1970  // 1705276800.123456789 (Double, some precision loss)
/// ts.foundationDate         // Foundation Date equivalent
/// print(ts)                 // "2024-01-15T00:00:00.123456789Z"
///
/// let parsed = try Timestamp("2024-06-15T08:00:00.1+02:00")
/// print(parsed)             // "2024-06-15T06:00:00.100Z"
/// ```
public struct Timestamp: Sendable, Hashable {
    /// Signed seconds since the Unix epoch (1970-01-01T00:00:00Z).
    public let seconds: Int64

    /// Sub-second precision in nanoseconds. Always in `0..<1_000_000_000`.
    public let nanoseconds: UInt32

    /// Creates a timestamp from seconds and nanoseconds since the epoch.
    ///
    /// Whole seconds in `nanoseconds` carry into `seconds`, so
    /// `Timestamp(seconds: 1, nanoseconds: 1_500_000_000)` equals
    /// `Timestamp(seconds: 2, nanoseconds: 500_000_000)`.
    ///
    /// - Throws: ``DateTimeParseError/outOfRange(_:)`` if the carry pushes
    ///   `seconds` past `Int64.max`.
    public init(seconds: Int64, nanoseconds: UInt32) throws {
        let (total, overflow) = seconds.addingReportingOverflow(Int64(nanoseconds / 1_000_000_000))
        guard !overflow else {
            throw DateTimeParseError.outOfRange(
                "Timestamp seconds \(seconds) plus \(nanoseconds) nanoseconds exceeds Int64.max"
            )
        }
        self.seconds = total
        self.nanoseconds = nanoseconds % 1_000_000_000
    }

    /// Creates a timestamp from parts the caller has already normalized:
    /// `nanoseconds` must be below one billion.
    internal init(normalizedSeconds seconds: Int64, nanoseconds: UInt32) {
        self.seconds = seconds
        self.nanoseconds = nanoseconds
    }

    /// Creates a timestamp by parsing an RFC 3339 date-time string.
    ///
    /// The string may have any offset within ±18:00. The offset is applied and then discarded. Second 60 (a leap second) is
    /// rejected unless `leapSecond` is ``LeapSecondPolicy/accept``; then it
    /// maps to second 0 of the next minute, as in ``DateTimeOffset/timestamp``.
    /// Like ``DateTimeOffset``, this follows RFC 3339's grammar, which allows
    /// `:60` in any minute; it doesn't check the published leap-second table.
    ///
    /// - Throws: ``DateTimeParseError`` if the string is not an RFC 3339
    ///   date-time, or if the instant falls outside years 0000–9999 in UTC.
    public init(_ string: String, leapSecond: LeapSecondPolicy = .reject) throws {
        let ts = try RFC3339Parser.parseDateTime(string, leapSecond: leapSecond).timestamp
        try RFC3339Validator.validateTimestamp(ts)
        self = ts
    }

    /// Creates a timestamp from a Foundation `Date`, rounded to the nearest
    /// nanosecond.
    ///
    /// - Throws: ``DateTimeParseError/outOfRange(_:)`` if the date is NaN,
    ///   infinite, or more than `Int64.max` seconds from the epoch.
    public init(_ date: Foundation.Date) throws {
        let ti = date.timeIntervalSince1970
        // -2^63 and 2^63 are exact Doubles. Every finite Double in
        // [-2^63, 2^63) floors to a value Int64 can hold; NaN fails both tests.
        guard ti >= -9_223_372_036_854_775_808.0, ti < 9_223_372_036_854_775_808.0 else {
            throw DateTimeParseError.outOfRange(
                "Date with timeIntervalSince1970 \(ti) is outside the range Timestamp can hold"
            )
        }
        let sec = Int64(ti.rounded(.down))
        // sec is floor(ti), so (ti - sec) is in [0, 1) — nanos is non-negative.
        // Guard against rounding to exactly 1_000_000_000.
        let nanos = UInt32(((ti - Double(sec)) * 1_000_000_000).rounded())
        if nanos >= 1_000_000_000 {
            // sec < 2^63 - 1, because the largest Double below 2^63 is 2^63 - 1024.
            self.seconds = sec + 1
            self.nanoseconds = nanos - 1_000_000_000
        } else {
            self.seconds = sec
            self.nanoseconds = nanos
        }
    }

    /// The timestamp as a `Double` (seconds since epoch). Some precision loss is possible.
    public var timeIntervalSince1970: Double {
        Double(seconds) + Double(nanoseconds) / 1_000_000_000.0
    }

    /// The equivalent Foundation `Date`.
    public var foundationDate: Foundation.Date {
        Foundation.Date(timeIntervalSince1970: timeIntervalSince1970)
    }
}

extension Timestamp: Comparable {
    public static func < (lhs: Timestamp, rhs: Timestamp) -> Bool {
        (lhs.seconds, lhs.nanoseconds) < (rhs.seconds, rhs.nanoseconds)
    }
}

extension Timestamp {
    /// The earliest instant RFC 3339 can write: `0000-01-01T00:00:00Z`.
    public static let rfc3339Min = Timestamp(normalizedSeconds: -62_167_219_200, nanoseconds: 0)

    /// The latest instant RFC 3339 can write: `9999-12-31T23:59:59.999999999Z`.
    public static let rfc3339Max = Timestamp(normalizedSeconds: 253_402_300_799, nanoseconds: 999_999_999)

    /// The RFC 3339 form in UTC, with `Z`.
    ///
    /// - Parameter fractional: How many fractional digits to write. The
    ///   default, ``FractionalSecondsPolicy/ifNeededInGroupsOfThree``, is the
    ///   ProtoJSON rule that encoding and ``description`` use: `.5` is written
    ///   `.500`. Pass ``FractionalSecondsPolicy/ifNeeded`` for only the digits
    ///   the value needs (`.5`), as ``DateTimeOffset`` writes them.
    /// - Returns: `nil` when the instant falls outside years 0000–9999, which
    ///   RFC 3339 cannot write.
    public func rfc3339String(
        fractional: FractionalSecondsPolicy = .ifNeededInGroupsOfThree
    ) -> String? {
        guard (Timestamp.rfc3339Min...Timestamp.rfc3339Max).contains(self) else { return nil }
        return RFC3339Parser.formatDateTime(
            RFC3339Parser.timestampToComponents(self),
            fractional: fractional
        )
    }
}

extension Timestamp: CustomStringConvertible {
    /// The RFC 3339 form in UTC, or `Timestamp(seconds:nanoseconds:)` for an
    /// instant outside years 0000–9999.
    public var description: String {
        rfc3339String() ?? "Timestamp(seconds: \(seconds), nanoseconds: \(nanoseconds))"
    }
}

extension Timestamp: Codable {
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let string = try container.decode(String.self)
        do {
            self = try Timestamp(string, leapSecond: LeapSecondPolicy.from(decoder))
        } catch {
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Invalid RFC 3339 timestamp: \(string)"
            )
        }
    }

    public func encode(to encoder: Encoder) throws {
        guard let string = rfc3339String() else {
            throw EncodingError.invalidValue(
                self,
                EncodingError.Context(
                    codingPath: encoder.codingPath,
                    debugDescription: "\(description) is outside RFC 3339's years 0000–9999"
                )
            )
        }
        var container = encoder.singleValueContainer()
        try container.encode(string)
    }
}
