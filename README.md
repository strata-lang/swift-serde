# Strata

A Swift package for robust decoding and encoding with helpful wrappers.

[![Documentation](https://img.shields.io/badge/docs-github.io-blue)](https://strata-lang.github.io/strata-swift/documentation/strata/)

## Overview

Strata provides a collection of property wrappers and utilities to make Codable types more robust and flexible. It helps you handle common scenarios like:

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

## Documentation

For detailed documentation, tutorials, and API reference, visit:  
**[https://strata-lang.github.io/strata-swift/documentation/strata/](https://strata-lang.github.io/strata-swift/documentation/strata/)**

## Future Enhancements

- Add a configurable option to NOT encode StringCodable wrappers as Strings and use the native type instead. This can enable interoperability with wire formats aside from JSON.
- Add a configurable option to NOT include invalid values in error messages to provide tools to avoid leaking confidential information to error logs.

## License

[Your license here]