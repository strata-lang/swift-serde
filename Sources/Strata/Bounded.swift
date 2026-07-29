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
 struct Percentage: BoundedCodable {
     typealias Value = Double
     static let minimum: Double = 0.0
     static let maximum: Double = 100.0
 }

 struct Product: Codable {
     @Bounded<Percentage> var discount: Double
 }
 ```

 For JavaScript-safe integers, prefer ``SafeInt`` and ``SafeUInt``, which apply
 the same validation without requiring a bounds type.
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
        self.wrappedValue = try decodeBounded(
            from: decoder,
            minimum: T.minimum,
            maximum: T.maximum,
            rangeDescription: "the allowed range"
        )
    }

    public func encode(to encoder: Encoder) throws {
        try encodeBounded(
            wrappedValue,
            to: encoder,
            minimum: T.minimum,
            maximum: T.maximum,
            rangeDescription: "the allowed range"
        )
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

// MARK: - Shared Range Validation

/// Decodes a single value and rejects anything outside `minimum...maximum`.
///
/// Shared by ``Bounded``, ``SafeInt``, and ``SafeUInt`` so the three stay in
/// step. `rangeDescription` names the range in the error message, which is why
/// `SafeInt` can say "JavaScript safe integer range" while a custom `Bounded`
/// bound does not claim to be one.
internal func decodeBounded<Value: Codable & Comparable>(
    from decoder: Decoder,
    minimum: Value,
    maximum: Value,
    rangeDescription: String
) throws -> Value {
    let container = try decoder.singleValueContainer()
    let value = try container.decode(Value.self)

    guard value >= minimum && value <= maximum else {
        throw DecodingError.dataCorrupted(
            DecodingError.Context(
                codingPath: container.codingPath,
                debugDescription: "Value \(value) is outside \(rangeDescription) (\(minimum) to \(maximum))"
            )
        )
    }

    return value
}

/// Encodes a single value, rejecting anything outside `minimum...maximum`.
internal func encodeBounded<Value: Codable & Comparable>(
    _ value: Value,
    to encoder: Encoder,
    minimum: Value,
    maximum: Value,
    rangeDescription: String
) throws {
    guard value >= minimum && value <= maximum else {
        throw EncodingError.invalidValue(
            value,
            EncodingError.Context(
                codingPath: encoder.codingPath,
                debugDescription: "Value \(value) is outside \(rangeDescription) (\(minimum) to \(maximum))"
            )
        )
    }

    var container = encoder.singleValueContainer()
    try container.encode(value)
}
