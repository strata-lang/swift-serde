import Foundation

/// A point in time represented as seconds and nanoseconds since the Unix epoch (1970-01-01T00:00:00Z).
///
/// Modeled after Protocol Buffers' `google.protobuf.Timestamp`:
/// - `seconds`: Signed seconds since epoch. Covers the full range of representable dates.
/// - `nanoseconds`: Non-negative sub-second precision, always in `0..<1_000_000_000`.
///
/// This representation avoids the precision loss inherent in `Double`-based timestamps
/// (which offer only ~microsecond precision at current epoch values) and provides exact
/// integer comparison for `Comparable`.
///
/// ```swift
/// let ts = Timestamp(seconds: 1_705_276_800, nanoseconds: 123_456_789)
/// ts.timeIntervalSince1970  // 1705276800.123456789 (Double, some precision loss)
/// ts.foundationDate         // Foundation Date equivalent
/// ```
public struct Timestamp: Sendable, Hashable {
    /// Signed seconds since the Unix epoch (1970-01-01T00:00:00Z).
    public let seconds: Int64

    /// Sub-second precision in nanoseconds. Always in `0..<1_000_000_000`.
    public let nanoseconds: UInt32

    public init(seconds: Int64, nanoseconds: UInt32) {
        let extra = Int64(nanoseconds / 1_000_000_000)
        self.seconds = seconds + extra
        self.nanoseconds = nanoseconds % 1_000_000_000
    }

    /// Creates a timestamp from a Foundation `Date`.
    public init(_ date: Foundation.Date) {
        let ti = date.timeIntervalSince1970
        let sec = Int64(ti.rounded(.down))
        // sec is floor(ti), so (ti - sec) is in [0, 1) — nanos is non-negative.
        // Guard against rounding to exactly 1_000_000_000.
        let nanos = UInt32(((ti - Double(sec)) * 1_000_000_000).rounded())
        if nanos >= 1_000_000_000 {
            self.seconds = sec + 1
            self.nanoseconds = nanos - 1_000_000_000
        } else {
            self.seconds = sec
            self.nanoseconds = nanos
        }
    }

    /// The timestamp as a `Double` (seconds since epoch). Some precision loss is possible.
    public var timeIntervalSince1970: Double {
        Double(seconds) + Double(nanoseconds) / 1_000_000_000.0
    }

    /// The equivalent Foundation `Date`.
    public var foundationDate: Foundation.Date {
        Foundation.Date(timeIntervalSince1970: timeIntervalSince1970)
    }
}

extension Timestamp: Comparable {
    public static func < (lhs: Timestamp, rhs: Timestamp) -> Bool {
        (lhs.seconds, lhs.nanoseconds) < (rhs.seconds, rhs.nanoseconds)
    }
}
