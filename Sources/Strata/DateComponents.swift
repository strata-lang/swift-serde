/// Parsed components of an RFC 3339 full-date (`YYYY-MM-DD`).
public struct DateComponents: Sendable, Hashable {
    public var year: Int
    public var month: Int
    public var day: Int
}

extension DateComponents: Comparable {
    public static func < (lhs: DateComponents, rhs: DateComponents) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }
}
