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
