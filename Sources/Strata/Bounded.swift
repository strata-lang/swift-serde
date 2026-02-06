/**
 Protocol that enables creating bounded property wrappers with compile-time defined bounds.
 
 Conforming types must specify an associated `Value` type and static `minimum` and `maximum` values
 that define the valid range. The property wrapper will validate values during encoding/decoding
 and throw errors for out-of-range values.
 
 To create a custom bounded type, conform to this protocol and provide the bounds:
 ```swift
 struct Percentage: BoundedCodable {
     typealias Value = Double
     static let minimum: Double = 0.0
     static let maximum: Double = 100.0
 }
 
 struct Product: Codable {
     @Bounded<Percentage> var discount: Double
 }
 ```
 */
public protocol BoundedCodable {
    /// The underlying value type that will be bounded (must be Codable, Comparable, and Hashable)
    associatedtype Value: Codable & Comparable & Hashable
    
    /// The minimum allowed value
    static var minimum: Value { get }
    
    /// The maximum allowed value
    static var maximum: Value { get }
}

/**
 A generic property wrapper that enforces value constraints based on a `BoundedCodable` conforming type.
 The bounds are defined at compile-time via the generic type parameter, not encoded with each value.
 
 Example:
 ```swift
 struct Data: Codable {
     @Bounded<SafeInt64> var id: Int64
     @Bounded<SafeUInt64> var count: UInt64
 }
 ```
 */
@propertyWrapper
public struct Bounded<T: BoundedCodable>: Codable, Equatable, Hashable {
    public var wrappedValue: T.Value
    
    /**
     Initializes a Bounded wrapper with a value.
     Note: This initializer does not validate the range. Validation occurs during encoding/decoding.
     */
    public init(wrappedValue: T.Value) {
        self.wrappedValue = wrappedValue
    }
    
    /**
     Convenience initializer without the wrappedValue label.
     Note: This initializer does not validate the range. Validation occurs during encoding/decoding.
     */
    public init(_ wrappedValue: T.Value) {
        self.wrappedValue = wrappedValue
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let value = try container.decode(T.Value.self)
        
        guard value >= T.minimum && value <= T.maximum else {
            throw DecodingError.dataCorrupted(
                DecodingError.Context(
                    codingPath: container.codingPath,
                    debugDescription: "Value \(value) is outside JavaScript safe integer range (\(T.minimum) to \(T.maximum))"
                )
            )
        }
        
        self.wrappedValue = value
    }
    
    public func encode(to encoder: Encoder) throws {
        guard wrappedValue >= T.minimum && wrappedValue <= T.maximum else {
            throw EncodingError.invalidValue(
                wrappedValue,
                EncodingError.Context(
                    codingPath: encoder.codingPath,
                    debugDescription: "Value \(wrappedValue) is outside JavaScript safe integer range (\(T.minimum) to \(T.maximum))"
                )
            )
        }
        
        var container = encoder.singleValueContainer()
        try container.encode(wrappedValue)
    }
    
    public static func == (lhs: Bounded<T>, rhs: Bounded<T>) -> Bool {
        lhs.wrappedValue == rhs.wrappedValue
    }
    
    public static func == (lhs: Bounded<T>, rhs: T.Value) -> Bool {
        lhs.wrappedValue == rhs
    }
    
    public static func == (lhs: T.Value, rhs: Bounded<T>) -> Bool {
        lhs == rhs.wrappedValue
    }
    
    public func hash(into hasher: inout Hasher) {
        hasher.combine(wrappedValue)
    }
}

extension Bounded: CodableWrapper {
    public typealias WrappedCodable = T.Value
    
    public func unwrap() -> T.Value {
        wrappedValue
    }
}

// MARK: - Built-in Bounded Types

/// Represents an Int64 value within JavaScript's safe integer range: -(2^53 - 1) to (2^53 - 1)
public struct SafeInt64: BoundedCodable {
    public typealias Value = Int64
    public static let minimum: Int64 = -9007199254740991 // -(2^53 - 1)
    public static let maximum: Int64 = 9007199254740991  // 2^53 - 1
}

/// Represents a UInt64 value within JavaScript's safe integer range: 0 to (2^53 - 1)
public struct SafeUInt64: BoundedCodable {
    public typealias Value = UInt64
    public static let minimum: UInt64 = 0
    public static let maximum: UInt64 = 9007199254740991  // 2^53 - 1
}
