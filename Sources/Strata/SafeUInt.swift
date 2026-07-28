/**
 Property wrapper that encodes/decodes UInt64 values limited to JavaScript safe integer range.
 JavaScript safe integers are limited to 53-bit precision: 0 to (2^53 - 1) for unsigned values.
 Values outside this range will throw during encoding or decoding.

 The value is encoded as a plain number; the bounds are enforced, not encoded.

 Example:
 ```swift
 struct Inventory: Codable {
     @SafeUInt var id: UInt64
     @SafeUInt var count: UInt64
 }
 ```

 To bound a value by some other range, use ``Bounded`` with a ``BoundedCodable``
 type of your own.
 */
@propertyWrapper
public struct SafeUInt: Codable, Equatable, Hashable {
    /// JavaScript's MAX_SAFE_INTEGER for unsigned values: 2^53 - 1
    public static let maxSafeInteger: UInt64 = 9007199254740991

    /// Minimum safe integer for unsigned values: 0
    public static let minSafeInteger: UInt64 = 0

    public var wrappedValue: UInt64

    /**
     Initializes a SafeUInt with a value.
     Note: This initializer does not validate the range. Validation occurs during encoding/decoding.
     */
    public init(wrappedValue: UInt64) {
        self.wrappedValue = wrappedValue
    }

    /// Convenience initializer without the `wrappedValue` label.
    public init(_ wrappedValue: UInt64) {
        self.wrappedValue = wrappedValue
    }

    public init(from decoder: Decoder) throws {
        self.wrappedValue = try decodeBounded(
            from: decoder,
            minimum: Self.minSafeInteger,
            maximum: Self.maxSafeInteger,
            rangeDescription: "JavaScript safe integer range"
        )
    }

    public func encode(to encoder: Encoder) throws {
        try encodeBounded(
            wrappedValue,
            to: encoder,
            minimum: Self.minSafeInteger,
            maximum: Self.maxSafeInteger,
            rangeDescription: "JavaScript safe integer range"
        )
    }

    public static func == (lhs: SafeUInt, rhs: SafeUInt) -> Bool {
        lhs.wrappedValue == rhs.wrappedValue
    }

    public static func == (lhs: SafeUInt, rhs: UInt64) -> Bool {
        lhs.wrappedValue == rhs
    }

    public static func == (lhs: UInt64, rhs: SafeUInt) -> Bool {
        lhs == rhs.wrappedValue
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(wrappedValue)
    }
}

extension SafeUInt: CodableWrapper {
    public typealias WrappedCodable = UInt64

    public func unwrap() -> UInt64 {
        wrappedValue
    }
}
