import Foundation

/// An RFC 3339 full-date (`YYYY-MM-DD`).
///
/// This is a calendar date with no time or timezone information.
///
/// ```swift
/// let date = try GregorianDate("2024-01-15")
/// date.year   // 2024
/// date.month  // 1
/// date.day    // 15
/// print(date) // "2024-01-15"
/// ```
public struct GregorianDate: Sendable {
    public let components: Components

    public var year: Int { components.year }
    public var month: Int { components.month }
    public var day: Int { components.day }

    /// Creates a `GregorianDate` by parsing an RFC 3339 full-date string.
    public init(_ string: String) throws {
        self.components = try RFC3339Parser.parseDateOnly(string)
    }

    /// Creates a `GregorianDate` from individual components.
    public init(year: Int, month: Int, day: Int) throws {
        let c = Components(year: year, month: month, day: day)
        try RFC3339Validator.validateDateComponents(c)
        self.components = c
    }

    /// Creates a `GregorianDate` from pre-validated components.
    internal init(validated components: Components) {
        self.components = components
    }

    /// Returns a Foundation `Date` at midnight UTC for this calendar date.
    public var foundationDate: Foundation.Date {
        DateTimeOffset.Components(
            year: year, month: month, day: day,
            hour: 0, minute: 0, second: 0
        ).validatedTimestamp.foundationDate
    }
}

// MARK: - Protocol Conformances

extension GregorianDate: Hashable {
    public static func == (lhs: GregorianDate, rhs: GregorianDate) -> Bool {
        lhs.components == rhs.components
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(components)
    }
}

extension GregorianDate: Comparable {
    public static func < (lhs: GregorianDate, rhs: GregorianDate) -> Bool {
        lhs.components < rhs.components
    }
}

extension GregorianDate: CustomStringConvertible {
    public var description: String {
        RFC3339Parser.formatDate(components)
    }
}

extension GregorianDate: Codable {
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let string = try container.decode(String.self)
        do {
            self.components = try RFC3339Parser.parseDateOnly(string)
        } catch {
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Invalid RFC 3339 date: \(string)"
            )
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(description)
    }
}
