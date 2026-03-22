/// Parsed components of an RFC 3339 full-time (`HH:MM:SS[.frac](Z|±HH:MM)`).
public struct TimeComponents: Sendable, Hashable {
    public var hour: Int
    public var minute: Int
    public var second: Int
    public var nanosecond: Int
    public var offsetSeconds: Int

    /// UTC-normalized timestamp anchored at epoch, for exact comparison.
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

extension TimeComponents: Comparable {
    public static func < (lhs: TimeComponents, rhs: TimeComponents) -> Bool {
        lhs.utcTimestamp < rhs.utcTimestamp
    }
}
