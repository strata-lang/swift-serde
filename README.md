# Strata

A Swift package with Codable extensions, and high-performance RFC 3339 date and time types.

[![CI](https://github.com/strata-lang/swift-serde/actions/workflows/ci.yml/badge.svg)](https://github.com/strata-lang/swift-serde/actions/workflows/ci.yml)
[![Documentation](https://img.shields.io/badge/docs-github.io-blue)](https://strata-lang.github.io/swift-serde/documentation/strata/)
[![Swift 6.0+](https://img.shields.io/badge/swift-6.0%2B-orange.svg)](https://swift.org)
[![Platforms](https://img.shields.io/badge/platforms-macOS%20%7C%20iOS%20%7C%20tvOS%20%7C%20watchOS%20%7C%20visionOS%20%7C%20Linux-lightgrey.svg)](#installation)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

> The repository is named `swift-serde`; the library and module it vends are
> named `Strata`, so you `import Strata`.

## Overview

Strata provides a collection of property wrappers, utilities, and value types to make working with `Codable` more robust and flexible. It helps you handle common scenarios like:

- **Parsing and formatting RFC 3339 dates and times** with nanosecond precision and full timezone offset support
- **Encoding numeric values as strings** for compatibility with systems that don't support large integers
- **Safely handling integers** that exceed JavaScript's safe integer range
- **Validating and transforming values** during decoding
- **Providing custom decoding behaviors** for edge cases

The package is designed to work seamlessly with Swift's `Codable` protocol while adding powerful transformation capabilities.

## Installation

Add Strata to your `Package.swift` dependencies:

```swift
dependencies: [
    .package(url: "https://github.com/strata-lang/swift-serde.git", from: "0.1.0")
]
```

Then add it to your target:

```swift
.target(
    name: "YourTarget",
    dependencies: ["Strata"]
)
```

## Quick Start

### Date & Time

Strata provides RFC 3339 date and time types that are `Sendable`, `Hashable`, and `Comparable`. `DateTimeOffset`, `DateTime`, `GregorianDate`, `Time`, and `Timestamp` also conform to `Codable`, encoding as RFC 3339 strings. They parse and format directly on UTF-8 bytes with no dependency on `DateFormatter` or `Calendar`.

```swift
import Strata

// Parse an RFC 3339 date-time
let dt = try DateTimeOffset("2024-01-15T14:30:00+05:30")
dt.year           // 2024
dt.offsetSeconds  // 19800
dt.foundationDate // Foundation Date at 2024-01-15T09:00:00Z

// Date-only, time-only, and date-time without an offset
let date = try GregorianDate("2024-01-15")
let time = try Time("14:30:00.123")
let startsAt = try DateTime("2027-03-14T09:00:00")

// Use directly in Codable structs
struct Event: Codable {
    let name: String
    let created: DateTimeOffset
    let date: GregorianDate
}
```

### Using StringCodable

The `StringCodable` wrapper encodes and decodes values as strings, which is useful for maintaining precision with large numbers in JSON. Use it as a property wrapper and let Swift synthesize the rest:

```swift
import Strata

struct User: Codable {
    @StringCodable var id: Int64
    @StringCodable var balance: Double
}

let user = User(id: 9007199254740993, balance: 1.5)
String(data: try JSONEncoder().encode(user), encoding: .utf8)
// {"id":"9007199254740993","balance":"1.5"}
```

If you need finer control — mixing wrapped and unwrapped properties, or applying a wrapper only on decode — write the conformance by hand and use `decodeWrapper(_:forKey:)`:

```swift
struct User: Codable {
    let id: Int64
    let balance: Double

    enum CodingKeys: String, CodingKey {
        case id, balance
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        // Decode as string, get typed value
        self.id = try container.decodeWrapper(StringCodable<Int64>.self, forKey: .id)
        self.balance = try container.decodeWrapper(StringCodable<Double>.self, forKey: .balance)
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        // Encode as string
        try container.encode(StringCodable(id), forKey: .id)
        try container.encode(StringCodable(balance), forKey: .balance)
    }
}
```

### Using SafeInt

The `SafeInt` wrapper ensures integer values stay within JavaScript's safe integer range:

```swift
struct Transaction: Codable {
    let amount: Int64
    
    enum CodingKeys: String, CodingKey {
        case amount
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        // Validates the value is within JavaScript safe integer range
        self.amount = try container.decodeWrapper(SafeInt.self, forKey: .amount)
    }
}
```

## Features

### Date & Time

- **`DateTimeOffset`** - RFC 3339 date-time with timezone offset and nanosecond precision
- **`DateTime`** - Date and time of day (`YYYY-MM-DDTHH:MM:SS[.frac]`) with no offset or zone
- **`GregorianDate`** - RFC 3339 date (`YYYY-MM-DD`) with no time or timezone
- **`Time`** - Time of day (`HH:MM:SS[.frac]`) with no date or offset
- **`Timestamp`** - An instant as Unix epoch seconds + nanoseconds (protobuf-compatible); `Codable` as RFC 3339 in UTC, with ProtoJSON's 0, 3, 6, or 9 fraction digits
- **`FractionalSecondsPolicy`** - Controls fractional second formatting (`.never`, `.ifNeeded`, `.ifNeededInGroupsOfThree`, `.always(digits:)`)
- **`LeapSecondPolicy`** - Whether `DateTimeOffset` and `Timestamp` parsing accepts second 60 (`.reject`, the default, or `.accept`; set `CodingUserInfoKey.strataLeapSecondPolicy` for `Codable`)

### Wrapper Types

- **`CodableWrapper`** - Protocol for types that wrap other codable values
- **`StringCodable`** - Wraps `LosslessStringConvertible` types to encode/decode as strings
- **`Indirect`** - Property wrapper enabling recursive value types
- **`Bytes`** - Lenient base64 wrapper over `Data`

### Bounded Integers

- **`Bounded`** - Range-validated numeric wrapper
- **`SafeInt`** / **`SafeUInt`** - Integer wrappers validated against JavaScript's safe integer range
- **`BoundedCodable`** - Protocol for defining custom bounds

### Dictionary Wrappers

- **`CodableDictionaryWrapper`** - Handle dictionaries with dynamic keys
- **`DictionaryWithCodableWrapperKeys`** / **`...Values`** / **`...KeysAndValues`** - Convenience aliases for wrapped dictionaries
- **`DictionaryKeyCoder`** / **`DictionaryValueCoder`** - Protocols for customizing how dictionary keys and values are coded

### Decoding Utilities

- **`KeyedDecodingContainer.decodeWrapper(_:forKey:)`** - Decode a wrapped value directly to its underlying type
- **`KeyedDecodingContainer.decodeWrapperIfPresent(_:forKey:)`** - The optional-returning variant

## Performance

Strata's date-time parser operates directly on UTF-8 bytes with no heap allocation, `Calendar`, or ICU dependency. Benchmarks compare against Foundation's `DateFormatter` and `ISO8601FormatStyle` parsing 8 representative RFC 3339 strings (with and without fractional seconds and timezone offsets).

### Parsing

| Method | Time/iter | Speedup |
|--------|-----------|---------|
| **DateTimeOffset (Strata)** | **167 ns** | — |
| ISO8601FormatStyle (try both) | 4.53 µs | 27x slower |
| DateFormatter (try both) | 315.51 µs | 1,890x slower |

### Formatting

| Method | Time/iter | Speedup |
|--------|-----------|---------|
| **DateTimeOffset.description (Strata)** | **510 ns** | — |
| Date.formatted(iso8601) | 1.40 µs | 2.7x slower |
| DateFormatter.string(from:) | 8.51 µs | 16.7x slower |

> Measured on Apple M3 Pro (36 GB RAM), macOS 26.2, Swift 6.2.3, release build (`swift run -c release Benchmarks`). Median of 5 samples, 100,000 iterations each.

To run the benchmarks yourself:

```sh
swift run -c release Benchmarks
```

## Documentation

For detailed documentation, tutorials, and API reference, visit:  
**[https://strata-lang.github.io/swift-serde/documentation/strata/](https://strata-lang.github.io/swift-serde/documentation/strata/)**

To build the documentation locally, see [DOCS.md](DOCS.md).

## Roadmap

- Add a configurable option to NOT encode StringCodable wrappers as Strings and use the native type instead. This can enable interoperability with wire formats aside from JSON.
- Add a configurable option to NOT include invalid values in error messages to provide tools to avoid leaking confidential information to error logs.

Both are breaking changes to encoding behavior and are the main reason the
package is still pre-1.0.

## Versioning

Strata follows [Semantic Versioning](https://semver.org/spec/v2.0.0.html). While
the version is below 1.0, minor version bumps may contain breaking changes; patch
releases will not. See [CHANGELOG.md](CHANGELOG.md) for release notes.

## Contributing

Contributions are welcome. Strata is a small, focused package, so **please open
an issue to discuss changes to public API before writing code** — see
[CONTRIBUTING.md](CONTRIBUTING.md) for the details, and
[CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md) for community expectations.

To report a security vulnerability, please follow [SECURITY.md](SECURITY.md)
rather than opening a public issue.

## License

Strata is available under the MIT License. See [LICENSE](LICENSE) for the full
text.
