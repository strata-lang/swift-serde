# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

While the package is pre-1.0, minor version bumps may contain breaking changes.
See [Versioning](CONTRIBUTING.md#versioning) for details.

## [Unreleased]

### Fixed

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
