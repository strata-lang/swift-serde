/// Internal validation logic for RFC 3339 components.
/// Used by both the parser (post-parse validation) and public type initializers.
internal enum RFC3339Validator {

    // MARK: - Date Validation

    /// Validates year, month, and day as a valid Gregorian calendar date.
    /// Year must be in `0...9999` per RFC 3339's `full-year = 4DIGIT` grammar.
    @inline(__always)
    static func validateDate(year: Int, month: Int, day: Int) throws {
        guard (0...9999).contains(year) else {
            throw DateTimeParseError.invalidValue(field: "year", value: year)
        }
        guard (1...12).contains(month) else {
            throw DateTimeParseError.invalidValue(field: "month", value: month)
        }
        let maxDay = daysInMonth(year: year, month: month)
        guard (1...maxDay).contains(day) else {
            throw DateTimeParseError.invalidValue(field: "day", value: day)
        }
    }

    // MARK: - Time Validation

    /// Validates hour, minute, and second.
    ///
    /// Second 60 is allowed only when `allowLeapSecond` is true: RFC 3339
    /// admits a leap second in a UTC date-time, but a wall-clock ``Time`` or
    /// ``DateTime`` has none, and a ``LeapSecondPolicy`` can refuse it.
    @inline(__always)
    static func validateTime(
        hour: Int, minute: Int, second: Int, allowLeapSecond: Bool
    ) throws {
        guard (0...23).contains(hour) else {
            throw DateTimeParseError.invalidValue(field: "hour", value: hour)
        }
        guard (0...59).contains(minute) else {
            throw DateTimeParseError.invalidValue(field: "minute", value: minute)
        }
        // RFC 3339 allows leap second (60)
        guard (0...(allowLeapSecond ? 60 : 59)).contains(second) else {
            throw DateTimeParseError.invalidValue(field: "second", value: second)
        }
    }

    /// Validates nanoseconds are in range.
    @inline(__always)
    static func validateNanosecond(_ nanosecond: Int) throws {
        guard (0...999_999_999).contains(nanosecond) else {
            throw DateTimeParseError.invalidValue(field: "nanosecond", value: nanosecond)
        }
    }

    /// Validates a UTC offset in seconds.
    /// Strata limits offsets to ±18:00 (±64,800 seconds), narrower than RFC 3339's
    /// ±23:59. An offset must also be a whole number of minutes.
    @inline(__always)
    static func validateOffset(_ offsetSeconds: Int) throws {
        // A range check, not `abs`, which traps on `Int.min`.
        guard (-64_800...64_800).contains(offsetSeconds), offsetSeconds % 60 == 0 else {
            throw DateTimeParseError.invalidValue(field: "offset", value: offsetSeconds)
        }
    }

    /// Validates that a timestamp falls within years 0000–9999 in UTC.
    static func validateTimestamp(_ ts: Timestamp) throws {
        guard ts >= Timestamp.rfc3339Min else {
            throw DateTimeParseError.invalidValue(field: "year", value: -1)
        }
        guard ts <= Timestamp.rfc3339Max else {
            throw DateTimeParseError.invalidValue(field: "year", value: 10_000)
        }
    }

    // MARK: - Full Component Validation

    /// Validates all fields of an RFC 3339 date-time.
    static func validateDateTime(
        _ c: DateTimeOffset.Components, leapSecond: LeapSecondPolicy
    ) throws {
        try validateDate(year: c.year, month: c.month, day: c.day)
        try validateTime(
            hour: c.hour, minute: c.minute, second: c.second,
            allowLeapSecond: leapSecond == .accept
        )
        try validateNanosecond(c.nanosecond)
        try validateOffset(c.offsetSeconds)
    }

    /// Validates all fields of an RFC 3339 full-date.
    static func validateDateComponents(_ c: GregorianDate.Components) throws {
        try validateDate(year: c.year, month: c.month, day: c.day)
    }

    /// Validates all fields of a time of day with no offset.
    static func validateTimeComponents(_ c: Time.Components) throws {
        try validateTime(hour: c.hour, minute: c.minute, second: c.second, allowLeapSecond: false)
        try validateNanosecond(c.nanosecond)
    }

    /// Validates all fields of a date-time with no offset.
    static func validateDateTimeComponents(_ c: DateTime.Components) throws {
        try validateDate(year: c.year, month: c.month, day: c.day)
        try validateTime(hour: c.hour, minute: c.minute, second: c.second, allowLeapSecond: false)
        try validateNanosecond(c.nanosecond)
    }

    // MARK: - Calendar Helpers

    @inline(__always)
    static func isLeapYear(_ y: Int) -> Bool {
        (y % 4 == 0 && y % 100 != 0) || y % 400 == 0
    }

    @inline(__always)
    static func daysInMonth(year: Int, month: Int) -> Int {
        switch month {
        case 1: return 31
        case 2: return isLeapYear(year) ? 29 : 28
        case 3: return 31
        case 4: return 30
        case 5: return 31
        case 6: return 30
        case 7: return 31
        case 8: return 31
        case 9: return 30
        case 10: return 31
        case 11: return 30
        case 12: return 31
        default: return 0
        }
    }
}
