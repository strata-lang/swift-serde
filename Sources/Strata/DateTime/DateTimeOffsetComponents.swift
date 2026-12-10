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
        ///
        /// - Throws: ``DateTimeParseError`` if a field is out of range, as
        ///   ``DateTimeOffset/init(year:month:day:hour:minute:second:nanosecond:offsetSeconds:leapSecond:)``
        ///   checks.
        public var timestamp: Timestamp {
            get throws {
                try RFC3339Validator.validateDateTime(self, leapSecond: .accept)
                return validatedTimestamp
            }
        }

        /// The equivalent Foundation `Date`.
        ///
        /// - Throws: ``DateTimeParseError`` if a field is out of range.
        public var foundationDate: Foundation.Date {
            get throws { try timestamp.foundationDate }
        }

        /// The timestamp of components that passed
        /// ``RFC3339Validator/validateDateTime(_:leapSecond:)``.
        internal var validatedTimestamp: Timestamp {
            Timestamp(
                normalizedSeconds: wrappingEpochSeconds,
                nanoseconds: UInt32(truncatingIfNeeded: nanosecond)
            )
        }

        /// Seconds since the epoch, exact for valid components.
        ///
        /// The arithmetic wraps instead of trapping, so components with fields
        /// out of range (which `Comparable` must still order) give some value
        /// rather than a crash. Validated components never come near wrapping:
        /// years 0000–9999 stay within about ±2.6 × 10^11 seconds.
        internal var wrappingEpochSeconds: Int64 {
            // Civil-date-to-days algorithm, in Int64 so 32-bit `Int` can't trap.
            var y = Int64(year)
            var m = Int64(month)
            if m <= 2 { y &-= 1; m &+= 9 } else { m &-= 3 }
            let era = (y >= 0 ? y : y &- 399) / 400
            let yoe = y &- era &* 400
            let doy = (153 &* m &+ 2) / 5 &+ Int64(day) &- 1
            let doe = yoe &* 365 &+ yoe / 4 &- yoe / 100 &+ doy
            let days = era &* 146097 &+ doe &- 719468

            let sec = second == 60 ? 59 : Int64(second)
            var epochSeconds = days &* 86400
                &+ Int64(hour) &* 3600
                &+ Int64(minute) &* 60
                &+ sec
                &- Int64(offsetSeconds)
            if second == 60 { epochSeconds &+= 1 }
            return epochSeconds
        }
    }
}

extension DateTimeOffset.Components: Comparable {
    /// Orders by instant, then by offset, then field by field.
    ///
    /// The field tie-break keeps the order total and consistent with `==`:
    /// a leap second such as `23:59:60Z` has the same instant and offset as
    /// the next `00:00:00Z`, and sorts first. Components with fields out of
    /// range get a consistent order, but not a meaningful one.
    public static func < (lhs: DateTimeOffset.Components, rhs: DateTimeOffset.Components) -> Bool {
        let l = (lhs.wrappingEpochSeconds, lhs.nanosecond, lhs.offsetSeconds)
        let r = (rhs.wrappingEpochSeconds, rhs.nanosecond, rhs.offsetSeconds)
        if l != r { return l < r }
        let lf = (lhs.year, lhs.month, lhs.day, lhs.hour, lhs.minute, lhs.second)
        let rf = (rhs.year, rhs.month, rhs.day, rhs.hour, rhs.minute, rhs.second)
        return lf < rf
    }
}
