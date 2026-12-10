/**
 A protocol for types that wrap other codable values.
 
 Types conforming to `CodableWrapper` provide a mechanism to transform values during
 encoding and decoding. This is useful for applying transformations (like encoding
 values as strings) while maintaining type safety.
 
 The protocol requires:
 - An associated type `WrappedCodable` representing the underlying value type
 - An initializer that wraps a value
 - An `unwrap()` method that extracts the underlying value
 
 Common conformers include:
 - `StringCodable`: Wraps `LosslessStringConvertible` types to encode/decode as strings
 - `SafeInt`: Wraps `Int64` values with JavaScript safe integer range validation
 - `Bytes`: Wraps `Data` as a base64 string, decoding the standard and URL-safe alphabets
 - Collection types (`Optional`, `Array`, `Set`, `Dictionary`) automatically conform when their elements conform
 
 Example:
 ```swift
 struct MyData: Codable {
     let id: Int64

     enum CodingKeys: String, CodingKey {
         case id
     }

     init(from decoder: Decoder) throws {
         let container = try decoder.container(keyedBy: CodingKeys.self)
         // Decode using StringCodable wrapper and automatically unwrap
         self.id = try container.decodeWrapper(StringCodable<Int64>.self, forKey: .id)
     }
     
     func encode(to encoder: Encoder) throws {
         var container = encoder.container(keyedBy: CodingKeys.self)
         // Wrap the value before encoding
         try container.encode(StringCodable(id), forKey: .id)
     }
 }
 ```
 */
public protocol CodableWrapper {
    associatedtype WrappedCodable
    init(_ wrappedCodable: WrappedCodable)
    func unwrap() -> WrappedCodable
}

extension CodableWrapper {
    public init?(_ wrappedCodable: WrappedCodable?) {
        guard let wrappedCodable = wrappedCodable else {
            return nil
        }
        self.init(wrappedCodable)
    }
}

extension Optional: CodableWrapper where Wrapped: CodableWrapper {
    public typealias WrappedCodable = Wrapped.WrappedCodable?
    
    public init(_ wrappedCodable: WrappedCodable) {
        self = wrappedCodable.map { Wrapped($0) }
    }
    
    public func unwrap() -> WrappedCodable {
        return self?.unwrap()
    }
}

extension Array: CodableWrapper where Element: CodableWrapper {
    public typealias WrappedCodable = [Element.WrappedCodable]
    
    public init(_ wrappedCodable: WrappedCodable) {
        self = wrappedCodable.map { Element($0) }
    }
    
    public func unwrap() -> [Element.WrappedCodable] {
        return map { $0.unwrap() }
    }
}

extension Set: CodableWrapper where Element: CodableWrapper, Element.WrappedCodable: Hashable {
    public typealias WrappedCodable = Set<Element.WrappedCodable>
    
    public init(_ wrappedCodable: Set<Element.WrappedCodable>) {
        self = .init(wrappedCodable.map { Element($0) })
    }
    
    public func unwrap() -> WrappedCodable {
        .init(map { $0.unwrap() })
    }
}

extension Dictionary: CodableWrapper where Value: CodableWrapper {
    public typealias WrappedCodable = [Key: Value.WrappedCodable]
    
    public init(_ wrappedCodable: WrappedCodable) {
        self = wrappedCodable.mapValues { Value($0) }
    }
    
    public func unwrap() -> WrappedCodable {
        mapValues { $0.unwrap() }
    }
}
