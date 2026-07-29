/// Property wrapper that encodes/decodes LosslessStringConvertible types as strings.
/// This is useful for deeply nested structures where you want selective string encoding.
///
/// Example:
/// ```swift
/// struct Data: Codable {
///     @StringCodable var id: Int64
///     @StringCodable var count: UInt64
/// }
/// ```
@propertyWrapper
public struct StringCodable<T>: Codable, Equatable, Hashable where T: LosslessStringConvertible & Codable & Hashable & Equatable {
    public var wrappedValue: T

    /**
     Initializes a StringCodable wrapper with a value.

     This is the initializer the `@propertyWrapper` machinery looks for. Without
     it, `@StringCodable var id: Int64` cannot be assigned a default value and
     the synthesized memberwise initializer takes a `StringCodable<Int64>`
     rather than an `Int64`.
     */
    public init(wrappedValue: T) {
        self.wrappedValue = wrappedValue
    }

    /// Convenience initializer without the `wrappedValue` label.
    public init(_ wrappedValue: T) {
        self.wrappedValue = wrappedValue
    }

    public init?(_ wrappedValue: T?) {
        guard let wrappedValue = wrappedValue else {
            return nil
        }
        self.wrappedValue = wrappedValue
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        
        if let stringValue = try? container.decode(String.self) {
            guard let value = T(stringValue) else {
                throw DecodingError.dataCorrupted(
                    DecodingError.Context(
                        codingPath: container.codingPath,
                        debugDescription: "Invalid \(T.self) string: \(stringValue)"
                    )
                )
            }
            self.wrappedValue = value
        }
        else if let nativeValue = try? container.decode(T.self) {
            self.wrappedValue = nativeValue
        }
        else {
            throw DecodingError.typeMismatch(
                T.self,
                DecodingError.Context(
                    codingPath: container.codingPath,
                    debugDescription: "Expected String or \(T.self)"
                )
            )
        }
    }
    
    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(String(describing: wrappedValue))
    }
    
    public static func == (lhs: StringCodable<T>, rhs: StringCodable<T>) -> Bool {
        lhs.wrappedValue == rhs.wrappedValue
    }
    
    public static func == (lhs: StringCodable<T>, rhs: T) -> Bool {
        lhs.wrappedValue == rhs
    }
    
    public static func == (lhs: T, rhs: StringCodable<T>) -> Bool {
        lhs == rhs.wrappedValue
    }
    
    public func hash(into hasher: inout Hasher) {
        hasher.combine(wrappedValue)
    }
}

extension StringCodable: CodableWrapper {
    public typealias WrappedCodable = T
    
    public func unwrap() -> T {
        wrappedValue
    }
}
