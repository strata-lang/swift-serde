/// Parsed components of an RFC 3339 full-date (`YYYY-MM-DD`).
extension GregorianDate {
    public struct Components: Sendable, Hashable {
        public var year: Int
        public var month: Int
        public var day: Int

        public init(year: Int, month: Int, day: Int) {
            self.year = year
            self.month = month
            self.day = day
        }
    }
}

extension GregorianDate.Components: Comparable {
    public static func < (lhs: GregorianDate.Components, rhs: GregorianDate.Components) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }
}
