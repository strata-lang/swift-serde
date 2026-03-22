import Foundation

/// An RFC 3339 date-time (`YYYY-MM-DDTHH:MM:SS[.frac](Z|±HH:MM)`).
///
/// Preserves the original parsed components (including timezone offset) while also
/// providing conversion to Foundation `Date` for interoperability.
///
/// ```swift
/// let dt = try DateTime("2024-01-15T14:30:00+05:30")
/// dt.year           // 2024
/// dt.offsetSeconds  // 19800
/// dt.foundationDate // Date at 2024-01-15T09:00:00Z
/// print(dt)         // "2024-01-15T14:30:00+05:30"
/// ```
public struct DateTime: Sendable {
    public let components: DateTimeComponents

    public var year: Int { components.year }
    public var month: Int { components.month }
    public var day: Int { components.day }
    public var hour: Int { components.hour }
    public var minute: Int { components.minute }
    public var second: Int { components.second }
    public var nanosecond: Int { components.nanosecond }
    public var offsetSeconds: Int { components.offsetSeconds }

    /// Creates an `DateTime` by parsing an RFC 3339 date-time string.
    public init(_ string: String) throws {
        self.components = try RFC3339Parser.parseDateTime(string)
    }

    /// Creates an `DateTime` from a Foundation `Date` (represented in UTC).
    public init(_ date: Foundation.Date) {
        self.components = RFC3339Parser.dateToComponents(date)
    }

    /// Creates an `DateTime` from individual components.
    public init(
        year: Int, month: Int, day: Int,
        hour: Int, minute: Int, second: Int,
        nanosecond: Int = 0, offsetSeconds: Int = 0
    ) throws {
        let c = DateTimeComponents(
            year: year, month: month, day: day,
            hour: hour, minute: minute, second: second,
            nanosecond: nanosecond, offsetSeconds: offsetSeconds
        )
        try RFC3339Validator.validateDateTime(c)
        self.components = c
    }

    /// Creates an `DateTime` from pre-validated components.
    internal init(validated components: DateTimeComponents) {
        self.components = components
    }

    /// The UTC timestamp with full nanosecond precision.
    public var timestamp: Timestamp {
        components.timestamp
    }

    /// Returns the equivalent Foundation `Date`.
    public var foundationDate: Foundation.Date {
        components.foundationDate
    }

    /// The date portion as an `Date`.
    public var date: Date {
        Date(validated: DateComponents(
            year: year, month: month, day: day
        ))
    }

    /// The time portion as an `Time`.
    public var time: Time {
        Time(validated: TimeComponents(
            hour: hour, minute: minute, second: second,
            nanosecond: nanosecond, offsetSeconds: offsetSeconds
        ))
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
        RFC3339Parser.formatDateTime(components)
    }
}

extension DateTime: Codable {
    public init(from decoder: Decoder) throws {
        let string = try decoder.singleValueContainer().decode(String.self)
        do {
            self.components = try RFC3339Parser.parseDateTime(string)
        } catch {
            throw DecodingError.dataCorruptedError(
                in: try decoder.singleValueContainer(),
                debugDescription: "Invalid RFC 3339 date-time: \(string)"
            )
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(description)
    }
}
