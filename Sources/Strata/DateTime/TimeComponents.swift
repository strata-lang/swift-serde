/// Parsed components of a time of day (`HH:MM:SS[.frac]`), with no offset.
extension Time {
    public struct Components: Sendable, Hashable {
        public var hour: Int
        public var minute: Int
        public var second: Int
        public var nanosecond: Int

        public init(hour: Int, minute: Int, second: Int, nanosecond: Int = 0) {
            self.hour = hour
            self.minute = minute
            self.second = second
            self.nanosecond = nanosecond
        }
    }
}

extension Time.Components: Comparable {
    public static func < (lhs: Time.Components, rhs: Time.Components) -> Bool {
        (lhs.hour, lhs.minute, lhs.second, lhs.nanosecond)
            < (rhs.hour, rhs.minute, rhs.second, rhs.nanosecond)
    }
}
