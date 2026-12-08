import Foundation

/// A date and time of day with no offset or zone (`YYYY-MM-DDTHH:MM:SS[.frac]`),
/// to nanoseconds.
///
/// A `DateTime` is a wall-clock reading in a place the value doesn't name, such
/// as an appointment at 09:00 on 14 March 2027 in Lisbon: if the zone's rules
/// change, the appointment stays at 09:00. It isn't an instant; pair it with a
/// zone to get one, or use ``DateTimeOffset`` or ``Timestamp``.
///
/// The string form is RFC 3339's date-time without the zone designator. A
/// trailing `Z` or offset is rejected, so a ``DateTimeOffset`` can't be read as
/// a `DateTime` by accident. Second 60 is rejected, as in ``Time``.
///
/// ```swift
/// let dt = try DateTime("2027-03-14T09:00:00")
/// dt.date  // GregorianDate 2027-03-14
/// dt.time  // Time 09:00:00
/// print(dt) // "2027-03-14T09:00:00"
/// ```
public struct DateTime: Sendable {
    public let components: Components

    public var year: Int { components.year }
    public var month: Int { components.month }
    public var day: Int { components.day }
    public var hour: Int { components.hour }
    public var minute: Int { components.minute }
    public var second: Int { components.second }
    public var nanosecond: Int { components.nanosecond }

    /// Creates a `DateTime` by parsing `YYYY-MM-DDTHH:MM:SS[.frac]`.
    ///
    /// - Throws: ``DateTimeParseError`` if the string is malformed, carries an
    ///   offset, or names an out-of-range field (including second 60).
    public init(_ string: String) throws {
        self.components = try RFC3339Parser.parseOffsetFreeDateTime(string)
    }

    /// Creates a `DateTime` from individual components.
    public init(
        year: Int, month: Int, day: Int,
        hour: Int, minute: Int, second: Int,
        nanosecond: Int = 0
    ) throws {
        let c = Components(
            year: year, month: month, day: day,
            hour: hour, minute: minute, second: second,
            nanosecond: nanosecond
        )
        try RFC3339Validator.validateDateTimeComponents(c)
        self.components = c
    }

    /// Creates a `DateTime` from a date and a time of day.
    public init(date: GregorianDate, time: Time) {
        self.components = Components(
            year: date.year, month: date.month, day: date.day,
            hour: time.hour, minute: time.minute, second: time.second,
            nanosecond: time.nanosecond
        )
    }

    /// Creates a `DateTime` from pre-validated components.
    internal init(validated components: Components) {
        self.components = components
    }

    /// The date portion.
    public var date: GregorianDate {
        GregorianDate(validated: GregorianDate.Components(year: year, month: month, day: day))
    }

    /// The time-of-day portion.
    public var time: Time {
        Time(validated: Time.Components(
            hour: hour, minute: minute, second: second, nanosecond: nanosecond
        ))
    }

    /// This reading with a UTC offset attached.
    ///
    /// - Throws: ``DateTimeParseError`` if the offset is not a whole number of
    ///   minutes within ±23:59.
    public func withOffset(seconds offsetSeconds: Int) throws -> DateTimeOffset {
        try DateTimeOffset(
            year: year, month: month, day: day,
            hour: hour, minute: minute, second: second,
            nanosecond: nanosecond, offsetSeconds: offsetSeconds
        )
    }
}

// MARK: - Protocol Conformances

extension DateTime: Hashable {
    public static func == (lhs: DateTime, rhs: DateTime) -> Bool {
        lhs.components == rhs.components
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(components)
    }
}

extension DateTime: Comparable {
    public static func < (lhs: DateTime, rhs: DateTime) -> Bool {
        lhs.components < rhs.components
    }
}

extension DateTime: CustomStringConvertible {
    public var description: String {
        RFC3339Parser.formatOffsetFreeDateTime(components)
    }
}

extension DateTime: Codable {
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let string = try container.decode(String.self)
        do {
            self.components = try RFC3339Parser.parseOffsetFreeDateTime(string)
        } catch {
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Invalid date-time without offset: \(string)"
            )
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(description)
    }
}
