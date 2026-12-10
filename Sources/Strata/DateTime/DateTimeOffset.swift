import Foundation

/// An RFC 3339 date-time (`YYYY-MM-DDTHH:MM:SS[.frac](Z|±HH:MM)`).
///
/// Preserves the original parsed components (including timezone offset) while also
/// providing conversion to Foundation `Date` for interoperability.
///
/// ```swift
/// let dt = try DateTimeOffset("2024-01-15T14:30:00+05:30")
/// dt.year           // 2024
/// dt.offsetSeconds  // 19800
/// dt.foundationDate // Date at 2024-01-15T09:00:00Z
/// print(dt)         // "2024-01-15T14:30:00+05:30"
/// ```
public struct DateTimeOffset: Sendable {
    public let components: Components

    public var year: Int { components.year }
    public var month: Int { components.month }
    public var day: Int { components.day }
    public var hour: Int { components.hour }
    public var minute: Int { components.minute }
    public var second: Int { components.second }
    public var nanosecond: Int { components.nanosecond }
    public var offsetSeconds: Int { components.offsetSeconds }

    /// Creates a `DateTimeOffset` by parsing an RFC 3339 date-time string.
    ///
    /// - Parameter leapSecond: Whether second 60 is accepted. The default,
    ///   ``LeapSecondPolicy/reject``, refuses it.
    public init(_ string: String, leapSecond: LeapSecondPolicy = .reject) throws {
        self.components = try RFC3339Parser.parseDateTime(string, leapSecond: leapSecond)
    }

    /// Creates a `DateTimeOffset` in UTC from a Foundation `Date`, rounded to
    /// the nearest nanosecond.
    ///
    /// - Throws: ``DateTimeParseError`` if the date is NaN or infinite, or
    ///   falls outside years 0000–9999 in UTC, which RFC 3339 cannot write.
    public init(_ date: Foundation.Date) throws {
        let ts = try Timestamp(date)
        try RFC3339Validator.validateTimestamp(ts)
        self.components = RFC3339Parser.timestampToComponents(ts)
    }

    /// Creates a `DateTimeOffset` from individual components.
    ///
    /// - Parameter leapSecond: Whether `second` may be 60. The default,
    ///   ``LeapSecondPolicy/reject``, refuses it.
    public init(
        year: Int, month: Int, day: Int,
        hour: Int, minute: Int, second: Int,
        nanosecond: Int = 0, offsetSeconds: Int = 0,
        leapSecond: LeapSecondPolicy = .reject
    ) throws {
        let c = Components(
            year: year, month: month, day: day,
            hour: hour, minute: minute, second: second,
            nanosecond: nanosecond, offsetSeconds: offsetSeconds
        )
        try RFC3339Validator.validateDateTime(c, leapSecond: leapSecond)
        self.components = c
    }

    /// Creates a `DateTimeOffset` from pre-validated components.
    internal init(validated components: Components) {
        self.components = components
    }

    /// The UTC timestamp with full nanosecond precision.
    public var timestamp: Timestamp {
        components.validatedTimestamp
    }

    /// Returns the equivalent Foundation `Date`.
    public var foundationDate: Foundation.Date {
        timestamp.foundationDate
    }

    /// The date portion as a `GregorianDate`.
    public var date: GregorianDate {
        GregorianDate(validated: GregorianDate.Components(
            year: year, month: month, day: day
        ))
    }

    /// The time-of-day portion, as read on the clock at this value's offset.
    ///
    /// Second 60 (a leap second) is clamped to 59, because ``Time`` has none.
    public var time: Time {
        Time(validated: Time.Components(
            hour: hour, minute: minute, second: min(second, 59),
            nanosecond: nanosecond
        ))
    }

    /// The date and time of day without the offset, as read on the clock at
    /// this value's offset.
    ///
    /// Second 60 (a leap second) is clamped to 59, because ``DateTime`` has none.
    public var dateTime: DateTime {
        DateTime(validated: DateTime.Components(
            year: year, month: month, day: day,
            hour: hour, minute: minute, second: min(second, 59),
            nanosecond: nanosecond
        ))
    }

    /// Returns `true` if both values represent the same instant in time,
    /// regardless of their UTC offsets.
    ///
    /// Unlike `==`, which requires all components (including offset) to match,
    /// this method compares only the UTC-normalized timestamps.
    ///
    /// ```swift
    /// let india = try DateTimeOffset("2024-01-15T14:30:00+05:30")
    /// let utc   = try DateTimeOffset("2024-01-15T09:00:00Z")
    /// india == utc                // false (different components)
    /// india.isSameInstant(as: utc) // true  (same point in time)
    /// ```
    public func isSameInstant(as other: DateTimeOffset) -> Bool {
        timestamp == other.timestamp
    }
}

// MARK: - Protocol Conformances

extension DateTimeOffset: Hashable {
    public static func == (lhs: DateTimeOffset, rhs: DateTimeOffset) -> Bool {
        lhs.components == rhs.components
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(components)
    }
}

extension DateTimeOffset: Comparable {
    public static func < (lhs: DateTimeOffset, rhs: DateTimeOffset) -> Bool {
        lhs.components < rhs.components
    }
}

extension DateTimeOffset: CustomStringConvertible {
    public var description: String {
        RFC3339Parser.formatDateTime(components)
    }
}

extension DateTimeOffset: Codable {
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let string = try container.decode(String.self)
        do {
            self.components = try RFC3339Parser.parseDateTime(
                string, leapSecond: LeapSecondPolicy.from(decoder)
            )
        } catch {
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Invalid RFC 3339 date-time: \(string)"
            )
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(description)
    }
}
