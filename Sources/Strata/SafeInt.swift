/**
 Property wrapper that encodes/decodes Int64 values limited to JavaScript safe integer range.
 JavaScript safe integers are limited to 53-bit precision: -(2^53 - 1) to (2^53 - 1).
 Values outside this range will throw a `.dataCorrupted` error during encoding or decoding.
 
 Example:
 ```swift
 struct Data: Codable {
     @SafeInt var id: Int64
     @SafeInt var count: Int64
 }
 ```
 */
@propertyWrapper
public struct SafeInt: Codable, Equatable, Hashable {
    /// JavaScript's MAX_SAFE_INTEGER: 2^53 - 1
    public static let maxSafeInteger: Int64 = 9007199254740991
    
    /// JavaScript's MIN_SAFE_INTEGER: -(2^53 - 1)
    public static let minSafeInteger: Int64 = -9007199254740991
    
    public var wrappedValue: Int64
    
    /**
     Initializes a SafeInt from an Int64 value.
     Note: This initializer does not validate the range. Use this only when you're certain
     the value is within the safe range, or use it with encoding/decoding which will validate.
     */
    public init(_ wrappedValue: Int64) {
        self.wrappedValue = wrappedValue
    }
    
    public init?(_ wrappedValue: Int64?) {
        guard let wrappedValue = wrappedValue else {
            return nil
        }
        self.init(wrappedValue)
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let value = try container.decode(Int64.self)
        
        guard value >= Self.minSafeInteger && value <= Self.maxSafeInteger else {
            throw DecodingError.dataCorrupted(
                DecodingError.Context(
                    codingPath: container.codingPath,
                    debugDescription: "Value \(value) is outside JavaScript safe integer range (\(Self.minSafeInteger) to \(Self.maxSafeInteger))"
                )
            )
        }
        
        self.wrappedValue = value
    }
    
    public func encode(to encoder: Encoder) throws {
        guard wrappedValue >= Self.minSafeInteger && wrappedValue <= Self.maxSafeInteger else {
            throw EncodingError.invalidValue(
                wrappedValue,
                EncodingError.Context(
                    codingPath: encoder.codingPath,
                    debugDescription: "Value \(wrappedValue) is outside JavaScript safe integer range (\(Self.minSafeInteger) to \(Self.maxSafeInteger))"
                )
            )
        }
        
        var container = encoder.singleValueContainer()
        try container.encode(wrappedValue)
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
