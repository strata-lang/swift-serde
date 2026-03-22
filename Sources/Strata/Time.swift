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
    public let components: TimeComponents

    public var hour: Int { components.hour }
    public var minute: Int { components.minute }
    public var second: Int { components.second }
    public var nanosecond: Int { components.nanosecond }
    public var offsetSeconds: Int { components.offsetSeconds }

    /// Creates an `Time` by parsing an RFC 3339 full-time string.
    public init(_ string: String) throws {
        self.components = try RFC3339Parser.parseTimeOnly(string)
    }

    /// Creates an `Time` from individual components.
    public init(
        hour: Int, minute: Int, second: Int,
        nanosecond: Int = 0, offsetSeconds: Int = 0
    ) throws {
        let c = TimeComponents(
            hour: hour, minute: minute, second: second,
            nanosecond: nanosecond, offsetSeconds: offsetSeconds
        )
        try RFC3339Validator.validateTimeComponents(c)
        self.components = c
    }

    /// Creates an `Time` from pre-validated components.
    internal init(validated components: TimeComponents) {
        self.components = components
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
        let string = try decoder.singleValueContainer().decode(String.self)
        do {
            self.components = try RFC3339Parser.parseTimeOnly(string)
        } catch {
            throw DecodingError.dataCorruptedError(
                in: try decoder.singleValueContainer(),
                debugDescription: "Invalid RFC 3339 time: \(string)"
            )
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(description)
    }
}
