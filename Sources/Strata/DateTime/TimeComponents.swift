/// Parsed components of an RFC 3339 full-time (`HH:MM:SS[.frac](Z|±HH:MM)`).
extension Time {
    public struct Components: Sendable, Hashable {
        public var hour: Int
        public var minute: Int
        public var second: Int
        public var nanosecond: Int
        public var offsetSeconds: Int

        public init(
            hour: Int, minute: Int, second: Int,
            nanosecond: Int = 0, offsetSeconds: Int = 0
        ) {
            self.hour = hour
            self.minute = minute
            self.second = second
            self.nanosecond = nanosecond
            self.offsetSeconds = offsetSeconds
        }

        /// UTC-normalized timestamp anchored at epoch, for exact comparison.
        ///
        /// Leap seconds (`second == 60`) are mapped to second 59 plus one,
        /// consistent with POSIX epoch arithmetic. See ``DateTimeOffset/Components/timestamp``.
        internal var utcTimestamp: Timestamp {
            let sec = second == 60 ? 59 : second
            var epochSeconds = Int64(hour) * 3600
                + Int64(minute) * 60
                + Int64(sec)
                - Int64(offsetSeconds)
            if second == 60 { epochSeconds += 1 }
            return Timestamp(seconds: epochSeconds, nanoseconds: UInt32(nanosecond))
        }
    }
}

extension Time.Components: Comparable {
    public static func < (lhs: Time.Components, rhs: Time.Components) -> Bool {
        (lhs.utcTimestamp, lhs.offsetSeconds) < (rhs.utcTimestamp, rhs.offsetSeconds)
    }
}
