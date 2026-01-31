// MARK: - Key Coders
// Implementation details - do not use these types directly. Use the public type aliases instead.

/// Internal protocol for customizing dictionary key encoding/decoding behavior.
/// Do not conform to this protocol directly. Use the provided type aliases instead.
public protocol DictionaryKeyCoder {
    associatedtype Key: Hashable & Codable & LosslessStringConvertible
    static func decodeKey<CK: CodingKey>(_ containerKey: KeyedDecodingContainer<CK>.Key, in container: KeyedDecodingContainer<CK>) throws -> Key
}

/// Internal implementation - do not use directly.
public struct DefaultDictionaryKeyCoder: DictionaryKeyCoder {
    public typealias Key = String
    
    public static func decodeKey<CK: CodingKey>(_ containerKey: KeyedDecodingContainer<CK>.Key, in container: KeyedDecodingContainer<CK>) throws -> Key {
        containerKey.stringValue
    }
}

/// Internal implementation - do not use directly.
public struct LosslessStringConvertibleDictionaryKeyCoder<
    K: Hashable & Codable & LosslessStringConvertible
>: DictionaryKeyCoder {
    public typealias Key = K
    
    public static func decodeKey<CK: CodingKey>(_ containerKey: KeyedDecodingContainer<CK>.Key, in container: KeyedDecodingContainer<CK>) throws -> Key {
        guard let decodedKey = Key(containerKey.stringValue) else {
            throw DecodingError.dataCorruptedError(
                forKey: containerKey,
                in: container,
                debugDescription: "Invalid \(K.self) key: \(containerKey.stringValue)"
            )
        }
        return decodedKey
    }
}

// MARK: - Value Coders
// Implementation details - do not use these types directly. Use the public type aliases instead.

/// Internal protocol for customizing dictionary value encoding/decoding behavior.
/// Do not conform to this protocol directly. Use the provided type aliases instead.
public protocol DictionaryValueCoder {
    associatedtype Value: Codable
    static func decodeValue<CK: CodingKey>(_ containerKey: KeyedDecodingContainer<CK>.Key, in container: KeyedDecodingContainer<CK>) throws -> Value
    
    static func encode<CK: CodingKey>(
        _ value: Value,
        forKey key: KeyedEncodingContainer<CK>.Key,
        in container: inout KeyedEncodingContainer<CK>
    ) throws
}

/// Internal implementation - do not use directly.
public struct DefaultDictionaryValueCoder<V: Codable>: DictionaryValueCoder {
    public typealias Value = V
    
    public static func decodeValue<CK: CodingKey>(_ containerKey: KeyedDecodingContainer<CK>.Key, in container: KeyedDecodingContainer<CK>) throws -> Value {
        try container.decode(Value.self, forKey: containerKey)
    }
    
    public static func encode<CK: CodingKey>(
        _ value: Value,
        forKey key: KeyedEncodingContainer<CK>.Key,
        in container: inout KeyedEncodingContainer<CK>
    ) throws {
        try container.encode(value, forKey: key)
    }
}

/// Internal implementation - do not use directly.
public struct LosslessStringConvertibleDictionaryValueCoder<V: Codable & LosslessStringConvertible>: DictionaryValueCoder {
    public typealias Value = V
    
    public static func decodeValue<CK: CodingKey>(_ containerKey: KeyedDecodingContainer<CK>.Key, in container: KeyedDecodingContainer<CK>) throws -> Value {
        
        if let stringValue = try? container.decode(String.self, forKey: containerKey) {
            guard let value = Value(stringValue) else {
                throw DecodingError.dataCorrupted(
                    DecodingError.Context(
                        codingPath: container.codingPath + [containerKey],
                        debugDescription: "Invalid \(Value.self) string: \(stringValue)"
                    )
                )
            }
            return value
        }
        else if let nativeValue = try? container.decode(Value.self, forKey: containerKey) {
            return nativeValue
        }
        else {
            throw DecodingError.typeMismatch(
                Value.self,
                DecodingError.Context(
                    codingPath: container.codingPath + [containerKey],
                    debugDescription: "Expected String or \(Value.self)"
                )
            )
        }
    }
    
    public static func encode<CK: CodingKey>(
        _ value: Value,
        forKey key: KeyedEncodingContainer<CK>.Key,
        in container: inout KeyedEncodingContainer<CK>
    ) throws {
        try container.encode(String(value), forKey: key)
    }
}

// MARK: - Dictionary Wrappers

/// Internal implementation of a dictionary wrapper with configurable key and value encoding strategies.
/// Users should use the public type aliases instead of this type directly.
public struct CodableDictionaryWrapper<
    KeyCoder: DictionaryKeyCoder,
    ValueCoder: DictionaryValueCoder
>: Codable, CodableWrapper {
    public typealias Key = KeyCoder.Key
    public typealias Value = ValueCoder.Value
    
    private let wrappedValue: [Key: Value]
    
    public init(_ value: [Key: Value]) {
        self.wrappedValue = value
    }
    
    public init?(_ value: [Key: Value]?) {
        guard let value = value else {
            return nil
        }
        self.wrappedValue = value
    }
    
    public func unwrap() -> [Key: Value] {
        wrappedValue
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DynamicCodingKey.self)
        var dict: [Key: Value] = [:]
        let allKeys = container.allKeys
        dict.reserveCapacity(allKeys.count)
        for containerKey in allKeys {
            let decodedKey = try KeyCoder.decodeKey(containerKey, in: container)
            let decodedValue = try ValueCoder.decodeValue(containerKey, in: container)
            dict[decodedKey] = decodedValue
        }
        self.wrappedValue = dict
    }
    
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: DynamicCodingKey.self)
        for (key, value) in self.wrappedValue {
            let codingKey = DynamicCodingKey(key)
            try ValueCoder.encode(value, forKey: codingKey, in: &container)
        }
    }
}

extension CodableDictionaryWrapper: Equatable where Value: Equatable {
    public static func == (lhs: CodableDictionaryWrapper<KeyCoder, ValueCoder>, rhs: CodableDictionaryWrapper<KeyCoder, ValueCoder>) -> Bool {
        lhs.wrappedValue == rhs.wrappedValue
    }
}

/**
 A type alias for dictionaries with `LosslessStringConvertible` keys that are encoded/decoded as strings.
 
 This wrapper allows you to use types like `Int64`, `Bool`, or other `LosslessStringConvertible` types
 as dictionary keys in JSON. Since JSON only supports string keys, these types are automatically
 converted to/from strings during encoding and decoding.
 
 Example:
 ```swift
 struct Data: Codable {
     let userScores: [Int64: String]
     
     init(from decoder: Decoder) throws {
         let container = try decoder.container(keyedBy: CodingKeys.self)
         self.userScores = try container.decodeWrapper(
             DictionaryWithStringCodableKeys<Int64, String>.self,
             forKey: .userScores
         )
     }
     
     func encode(to encoder: Encoder) throws {
         var container = encoder.container(keyedBy: CodingKeys.self)
         try container.encode(
             DictionaryWithStringCodableKeys(userScores),
             forKey: .userScores
         )
     }
 }
 ```
 
 Encodes to JSON:
 ```json
 {"userScores": {"100": "Alice", "200": "Bob"}}
 ```
 */
public typealias DictionaryWithStringCodableKeys<
    K: Hashable & Codable & LosslessStringConvertible,
    V: Codable
> = CodableDictionaryWrapper<
    LosslessStringConvertibleDictionaryKeyCoder<K>,
    DefaultDictionaryValueCoder<V>
>

/**
 A type alias for dictionaries with `LosslessStringConvertible` values that are encoded/decoded as strings.
 
 This wrapper encodes dictionary values as JSON strings instead of their native types. This is useful
 for preserving precision of large integers or ensuring consistent string representation.
 
 Example:
 ```swift
 struct Data: Codable {
     let prices: [String: Int64]
     
     init(from decoder: Decoder) throws {
         let container = try decoder.container(keyedBy: CodingKeys.self)
         self.prices = try container.decodeWrapper(
             DictionaryWithStringCodableValues<Int64>.self,
             forKey: .prices
         )
     }
     
     func encode(to encoder: Encoder) throws {
         var container = encoder.container(keyedBy: CodingKeys.self)
         try container.encode(
             DictionaryWithStringCodableValues(prices),
             forKey: .prices
         )
     }
 }
 ```
 
 Encodes to JSON:
 ```json
 {"prices": {"item1": "9223372036854775807", "item2": "100"}}
 ```
 */
public typealias DictionaryWithStringCodableValues<
    V: Codable & LosslessStringConvertible
> = CodableDictionaryWrapper<
    DefaultDictionaryKeyCoder,
    LosslessStringConvertibleDictionaryValueCoder<V>
>

/**
 A type alias for dictionaries where both keys and values are `LosslessStringConvertible` and encoded/decoded as strings.
 
 This combines the behavior of `DictionaryWithStringCodableKeys` and `DictionaryWithStringCodableValues`,
 encoding both keys and values as JSON strings.
 
 Example:
 ```swift
 struct Data: Codable {
     let mapping: [Int64: Int64]
     
     init(from decoder: Decoder) throws {
         let container = try decoder.container(keyedBy: CodingKeys.self)
         self.mapping = try container.decodeWrapper(
             DictionaryWithStringCodableKeysAndValues<Int64, Int64>.self,
             forKey: .mapping
         )
     }
     
     func encode(to encoder: Encoder) throws {
         var container = encoder.container(keyedBy: CodingKeys.self)
         try container.encode(
             DictionaryWithStringCodableKeysAndValues(mapping),
             forKey: .mapping
         )
     }
 }
 ```
 
 Encodes to JSON:
 ```json
 {"mapping": {"100": "200", "300": "400"}}
 ```
 */
public typealias DictionaryWithStringCodableKeysAndValues<
    K: Hashable & Codable & LosslessStringConvertible,
    V: Codable & LosslessStringConvertible
> = CodableDictionaryWrapper<
    LosslessStringConvertibleDictionaryKeyCoder<K>,
    LosslessStringConvertibleDictionaryValueCoder<V>
>
