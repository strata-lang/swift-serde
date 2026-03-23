# Strata

A Swift package for robust decoding and encoding with helpful wrappers, and high-performance RFC 3339 date and time types.

[![Documentation](https://img.shields.io/badge/docs-github.io-blue)](https://strata-lang.github.io/strata-swift/documentation/strata/)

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
    .package(url: "https://github.com/strata-lang/strata-swift.git", from: "1.0.0")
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

Strata provides RFC 3339 date and time types that are `Sendable`, `Hashable`, and `Comparable`. `DateTime`, `GregorianDate`, and `Time` also conform to `Codable`, encoding as RFC 3339 strings. They parse and format directly on UTF-8 bytes with no dependency on `DateFormatter` or `Calendar`.

```swift
import Strata

// Parse an RFC 3339 date-time
let dt = try DateTime("2024-01-15T14:30:00+05:30")
dt.year           // 2024
dt.offsetSeconds  // 19800
dt.foundationDate // Foundation Date at 2024-01-15T09:00:00Z

// Date-only and time-only
let date = try GregorianDate("2024-01-15")
let time = try Time("14:30:00.123Z")

// Use directly in Codable structs
struct Event: Codable {
    let name: String
    let created: DateTime
    let date: GregorianDate
}
```

### Using StringCodable

The `StringCodable` wrapper encodes and decodes values as strings, which is useful for maintaining precision with large numbers in JSON:

```swift
import Strata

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
        try container.encodeWrapper(StringCodable(wrappedValue: id), forKey: .id)
        try container.encodeWrapper(StringCodable(wrappedValue: balance), forKey: .balance)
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

- **`DateTime`** - RFC 3339 date-time with timezone offset and nanosecond precision
- **`GregorianDate`** - RFC 3339 date (`YYYY-MM-DD`) with no time or timezone
- **`Time`** - RFC 3339 time (`HH:MM:SS[.frac](Z|±HH:MM)`) with timezone offset
- **`Timestamp`** - Unix epoch seconds + nanoseconds (protobuf-compatible)
- **`FractionalSecondsPolicy`** - Controls fractional second formatting (`.never`, `.ifNeeded`, `.always(digits:)`)

### Wrapper Types

- **`CodableWrapper`** - Protocol for types that wrap other codable values
- **`StringCodable`** - Wraps `LosslessStringConvertible` types to encode/decode as strings
- **`SafeInt`** - Wraps `Int64` values with JavaScript safe integer range validation

### Dictionary Wrappers

- **`CodableDictionaryWrapper`** - Handle dictionaries with dynamic keys

### Decoding Utilities

- **`KeyedDecodingContainer`** - Extensions for custom decoding behaviors
- **`DynamicCodingKey`** - Support for dynamic coding keys

### Error Handling

- Enhanced `DecodingError` types for better error messages

## Performance

Strata's date-time parser operates directly on UTF-8 bytes with no heap allocation, `Calendar`, or ICU dependency. Benchmarks compare against Foundation's `DateFormatter` and `ISO8601FormatStyle` parsing 8 representative RFC 3339 strings (with and without fractional seconds and timezone offsets).

### Parsing

| Method | Time/iter | Speedup |
|--------|-----------|---------|
| **DateTime (Strata)** | **167 ns** | — |
| ISO8601FormatStyle (try both) | 4.53 µs | 27x slower |
| DateFormatter (try both) | 315.51 µs | 1,890x slower |

### Formatting

| Method | Time/iter | Speedup |
|--------|-----------|---------|
| **DateTime.description (Strata)** | **510 ns** | — |
| Date.formatted(iso8601) | 1.40 µs | 2.7x slower |
| DateFormatter.string(from:) | 8.51 µs | 16.7x slower |

> Measured on Apple M3 Pro (36 GB RAM), macOS 26.2, Swift 6.2.3, release build (`swift run -c release Benchmarks`). Median of 5 samples, 100,000 iterations each.

To run the benchmarks yourself:

```sh
swift run -c release Benchmarks
```

## Documentation

For detailed documentation, tutorials, and API reference, visit:  
**[https://strata-lang.github.io/strata-swift/documentation/strata/](https://strata-lang.github.io/strata-swift/documentation/strata/)**

## Future Enhancements

- Add a configurable option to NOT encode StringCodable wrappers as Strings and use the native type instead. This can enable interoperability with wire formats aside from JSON.
- Add a configurable option to NOT include invalid values in error messages to provide tools to avoid leaking confidential information to error logs.

## License

[Your license here]