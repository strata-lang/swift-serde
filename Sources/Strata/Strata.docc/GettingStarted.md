# Getting Started with Strata

Learn how to use Strata's wrappers for robust encoding and decoding.

## Overview

Strata provides several wrapper types that enhance Swift's Codable capabilities. This guide will show you how to get started with the most common use cases.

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

## Using StringCodable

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

## Using SafeInt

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

## Next Steps

- Explore the API documentation for ``CodableWrapper``
- Learn about ``CodableDictionaryWrapper`` for dynamic key handling
- See ``KeyedDecodingContainer`` for custom decoding utilities

## Creating Custom Clamped Types

The `Clamped` property wrapper allows you to enforce value constraints at runtime during encoding and decoding. This is particularly useful for ensuring data integrity when working with external APIs or user input.

To create a custom clamped type, conform to the `ClampedCodable` protocol and provide the bounds:

### Example: Percentage

A percentage value clamped between 0.0 and 100.0:

```swift
public struct Percentage: ClampedCodable {
    public typealias Value = Double
    public static let minimum: Double = 0.0
    public static let maximum: Double = 100.0
}

struct Product: Codable {
    @Clamped<Percentage> var discount: Double
}
```

### Example: Positive Integer

A positive integer clamped between 1 and 1000:

```swift
public struct PositiveInt: ClampedCodable {
    public typealias Value = Int
    public static let minimum: Int = 1
    public static let maximum: Int = 1000
}

struct Order: Codable {
    @Clamped<PositiveInt> var quantity: Int
}
```

### Using Built-in Clamped Types

The library provides built-in types for JavaScript safe integers:

```swift
struct Data: Codable {
    @SafeInt var id: Int64           // -(2^53 - 1) to (2^53 - 1)
    @SafeUInt var count: UInt64      // 0 to (2^53 - 1)
}
```

Or use them with the generic wrapper:

```swift
struct Data: Codable {
    @Clamped<SafeInt64> var id: Int64
    @Clamped<SafeUInt64> var count: UInt64
}
```

### How Clamped Works

- **Compile-time bounds**: The minimum and maximum values are defined at compile time via the generic type parameter
- **Runtime validation**: Values are validated during encoding and decoding
- **Compact encoding**: Only the value is encoded, not the bounds
- **Error handling**: Out-of-range values throw appropriate `EncodingError` or `DecodingError`

### Supported Types

You can create clamped types for any type that conforms to `Codable`, `Comparable`, and `Hashable`:

- `Int`, `Int8`, `Int16`, `Int32`, `Int64`
- `UInt`, `UInt8`, `UInt16`, `UInt32`, `UInt64`
- `Float`, `Double`
- Custom types that meet the requirements
