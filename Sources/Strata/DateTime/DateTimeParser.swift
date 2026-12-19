import Foundation

// MARK: - UTF8 Buffer Access

/// Executes `body` with a contiguous UTF-8 buffer pointer into `s`.
/// Avoids copying when the string's storage is already contiguous (common case).
@inline(__always)
func withUTF8Buffer<R>(
    _ s: String,
    _ body: (UnsafeBufferPointer<UInt8>) throws -> R
) rethrows -> R {
    if let r = try s.utf8.withContiguousStorageIfAvailable({ try body($0) }) {
        return r
    }
    let tmp = ContiguousArray(s.utf8)
    return try tmp.withUnsafeBufferPointer(body)
}

// MARK: - Primitive Byte Parsers

@inline(__always) private func isDigit(_ b: UInt8) -> Bool { b &- 48 <= 9 }

@inline(__always)
private func require(_ buf: UnsafeBufferPointer<UInt8>, _ i: Int, _ n: Int) throws {
    if i + n > buf.count { throw DateTimeParseError.unexpectedEnd(pos: i) }
}

@inline(__always)
private func expectByte(
    _ buf: UnsafeBufferPointer<UInt8>, _ i: inout Int, _ byte: UInt8, _ label: String
) throws {
    try require(buf, i, 1)
    let got = buf[i]
    guard got == byte else {
        throw DateTimeParseError.unexpectedByte(pos: i, got: got, expected: label)
    }
    i += 1
}

@inline(__always)
private func digit(_ buf: UnsafeBufferPointer<UInt8>, _ i: inout Int) throws -> Int {
    try require(buf, i, 1)
    let got = buf[i]
    guard isDigit(got) else { throw DateTimeParseError.expectedDigit(pos: i, got: got) }
    i += 1
    return Int(got &- 48)
}

@inline(__always)
private func digits2(_ buf: UnsafeBufferPointer<UInt8>, _ i: inout Int) throws -> Int {
    let a = try digit(buf, &i)
    let b = try digit(buf, &i)
    return a * 10 + b
}

@inline(__always)
private func digits4(_ buf: UnsafeBufferPointer<UInt8>, _ i: inout Int) throws -> Int {
    let a = try digit(buf, &i)
    let b = try digit(buf, &i)
    let c = try digit(buf, &i)
    let d = try digit(buf, &i)
    return a * 1000 + b * 100 + c * 10 + d
}

// MARK: - Fractional Seconds

/// Maximum prefix digits we can accumulate in an Int without overflow.
@inline(__always)
private var maxPrefixDigits: Int { Int.bitWidth >= 64 ? 18 : 9 }

/// Parses a run of 1+ digits. Returns (value, count) where `value` holds up to
/// `maxPrefixDigits` leading digits and `count` is the total digits consumed.
@inline(__always)
func parseFractionalDigits(
    _ buf: UnsafeBufferPointer<UInt8>, _ i: inout Int
) throws -> (value: Int, count: Int) {
    let start = i
    guard i < buf.count, isDigit(buf[i]) else {
        throw DateTimeParseError.expectedDigit(pos: i, got: i < buf.count ? buf[i] : 0)
    }
    var value = 0
    var stored = 0
    while i < buf.count, isDigit(buf[i]) {
        let d = Int(buf[i] &- 48)
        if stored < maxPrefixDigits {
            value = value * 10 + d
            stored += 1
        }
        i += 1
    }
    return (value, i - start)
}

/// Raises 10 to the `n`th power (for small n).
@inline(__always)
func pow10(_ n: Int) -> Int {
    var r = 1
    for _ in 0..<n { r *= 10 }
    return r
}

/// Converts parsed fractional digits to a fixed-precision integer.
///
/// - Parameters:
///   - digits: The prefix digits parsed from the fractional part
///   - count: Total number of fractional digits in the source
///   - targetPrecision: Desired digits (9 = nanoseconds, 6 = microseconds, 3 = milliseconds)
/// - Returns: Integer in `[0, 10^targetPrecision)`
@inline(__always)
func fractionToFixedPrecision(digits: Int, count: Int, targetPrecision: Int) -> Int {
    if targetPrecision == 0 || count == 0 { return 0 }
    let stored = min(count, maxPrefixDigits)
    if count >= targetPrecision {
        return digits / pow10(stored - min(targetPrecision, stored))
    } else {
        return digits * pow10(targetPrecision - stored)
    }
}

/// Converts fractional digits to nanoseconds.
@inline(__always)
func fractionalNanoseconds(digits: Int, count: Int) -> Int {
    fractionToFixedPrecision(digits: digits, count: count, targetPrecision: 9)
}

// MARK: - Component Parsers

/// Parses `YYYY-MM-DD` from the buffer.
@inline(__always)
func _parseDate(
    _ buf: UnsafeBufferPointer<UInt8>, _ i: inout Int
) throws -> (year: Int, month: Int, day: Int) {
    let year = try digits4(buf, &i)
    try expectByte(buf, &i, 0x2D, "'-'") // '-'
    let month = try digits2(buf, &i)
    try expectByte(buf, &i, 0x2D, "'-'") // '-'
    let day = try digits2(buf, &i)
    return (year, month, day)
}

/// Parses `HH:MM:SS[.fraction]` from the buffer.
@inline(__always)
func _parseTime(
    _ buf: UnsafeBufferPointer<UInt8>, _ i: inout Int
) throws -> (hour: Int, minute: Int, second: Int, fracDigits: Int, fracCount: Int) {
    let hour = try digits2(buf, &i)
    try expectByte(buf, &i, 0x3A, "':'") // ':'
    let minute = try digits2(buf, &i)
    try expectByte(buf, &i, 0x3A, "':'") // ':'
    let second = try digits2(buf, &i)

    var fracDigits = 0
    var fracCount = 0
    if i < buf.count, buf[i] == 0x2E { // '.'
        i += 1
        let frac = try parseFractionalDigits(buf, &i)
        fracDigits = frac.value
        fracCount = frac.count
    }

    return (hour, minute, second, fracDigits, fracCount)
}

/// Parses a timezone offset: `Z`, `z`, `+HH:MM`, or `-HH:MM`.
/// Returns offset in seconds from UTC.
@inline(__always)
func _parseOffset(
    _ buf: UnsafeBufferPointer<UInt8>, _ i: inout Int
) throws -> Int {
    try require(buf, i, 1)
    let b = buf[i]

    // 'Z' or 'z'
    if b == 0x5A || b == 0x7A {
        i += 1
        return 0
    }

    // '+' or '-'
    guard b == 0x2B || b == 0x2D else {
        throw DateTimeParseError.unexpectedByte(pos: i, got: b, expected: "'Z', '+', or '-'")
    }
    let sign: Int = (b == 0x2D) ? -1 : 1
    i += 1

    let hh = try digits2(buf, &i)
    try expectByte(buf, &i, 0x3A, "':'") // ':'
    let mm = try digits2(buf, &i)

    guard (0...23).contains(hh) else {
        throw DateTimeParseError.invalidValue(field: "offset hour", value: hh)
    }
    guard (0...59).contains(mm) else {
        throw DateTimeParseError.invalidValue(field: "offset minute", value: mm)
    }

    return sign * (hh * 3600 + mm * 60)
}

/// Ensures the parser has consumed all input.
@inline(__always)
func expectEnd(_ buf: UnsafeBufferPointer<UInt8>, _ i: Int) throws {
    if i != buf.count { throw DateTimeParseError.trailingBytes(pos: i) }
}

/// Ensures the parser has consumed all input of an offset-free value, naming
/// a trailing `Z` or offset as the problem.
@inline(__always)
func expectEndWithoutOffset(_ buf: UnsafeBufferPointer<UInt8>, _ i: Int) throws {
    guard i != buf.count else { return }
    let b = buf[i]
    if b == 0x5A || b == 0x7A || b == 0x2B || b == 0x2D { // Z z + -
        throw DateTimeParseError.offsetNotAllowed(pos: i)
    }
    throw DateTimeParseError.trailingBytes(pos: i)
}

/// Fast, thread-safe RFC 3339 parser operating directly on UTF-8 bytes.
/// This is an internal implementation detail — use `DateTimeOffset`, `DateTime`,
/// `GregorianDate`, `Time`, or `Timestamp` as the primary public API.
internal enum RFC3339Parser {

    // MARK: - Date-Time

    /// Parses a full RFC 3339 date-time string.
    ///
    /// Accepted format: `YYYY-MM-DDTHH:MM:SS[.fractional](Z|±HH:MM)`
    ///
    /// The `T` separator is required. Both `T` and `t` are accepted per RFC 3339.
    /// Fractional seconds support 0-9+ digits (truncated to nanosecond precision).
    /// Second 60 is accepted only under ``LeapSecondPolicy/accept``.
    static func parseDateTime(
        _ string: String, leapSecond: LeapSecondPolicy = .reject
    ) throws -> DateTimeOffset.Components {
        try withUTF8Buffer(string) { buf in
            var i = 0
            let d = try _parseDate(buf, &i)

            // 'T' or 't'
            try require(buf, i, 1)
            let sep = buf[i]
            guard sep == 0x54 || sep == 0x74 else {
                throw DateTimeParseError.unexpectedByte(pos: i, got: sep, expected: "'T'")
            }
            i += 1

            let t = try _parseTime(buf, &i)
            let offset = try _parseOffset(buf, &i)
            try expectEnd(buf, i)

            try RFC3339Validator.validateDate(year: d.year, month: d.month, day: d.day)
            try RFC3339Validator.validateTime(
                hour: t.hour, minute: t.minute, second: t.second,
                allowLeapSecond: leapSecond == .accept
            )
            try RFC3339Validator.validateOffset(offset)

            return DateTimeOffset.Components(
                year: d.year, month: d.month, day: d.day,
                hour: t.hour, minute: t.minute, second: t.second,
                nanosecond: fractionalNanoseconds(digits: t.fracDigits, count: t.fracCount),
                offsetSeconds: offset
            )
        }
    }

    /// Parses a date-time with no offset: `YYYY-MM-DDTHH:MM:SS[.fractional]`.
    ///
    /// `T` or `t` separates the parts. A trailing `Z` or offset, and second 60,
    /// are rejected.
    static func parseOffsetFreeDateTime(_ string: String) throws -> DateTime.Components {
        try withUTF8Buffer(string) { buf in
            var i = 0
            let d = try _parseDate(buf, &i)

            try require(buf, i, 1)
            let sep = buf[i]
            guard sep == 0x54 || sep == 0x74 else {
                throw DateTimeParseError.unexpectedByte(pos: i, got: sep, expected: "'T'")
            }
            i += 1

            let t = try _parseTime(buf, &i)
            try expectEndWithoutOffset(buf, i)

            try RFC3339Validator.validateDate(year: d.year, month: d.month, day: d.day)
            try RFC3339Validator.validateTime(
                hour: t.hour, minute: t.minute, second: t.second, allowLeapSecond: false
            )

            return DateTime.Components(
                year: d.year, month: d.month, day: d.day,
                hour: t.hour, minute: t.minute, second: t.second,
                nanosecond: fractionalNanoseconds(digits: t.fracDigits, count: t.fracCount)
            )
        }
    }

    /// Parses an RFC 3339 date-time string directly to a Foundation `Date`.
    static func parseDate(_ string: String) throws -> Foundation.Date {
        let c = try parseDateTime(string)
        return c.validatedTimestamp.foundationDate
    }

    // MARK: - Date-Only

    /// Parses an RFC 3339 full-date: `YYYY-MM-DD`.
    static func parseDateOnly(_ string: String) throws -> GregorianDate.Components {
        try withUTF8Buffer(string) { buf in
            var i = 0
            let d = try _parseDate(buf, &i)
            try expectEnd(buf, i)
            try RFC3339Validator.validateDate(year: d.year, month: d.month, day: d.day)
            return GregorianDate.Components(year: d.year, month: d.month, day: d.day)
        }
    }

    // MARK: - Time-Only

    /// Parses an RFC 3339 partial-time: `HH:MM:SS[.frac]`.
    ///
    /// A trailing `Z` or offset, and second 60, are rejected.
    static func parseTimeOnly(_ string: String) throws -> Time.Components {
        try withUTF8Buffer(string) { buf in
            var i = 0
            let t = try _parseTime(buf, &i)
            try expectEndWithoutOffset(buf, i)
            try RFC3339Validator.validateTime(
                hour: t.hour, minute: t.minute, second: t.second, allowLeapSecond: false
            )
            return Time.Components(
                hour: t.hour, minute: t.minute, second: t.second,
                nanosecond: fractionalNanoseconds(digits: t.fracDigits, count: t.fracCount)
            )
        }
    }

}
