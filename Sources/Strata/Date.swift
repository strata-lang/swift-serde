import Foundation

/// An RFC 3339 full-date (`YYYY-MM-DD`).
///
/// This is a calendar date with no time or timezone information.
///
/// ```swift
/// let date = try Date("2024-01-15")
/// date.year   // 2024
/// date.month  // 1
/// date.day    // 15
/// print(date) // "2024-01-15"
/// ```
public struct Date: Sendable {
    public let components: DateComponents

    public var year: Int { components.year }
    public var month: Int { components.month }
    public var day: Int { components.day }

    /// Creates an `Date` by parsing an RFC 3339 full-date string.
    public init(_ string: String) throws {
        self.components = try RFC3339Parser.parseDateOnly(string)
    }

    /// Creates an `Date` from individual components.
    public init(year: Int, month: Int, day: Int) throws {
        let c = DateComponents(year: year, month: month, day: day)
        try RFC3339Validator.validateDateComponents(c)
        self.components = c
    }

    /// Creates an `Date` from pre-validated components.
    internal init(validated components: DateComponents) {
        self.components = components
    }

    /// Returns a Foundation `Date` at midnight UTC for this calendar date.
    public var foundationDate: Foundation.Date {
        DateTimeComponents(
            year: year, month: month, day: day,
            hour: 0, minute: 0, second: 0
        ).foundationDate
    }
}

// MARK: - Protocol Conformances

extension Date: Hashable {
    public static func == (lhs: Date, rhs: Date) -> Bool {
        lhs.components == rhs.components
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(components)
    }
}

extension Date: Comparable {
    public static func < (lhs: Date, rhs: Date) -> Bool {
        lhs.components < rhs.components
    }
}

extension Date: CustomStringConvertible {
    public var description: String {
        RFC3339Parser.formatDate(components)
    }
}

extension Date: Codable {
    public init(from decoder: Decoder) throws {
        let string = try decoder.singleValueContainer().decode(String.self)
        do {
            self.components = try RFC3339Parser.parseDateOnly(string)
        } catch {
            throw DecodingError.dataCorruptedError(
                in: try decoder.singleValueContainer(),
                debugDescription: "Invalid RFC 3339 date: \(string)"
            )
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(description)
    }
}
