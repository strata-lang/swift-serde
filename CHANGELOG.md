# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

While the package is pre-1.0, minor version bumps may contain breaking changes.
See [Versioning](CONTRIBUTING.md#versioning) for details.

## [Unreleased]

### Added

- **`Bytes`, a `CodableWrapper` over `Data` that always writes standard
  base64.** It encodes padded standard base64 whatever the encoder's
  `dataEncodingStrategy`, so the wire form doesn't depend on the caller's
  settings. Decoding is lenient: it accepts either alphabet, padding complete
  or absent, and ignores non-zero trailing bits, but rejects partial padding
  and characters outside both alphabets.
- **`LeapSecondPolicy`** controls whether parsing a `DateTimeOffset` or
  `Timestamp` accepts second 60 (a leap second). Pass it as `leapSecond:` to
  `DateTimeOffset.init(_:)`, the component initializer, or
  `Timestamp.init(_:)`, or set it in a decoder's `userInfo` under
  `CodingUserInfoKey.strataLeapSecondPolicy`. `DateTime` and `Time` reject
  second 60 under either policy.
- **`DateTime`, a date and time of day with no offset or zone**
  (`"2027-03-14T09:00:00"`). It rejects a trailing `Z` or offset, so a
  `DateTimeOffset` string can't be read as one by accident, and rejects
  second 60. It splits into `date` and `time`, and `withOffset(seconds:)`
  turns it into a `DateTimeOffset`.
- **`DateTimeOffset.dateTime`** returns the date and time of day without the
  offset.
- **`DateTimeParseError.offsetNotAllowed`** reports a `Z` or offset on a
  `Time` or `DateTime`.
- **`DateTimeParseError.outOfRange`** reports a value converted from another
  representation, such as a Foundation `Date`, that the target type can't
  hold. An exhaustive `switch` over `DateTimeParseError` needs a case for it.
- **`FractionalSecondsPolicy.ifNeededInGroupsOfThree`** writes 0, 3, 6, or 9
  fractional digits, the fewest that hold the value exactly, as ProtoJSON
  does. It is `Timestamp`'s default. An exhaustive `switch` over
  `FractionalSecondsPolicy` needs a case for it.
- **`Timestamp` is `Codable` as an RFC 3339 string.** Decoding accepts any
  UTC offset within ±18:00 and keeps only the instant, so
  `"2024-06-15T08:00:00+02:00"` and `"2024-06-15T06:00:00Z"` decode to equal values. Encoding writes UTC with
  `Z` and 0, 3, 6, or 9 fractional digits, the fewest that hold the value
  exactly, as ProtoJSON does: `.1` is written `.100`. Each instant has one
  encoding, so encoded timestamps compare as text. `Timestamp` also gains
  `init(_:)` from a string, `description`, `rfc3339String(fractional:)`
  (which takes another `FractionalSecondsPolicy`, such as `.ifNeeded`), and
  `rfc3339Min`/`rfc3339Max`. An instant outside years 0000–9999 fails to
  decode or encode, because RFC 3339 cannot write it.

### Changed

- **Breaking: `DateTimeOffset` and `Timestamp` reject offsets past ±18:00.**
  Parsing or decoding a string with an offset beyond ±18:00 (such as `+18:01`
  or `-23:59`) now throws, and the `DateTimeOffset` initializers refuse such an
  offset, so you can't create one. This matches Strata's temporal standard.
  The previous limit was ±23:59. `GregorianDate`, `DateTime`, and `Time` are unchanged.

- **`DateTimeOffset` and `Timestamp` reject second 60 by default.** Parsing,
  decoding, and the component initializer throw
  `DateTimeParseError.invalidValue(field: "second", value: 60)` unless the
  `LeapSecondPolicy` is `.accept`. With `.accept`, leap seconds behave as
  before: a `Timestamp` maps one to second 0 of the next minute, and
  `DateTimeOffset.time` and `.dateTime` clamp it to 59.
- **Conversions that could crash now throw.** These inputs trapped the
  process; each now throws a `DateTimeParseError` and needs `try`:
  - `Timestamp(_:)` from a Foundation `Date` that is NaN, infinite, or more
    than `Int64.max` seconds from the epoch (`.outOfRange`).
  - `DateTimeOffset(_:)` from a Foundation `Date` outside years 0000–9999
    in UTC, which a precondition caught before.
  - `Timestamp(seconds:nanoseconds:)` when carrying whole seconds out of
    `nanoseconds` pushes `seconds` past `Int64.max` (`.outOfRange`).
  - `DateTimeOffset.Components.timestamp` and `.foundationDate`, which now
    validate the fields as `DateTimeOffset`'s initializer does. They are
    throwing properties, read with `try c.timestamp`. `DateTimeOffset`'s
    own `timestamp` and `foundationDate` don't throw, since its components
    are already valid.

- **`Time` is a time of day with no offset** (`"09:30:00"`), RFC 3339's
  `partial-time`. It rejects a trailing `Z` or offset and second 60, which it
  previously required and accepted. `offsetSeconds`, `isSameInstant(as:)`,
  and the `offsetSeconds:` initializer parameter are gone, and `Time`
  compares by clock reading. `DateTimeOffset.time` returns the clock reading
  at the value's offset, with a leap second clamped to 59.

- **`DateTime` is renamed `DateTimeOffset`.** The type holds a date, a time
  of day, and the UTC offset it was written with, and the new name says so.
  Its parsing, formatting, equality, and `Codable` form are unchanged. The
  name `DateTime` now belongs to a date and time of day with no offset (see
  Added), so code that names `DateTime` for an offset value must move to
  `DateTimeOffset`.

- **`SafeInt` and `SafeUInt` are now standalone property wrappers** rather than
  typealiases for `Bounded<SafeInt64>` and `Bounded<SafeUInt64>`. The bounds
  types `SafeInt64` and `SafeUInt64` existed only to carry the range constants
  and have been removed; a public typealias cannot hide its generic argument, so
  they could not be made internal while `SafeInt` remained an alias.

  Encoding, decoding, validation, error messages, and
  `SafeInt.minSafeInteger`/`maxSafeInteger` are unchanged. Code written as
  `@SafeInt var id: Int64` or `SafeInt(42)` is unaffected. Code that named
  `SafeInt64`/`SafeUInt64` directly, or wrote `Bounded<SafeInt64>` instead of
  `SafeInt`, must switch to `SafeInt`/`SafeUInt`.

  `Bounded` and `BoundedCodable` are unchanged and remain the way to define
  custom ranges.

### Fixed

- **A leap second sorts before the next minute.** `2016-12-31T23:59:60Z`
  and `2017-01-01T00:00:00Z` have the same `timestamp`, so they compared as
  neither equal nor less, which breaks sorting and binary search.
  `DateTimeOffset` now orders by instant, then offset, then field by field,
  so the leap second comes first and every pair compares one way. Comparing
  `DateTimeOffset.Components` with fields out of range no longer traps.

- **`Bounded` no longer describes every range as JavaScript's.** Its decoding
  and encoding errors hardcoded "outside JavaScript safe integer range", so a
  custom bound reported `Value 150.0 is outside JavaScript safe integer range
  (0.0 to 100.0)`. Generic bounds now say "outside the allowed range"; `SafeInt`
  and `SafeUInt` still name the JavaScript range, as before.

- **`StringCodable` now works as a property wrapper.** It was declared
  `@propertyWrapper` but never provided `init(wrappedValue:)`, so
  `@StringCodable var id: Int64` could not be given a default value and the
  synthesized memberwise initializer demanded a `StringCodable<Int64>` rather
  than an `Int64`. `Bounded` and `Indirect` both supplied the initializer, so
  only `StringCodable` was affected.

  This changes the synthesized memberwise initializer of any type with a
  `@StringCodable` property: it now takes the unwrapped value, so
  `User(id: StringCodable(5))` becomes `User(id: 5)`. The unlabeled
  `StringCodable(_:)` and the failable `StringCodable(_:)` for optionals are
  unchanged.

## [0.1.0] - 2026-07-27

First tagged release. Everything below has been present since the package was
first published; this entry establishes a baseline for future changes.

### Added

- **Date & time types** — `DateTime`, `GregorianDate`, `Time`, and `Timestamp`,
  parsing and formatting RFC 3339 directly on UTF-8 bytes with no
  `DateFormatter`, `Calendar`, or ICU dependency. All are `Sendable`,
  `Hashable`, and `Comparable`.
- **`FractionalSecondsPolicy`** — controls fractional second formatting
  (`.never`, `.ifNeeded`, `.always(digits:)`).
- **`CodableWrapper`** — protocol for types that wrap other codable values.
- **`StringCodable`** — encodes and decodes `LosslessStringConvertible` values
  as strings, preserving precision for large numbers in JSON.
- **`SafeInt`** / **`SafeUInt`** — integer wrappers validated against
  JavaScript's safe integer range.
- **`Bounded`** — range-validated numeric wrapper underpinning `SafeInt`.
- **`Indirect`** — property wrapper enabling recursive value types.
- **`CodableDictionaryWrapper`** — support for dictionaries with dynamic keys,
  along with the `DictionaryKeyCoder` and `DictionaryValueCoder` protocols and
  their default, `CodableWrapper`, and `LosslessStringConvertible` conformers.
- **`KeyedDecodingContainer.decodeWrapper(_:forKey:)`** and
  **`decodeWrapperIfPresent(_:forKey:)`** for decoding a wrapped value directly
  to its underlying type.

[Unreleased]: https://github.com/strata-lang/swift-serde/compare/0.1.0...HEAD
[0.1.0]: https://github.com/strata-lang/swift-serde/releases/tag/0.1.0
