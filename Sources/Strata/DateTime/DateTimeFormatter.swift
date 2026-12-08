import Foundation

/// Controls how fractional seconds are emitted during formatting.
public enum FractionalSecondsPolicy: Sendable, Equatable {
    /// Never include a fractional part (emit whole seconds only).
    case never
    /// Include fractional seconds only when non-zero; trim trailing zeros.
    case ifNeeded
    /// Always include exactly `digits` fractional digits (clamped 1-9). Truncates, does not round.
    case always(digits: Int)
    /// Include 0, 3, 6, or 9 fractional digits: the fewest that hold the value exactly.
    ///
    /// This is the ProtoJSON rule for `google.protobuf.Timestamp`: `.5` is
    /// written `.500`, and `.000001` stays `.000001`. Pass it to
    /// ``Timestamp/rfc3339String(fractional:)`` to match protobuf output.
    case ifNeededInGroupsOfThree
}

// MARK: - Fast byte-buffer formatter

/// Maximum RFC 3339 date-time length: "YYYY-MM-DDTHH:MM:SS.nnnnnnnnn+HH:MM" = 35
/// We allocate 36 to be safe.
private let maxDateTimeLen = 36

/// Writes a 2-digit zero-padded value at buf[pos], buf[pos+1].
@inline(__always)
private func write2(_ buf: UnsafeMutablePointer<UInt8>, _ pos: Int, _ value: Int) {
    buf[pos]     = UInt8(48 + value / 10)
    buf[pos + 1] = UInt8(48 + value % 10)
}

/// Writes a 4-digit zero-padded value at buf[pos..pos+3].
@inline(__always)
private func write4(_ buf: UnsafeMutablePointer<UInt8>, _ pos: Int, _ value: Int) {
    buf[pos]     = UInt8(48 + value / 1000)
    buf[pos + 1] = UInt8(48 + (value / 100) % 10)
    buf[pos + 2] = UInt8(48 + (value / 10) % 10)
    buf[pos + 3] = UInt8(48 + value % 10)
}

/// Writes `.` and the leading `count` digits of the 9-digit nanosecond value.
/// Returns the number of bytes written.
@inline(__always)
private func writeFractionDigits(
    _ buf: UnsafeMutablePointer<UInt8>, _ pos: Int, _ nanos: Int, _ count: Int
) -> Int {
    buf[pos] = 0x2E // '.'
    var n = nanos
    var divisor = 100_000_000
    for i in 0..<count {
        let digit = n / divisor
        n -= digit * divisor
        buf[pos + 1 + i] = UInt8(48 + digit)
        divisor /= 10
    }
    return 1 + count // '.' + digits
}

/// Writes fractional nanoseconds into buf starting at `pos`.
/// Returns the number of bytes written (0 if nothing written).
@inline(__always)
private func writeFractional(
    _ buf: UnsafeMutablePointer<UInt8>, _ pos: Int,
    _ nanos: Int, _ policy: FractionalSecondsPolicy
) -> Int {
    switch policy {
    case .never:
        return 0

    case .ifNeeded:
        guard nanos > 0 else { return 0 }
        // Drop trailing zeros: the fewest digits that hold the value exactly.
        var count = 9
        var n = nanos
        while n % 10 == 0 {
            n /= 10
            count -= 1
        }
        return writeFractionDigits(buf, pos, nanos, count)

    case .ifNeededInGroupsOfThree:
        guard nanos > 0 else { return 0 }
        let count: Int
        if nanos % 1_000_000 == 0 {
            count = 3
        } else if nanos % 1_000 == 0 {
            count = 6
        } else {
            count = 9
        }
        return writeFractionDigits(buf, pos, nanos, count)

    case .always(let count):
        return writeFractionDigits(buf, pos, nanos, max(1, min(9, count)))
    }
}

/// Writes timezone offset at buf[pos]. Returns bytes written.
@inline(__always)
private func writeOffset(_ buf: UnsafeMutablePointer<UInt8>, _ pos: Int, _ seconds: Int) -> Int {
    if seconds == 0 {
        buf[pos] = 0x5A // 'Z'
        return 1
    }
    buf[pos] = seconds < 0 ? 0x2D : 0x2B // '-' or '+'
    let abs = Swift.abs(seconds)
    write2(buf, pos + 1, abs / 3600)
    buf[pos + 3] = 0x3A // ':'
    write2(buf, pos + 4, (abs % 3600) / 60)
    return 6
}

/// Creates a `String` from a byte buffer. The buffer contains only ASCII digits,
/// separators, and the letters T/Z which are always valid UTF-8.
@inline(__always)
private func stringFromBuffer(_ buf: UnsafeMutablePointer<UInt8>, count: Int) -> String {
    String(decoding: UnsafeBufferPointer(start: buf, count: count), as: UTF8.self)
}

extension RFC3339Parser {

    // MARK: - Formatting

    /// Formats a `DateTimeOffset.Components` value to an RFC 3339 date-time string.
    static func formatDateTime(
        _ c: DateTimeOffset.Components,
        fractional: FractionalSecondsPolicy = .ifNeeded
    ) -> String {
        let buf = UnsafeMutablePointer<UInt8>.allocate(capacity: maxDateTimeLen)
        defer { buf.deallocate() }

        write4(buf, 0, c.year)
        buf[4] = 0x2D // '-'
        write2(buf, 5, c.month)
        buf[7] = 0x2D // '-'
        write2(buf, 8, c.day)
        buf[10] = 0x54 // 'T'
        write2(buf, 11, c.hour)
        buf[13] = 0x3A // ':'
        write2(buf, 14, c.minute)
        buf[16] = 0x3A // ':'
        write2(buf, 17, c.second)

        var pos = 19
        pos += writeFractional(buf, pos, c.nanosecond, fractional)
        pos += writeOffset(buf, pos, c.offsetSeconds)

        return stringFromBuffer(buf, count: pos)
    }

    /// Formats a `GregorianDate.Components` value to `YYYY-MM-DD`.
    static func formatDate(_ c: GregorianDate.Components) -> String {
        let buf = UnsafeMutablePointer<UInt8>.allocate(capacity: 10)
        defer { buf.deallocate() }

        write4(buf, 0, c.year)
        buf[4] = 0x2D
        write2(buf, 5, c.month)
        buf[7] = 0x2D
        write2(buf, 8, c.day)

        return stringFromBuffer(buf, count: 10)
    }

    /// Formats a `DateTime.Components` value to `YYYY-MM-DDTHH:MM:SS[.frac]`.
    static func formatOffsetFreeDateTime(
        _ c: DateTime.Components,
        fractional: FractionalSecondsPolicy = .ifNeeded
    ) -> String {
        let buf = UnsafeMutablePointer<UInt8>.allocate(capacity: maxDateTimeLen)
        defer { buf.deallocate() }

        write4(buf, 0, c.year)
        buf[4] = 0x2D // '-'
        write2(buf, 5, c.month)
        buf[7] = 0x2D // '-'
        write2(buf, 8, c.day)
        buf[10] = 0x54 // 'T'
        write2(buf, 11, c.hour)
        buf[13] = 0x3A // ':'
        write2(buf, 14, c.minute)
        buf[16] = 0x3A // ':'
        write2(buf, 17, c.second)

        var pos = 19
        pos += writeFractional(buf, pos, c.nanosecond, fractional)

        return stringFromBuffer(buf, count: pos)
    }

    /// Formats a `Time.Components` value to `HH:MM:SS[.frac]`.
    static func formatTime(
        _ c: Time.Components,
        fractional: FractionalSecondsPolicy = .ifNeeded
    ) -> String {
        let buf = UnsafeMutablePointer<UInt8>.allocate(capacity: maxDateTimeLen)
        defer { buf.deallocate() }

        write2(buf, 0, c.hour)
        buf[2] = 0x3A
        write2(buf, 3, c.minute)
        buf[5] = 0x3A
        write2(buf, 6, c.second)

        var pos = 8
        pos += writeFractional(buf, pos, c.nanosecond, fractional)

        return stringFromBuffer(buf, count: pos)
    }

    /// Formats a Foundation `Date` as an RFC 3339 date-time string in UTC.
    static func formatDate(
        _ date: Foundation.Date,
        fractional: FractionalSecondsPolicy = .ifNeeded
    ) -> String {
        let c = dateToComponents(date)
        return formatDateTime(c, fractional: fractional)
    }

    // MARK: - Date -> Components (arithmetic, no Calendar)

    /// Converts a Foundation `Date` to `DateTimeOffset.Components` in UTC.
    static func dateToComponents(_ date: Foundation.Date) -> DateTimeOffset.Components {
        timestampToComponents(Timestamp(date))
    }

    /// Converts a `Timestamp` to `DateTimeOffset.Components` in UTC.
    ///
    /// The year is not range-checked; callers that format the result must
    /// check it against RFC 3339's `0000...9999` first.
    static func timestampToComponents(_ ts: Timestamp) -> DateTimeOffset.Components {
        // Split in Int64 first: on 32-bit targets (watchOS) `Int` can't hold
        // seconds past 2038, but the day count and seconds-in-day always fit.
        var days64 = ts.seconds / 86400
        var remainder64 = ts.seconds % 86400
        if remainder64 < 0 { days64 -= 1; remainder64 += 86400 }
        let days = Int(days64)
        let remainder = Int(remainder64)

        let z = days + 719468
        let era = (z >= 0 ? z : z - 146096) / 146097
        let doe = z - era * 146097
        let yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365
        let y = yoe + era * 400
        let doy = doe - (365 * yoe + yoe / 4 - yoe / 100)
        let mp = (5 * doy + 2) / 153
        let d = doy - (153 * mp + 2) / 5 + 1
        let m = mp + (mp < 10 ? 3 : -9)
        let year = y + (m <= 2 ? 1 : 0)

        return DateTimeOffset.Components(
            year: year, month: m, day: d,
            hour: remainder / 3600,
            minute: (remainder % 3600) / 60,
            second: remainder % 60,
            nanosecond: Int(ts.nanoseconds), offsetSeconds: 0
        )
    }
}
