# Getting Started with Strata

Learn how to use Strata's wrappers for robust encoding and decoding.

## Overview

Strata provides several wrapper types that enhance Swift's Codable capabilities. This guide will show you how to get started with the most common use cases.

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

## Date & Time

Strata provides RFC 3339 date and time types that parse, format, and round-trip without relying on `DateFormatter` or `Calendar`. All types are `Sendable`, `Hashable`, and `Comparable`. `DateTimeOffset`, `DateTime`, `GregorianDate`, `Time`, and `Timestamp` also conform to `Codable`, encoding as RFC 3339 strings.

### DateTimeOffset

A full RFC 3339 date-time with timezone offset:

```swift
import Strata

let dt = try DateTimeOffset("2024-01-15T14:30:00+05:30")
dt.year           // 2024
dt.hour           // 14
dt.offsetSeconds  // 19800
dt.foundationDate // Foundation Date at 2024-01-15T09:00:00Z
print(dt)         // "2024-01-15T14:30:00+05:30"
```

Create from components or from a Foundation `Date`:

```swift
let dt = try DateTimeOffset(year: 2024, month: 6, day: 15, hour: 14, minute: 30, second: 0)
let dt = try DateTimeOffset(Foundation.Date()) // current time in UTC
```

### DateTime

A date and time of day with no offset or zone: a wall-clock reading, such as an appointment at 09:00 in a place the value doesn't name. A trailing `Z` or offset is rejected, so a `DateTimeOffset` string can't be read as a `DateTime` by accident:

```swift
let dt = try DateTime("2027-03-14T09:00:00")
dt.date  // GregorianDate 2027-03-14
dt.time  // Time 09:00:00
print(dt) // "2027-03-14T09:00:00"

try DateTime("2027-03-14T09:00:00Z")    // throws DateTimeParseError.offsetNotAllowed
try dt.withOffset(seconds: 3600)        // DateTimeOffset 2027-03-14T09:00:00+01:00
```

### DateTime

A date and time of day with no offset or zone: a wall-clock reading, such as an appointment at 09:00 in a place the value doesn't name. A trailing `Z` or offset is rejected, so a `DateTimeOffset` string can't be read as a `DateTime` by accident:

```swift
let dt = try DateTime("2027-03-14T09:00:00")
dt.date  // GregorianDate 2027-03-14
dt.time  // Time 09:00:00
print(dt) // "2027-03-14T09:00:00"

try DateTime("2027-03-14T09:00:00Z")    // throws DateTimeParseError.offsetNotAllowed
try dt.withOffset(seconds: 3600)        // DateTimeOffset 2027-03-14T09:00:00+01:00
```

### GregorianDate

A calendar date with no time or timezone:

```swift
let date = try GregorianDate("2024-01-15")
date.year  // 2024
date.month // 1
date.day   // 15
```

### Time

A time of day with no date and no offset, such as the hour a shop opens. A trailing `Z` or offset, and second 60, are rejected:

```swift
let time = try Time("14:30:00.123")
time.hour       // 14
time.nanosecond // 123_000_000
print(time)     // "14:30:00.123"
```

### Codable Support

All date/time types encode and decode as RFC 3339 strings:

```swift
struct Event: Codable {
    let name: String
    let created: DateTimeOffset
    let date: GregorianDate
}

let json = #"{"name":"launch","created":"2024-01-15T08:30:00Z","date":"2024-01-15"}"#
let event = try JSONDecoder().decode(Event.self, from: json.data(using: .utf8)!)
```

### Comparing Instants

`DateTimeOffset` uses component-based equality — two values with different offsets are not equal even if they represent the same instant. Use `isSameInstant(as:)` to compare by instant:

```swift
let india = try DateTimeOffset("2024-01-15T14:30:00+05:30")
let utc   = try DateTimeOffset("2024-01-15T09:00:00Z")
india == utc                 // false (different components)
india.isSameInstant(as: utc) // true  (same point in time)
```

You can also compare timestamps directly:

```swift
india.timestamp == utc.timestamp // true
```

### Timestamp

An instant: seconds and nanoseconds since the Unix epoch, modeled after Protocol Buffers' `google.protobuf.Timestamp`. In JSON it is an RFC 3339 string. Decoding accepts any offset and keeps only the instant; encoding writes UTC with `Z` and only the fractional digits the value needs, as `DateTimeOffset` does.

```swift
let ts = try Timestamp(seconds: 1_705_276_800, nanoseconds: 123_456_789)
ts.foundationDate // Foundation Date equivalent
print(ts)         // "2024-01-15T00:00:00.123456789Z"

let parsed = try Timestamp("2024-06-15T08:00:00+02:00")
print(parsed)     // "2024-06-15T06:00:00Z"
```

Use `Timestamp` for a point in time, such as when a record was created. Use `DateTimeOffset` when the offset the value was written with matters.

## Using StringCodable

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

Wrapped properties accept default values too:

```swift
struct Settings: Codable {
    @StringCodable var retries: Int64 = 3
}
```

If you need finer control — mixing wrapped and unwrapped properties, or applying a wrapper only on decode — write the conformance by hand and use ``Swift/KeyedDecodingContainer/decodeWrapper(_:forKey:)``:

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

## Using SafeInt and SafeUInt

The `SafeInt` and `SafeUInt` wrappers ensure integer values stay within JavaScript's safe integer range:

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
- See ``Swift/KeyedDecodingContainer`` for custom decoding utilities

## Creating Custom Bounded Types

The `Bounded` property wrapper allows you to enforce value constraints at runtime during encoding and decoding. This is particularly useful for ensuring data integrity when working with external APIs or user input.

To create a custom bounded type, conform to the `BoundedCodable` protocol and provide the bounds:

### Example: Positive Integer

A positive integer bounded between 1 and 1000:

```swift
public struct PositiveInt: BoundedCodable {
    public typealias Value = Int
    public static let minimum: Int = 1
    public static let maximum: Int = 1000
}

struct Order: Codable {
    @Bounded<PositiveInt> var quantity: Int
}
```

### Using Built-in Bounded Types

The library provides built-in types for JavaScript safe integers:

```swift
struct Account: Codable {
    @SafeInt var id: Int64           // -(2^53 - 1) to (2^53 - 1)
    @SafeUInt var count: UInt64      // 0 to (2^53 - 1)
}
```

`SafeInt` and `SafeUInt` are standalone wrappers, so there is no bounds type to
name. Their limits are available as static constants:

```swift
SafeInt.minSafeInteger   // -9007199254740991
SafeInt.maxSafeInteger   //  9007199254740991
SafeUInt.minSafeInteger  //  0
SafeUInt.maxSafeInteger  //  9007199254740991
```

For any other range, use ``Bounded`` with a ``BoundedCodable`` type of your own,
as shown above.

### How Bounded Works

- **Compile-time bounds**: The minimum and maximum values are defined at compile time via the generic type parameter
- **Runtime validation**: Values are validated during encoding and decoding
- **Compact encoding**: Only the value is encoded, not the bounds
- **Error handling**: Out-of-range values throw appropriate `EncodingError` or `DecodingError`

### Supported Types

You can create bounded types for any type that conforms to `Codable`, `Comparable`, and `Hashable`:

- `Int`, `Int8`, `Int16`, `Int32`, `Int64`
- `UInt`, `UInt8`, `UInt16`, `UInt32`, `UInt64`
- `Float`, `Double`
- Custom types that meet the requirements
