/// Parsed components of a date and time of day (`YYYY-MM-DDTHH:MM:SS[.frac]`),
/// with no offset.
extension DateTime {
    public struct Components: Sendable, Hashable {
        public var year: Int
        public var month: Int
        public var day: Int
        public var hour: Int
        public var minute: Int
        public var second: Int
        public var nanosecond: Int

        public init(
            year: Int, month: Int, day: Int,
            hour: Int, minute: Int, second: Int,
            nanosecond: Int = 0
        ) {
            self.year = year
            self.month = month
            self.day = day
            self.hour = hour
            self.minute = minute
            self.second = second
            self.nanosecond = nanosecond
        }
    }
}

extension DateTime.Components: Comparable {
    public static func < (lhs: DateTime.Components, rhs: DateTime.Components) -> Bool {
        let l = (lhs.year, lhs.month, lhs.day, lhs.hour, lhs.minute, lhs.second)
        let r = (rhs.year, rhs.month, rhs.day, rhs.hour, rhs.minute, rhs.second)
        return l != r ? l < r : lhs.nanosecond < rhs.nanosecond
    }
}
