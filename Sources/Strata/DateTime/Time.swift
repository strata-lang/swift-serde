import Foundation

/// An RFC 3339 full-time (`HH:MM:SS[.frac](Z|±HH:MM)`).
///
/// Represents a time-of-day with optional fractional seconds and a required timezone offset.
///
/// ```swift
/// let time = try Time("14:30:00.123Z")
/// time.hour       // 14
/// time.nanosecond // 123_000_000
/// print(time)     // "14:30:00.123Z"
/// ```
public struct Time: Sendable {
    public let components: Components

    public var hour: Int { components.hour }
    public var minute: Int { components.minute }
    public var second: Int { components.second }
    public var nanosecond: Int { components.nanosecond }
    public var offsetSeconds: Int { components.offsetSeconds }

    /// Creates a `Time` by parsing an RFC 3339 full-time string.
    public init(_ string: String) throws {
        self.components = try RFC3339Parser.parseTimeOnly(string)
    }

    /// Creates a `Time` from individual components.
    public init(
        hour: Int, minute: Int, second: Int,
        nanosecond: Int = 0, offsetSeconds: Int = 0
    ) throws {
        let c = Components(
            hour: hour, minute: minute, second: second,
            nanosecond: nanosecond, offsetSeconds: offsetSeconds
        )
        try RFC3339Validator.validateTimeComponents(c)
        self.components = c
    }

    /// Creates a `Time` from pre-validated components.
    internal init(validated components: Components) {
        self.components = components
    }

    /// Returns `true` if both values represent the same time-of-day in UTC,
    /// regardless of their UTC offsets.
    ///
    /// Unlike `==`, which requires all components (including offset) to match,
    /// this method compares only the UTC-normalized time.
    public func isSameInstant(as other: Time) -> Bool {
        components.utcTimestamp == other.components.utcTimestamp
    }
}

// MARK: - Protocol Conformances

extension Time: Hashable {
    public static func == (lhs: Time, rhs: Time) -> Bool {
        lhs.components == rhs.components
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(components)
    }
}

extension Time: Comparable {
    public static func < (lhs: Time, rhs: Time) -> Bool {
        lhs.components < rhs.components
    }
}

extension Time: CustomStringConvertible {
    public var description: String {
        RFC3339Parser.formatTime(components)
    }
}

extension Time: Codable {
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let string = try container.decode(String.self)
        do {
            self.components = try RFC3339Parser.parseTimeOnly(string)
        } catch {
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Invalid RFC 3339 time: \(string)"
            )
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(description)
    }
}
