/**
 Property wrapper that encodes/decodes Int64 values limited to JavaScript safe integer range.
 JavaScript safe integers are limited to 53-bit precision: -(2^53 - 1) to (2^53 - 1).
 Values outside this range will throw during encoding or decoding.

 The value is encoded as a plain number; the bounds are enforced, not encoded.

 Example:
 ```swift
 struct Payment: Codable {
     @SafeInt var id: Int64
     @SafeInt var count: Int64
 }
 ```

 To bound a value by some other range, use ``Bounded`` with a ``BoundedCodable``
 type of your own.
 */
@propertyWrapper
public struct SafeInt: Codable, Equatable, Hashable {
    /// JavaScript's MAX_SAFE_INTEGER: 2^53 - 1
    public static let maxSafeInteger: Int64 = 9007199254740991

    /// JavaScript's MIN_SAFE_INTEGER: -(2^53 - 1)
    public static let minSafeInteger: Int64 = -9007199254740991

    public var wrappedValue: Int64

    /**
     Initializes a SafeInt with a value.
     Note: This initializer does not validate the range. Validation occurs during encoding/decoding.
     */
    public init(wrappedValue: Int64) {
        self.wrappedValue = wrappedValue
    }

    /// Convenience initializer without the `wrappedValue` label.
    public init(_ wrappedValue: Int64) {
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

    public static func == (lhs: SafeInt, rhs: SafeInt) -> Bool {
        lhs.wrappedValue == rhs.wrappedValue
    }

    public static func == (lhs: SafeInt, rhs: Int64) -> Bool {
        lhs.wrappedValue == rhs
    }

    public static func == (lhs: Int64, rhs: SafeInt) -> Bool {
        lhs == rhs.wrappedValue
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(wrappedValue)
    }
}

extension SafeInt: CodableWrapper {
    public typealias WrappedCodable = Int64

    public func unwrap() -> Int64 {
        wrappedValue
    }
}
