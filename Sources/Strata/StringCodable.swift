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
    typealias Wrapped = T
    
    public var wrappedValue: T
    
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
        if let string = try? container.decode(String.self), let value = T(string) {
            wrappedValue = value
        } else {
            wrappedValue = try container.decode(T.self)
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
    
    public static func wrap(_ wrappedCodable: T) -> StringCodable<T> {
        .init(wrappedCodable)
    }
}
