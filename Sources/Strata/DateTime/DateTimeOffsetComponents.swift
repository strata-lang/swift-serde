import Foundation

/// Parsed components of an RFC 3339 date-time.
extension DateTimeOffset {
    public struct Components: Sendable, Hashable {
        public var year: Int
        public var month: Int
        public var day: Int
        public var hour: Int
        public var minute: Int
        public var second: Int
        public var nanosecond: Int
        public var offsetSeconds: Int

        public init(
            year: Int, month: Int, day: Int,
            hour: Int, minute: Int, second: Int,
            nanosecond: Int = 0, offsetSeconds: Int = 0
        ) {
            self.year = year
            self.month = month
            self.day = day
            self.hour = hour
            self.minute = minute
            self.second = second
            self.nanosecond = nanosecond
            self.offsetSeconds = offsetSeconds
        }

        /// The UTC timestamp for these components, with full nanosecond precision.
        ///
        /// Leap seconds (`second == 60`) are handled by mapping to the last second
        /// of the current minute (59) and then adding one second to the epoch value.
        /// This is consistent with POSIX and most datetime libraries, which do not
        /// model leap seconds in their epoch arithmetic. The resulting timestamp
        /// will coincide with second 0 of the next minute in UTC.
        public var timestamp: Timestamp {
            // Civil-date-to-days algorithm
            var y = year
            var m = month
            if m <= 2 { y -= 1; m += 9 } else { m -= 3 }
            let era = (y >= 0 ? y : y - 399) / 400
            let yoe = y - era * 400
            let doy = (153 * m + 2) / 5 + day - 1
            let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
            let days = era * 146097 + doe - 719468

            let sec = second == 60 ? 59 : second
            var epochSeconds = Int64(days) * 86400
                + Int64(hour) * 3600
                + Int64(minute) * 60
                + Int64(sec)
                - Int64(offsetSeconds)
            if second == 60 { epochSeconds += 1 }

            return Timestamp(seconds: epochSeconds, nanoseconds: UInt32(nanosecond))
        }

        /// The equivalent Foundation `Date`.
        public var foundationDate: Foundation.Date {
            timestamp.foundationDate
        }
    }
}

extension DateTimeOffset.Components: Comparable {
    public static func < (lhs: DateTimeOffset.Components, rhs: DateTimeOffset.Components) -> Bool {
        (lhs.timestamp, lhs.offsetSeconds) < (rhs.timestamp, rhs.offsetSeconds)
    }
}
