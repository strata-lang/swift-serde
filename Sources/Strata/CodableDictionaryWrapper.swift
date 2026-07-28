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

// MARK: - CodableWrapper Support

/// Internal implementation - do not use directly.
public struct CodableWrapperDictionaryKeyCoder<
    W: CodableWrapper & Codable
>: DictionaryKeyCoder where W.WrappedCodable: Hashable & Codable & LosslessStringConvertible {
    public typealias Key = W.WrappedCodable
    
    public static func decodeKey<CK: CodingKey>(_ containerKey: KeyedDecodingContainer<CK>.Key, in container: KeyedDecodingContainer<CK>) throws -> Key {
        // For dictionary keys, we parse the string key directly using LosslessStringConvertible
        // rather than decoding through the wrapper, because JSON keys are always strings
        guard let decodedKey = Key(containerKey.stringValue) else {
            throw DecodingError.dataCorruptedError(
                forKey: containerKey,
                in: container,
                debugDescription: "Invalid \(Key.self) key: \(containerKey.stringValue)"
            )
        }
        return decodedKey
    }
}

/// Internal implementation - do not use directly.
public struct CodableWrapperDictionaryValueCoder<W: CodableWrapper & Codable>: DictionaryValueCoder where W.WrappedCodable: Codable {
    public typealias Value = W.WrappedCodable
    
    public static func decodeValue<CK: CodingKey>(_ containerKey: KeyedDecodingContainer<CK>.Key, in container: KeyedDecodingContainer<CK>) throws -> Value {
        let wrapper = try container.decode(W.self, forKey: containerKey)
        return wrapper.unwrap()
    }
    
    public static func encode<CK: CodingKey>(
        _ value: Value,
        forKey key: KeyedEncodingContainer<CK>.Key,
        in container: inout KeyedEncodingContainer<CK>
    ) throws {
        try container.encode(W(value), forKey: key)
    }
}

/**
 A type alias for dictionaries with `CodableWrapper` keys that unwrap to `LosslessStringConvertible` types.
 
 This wrapper allows you to use wrapped types like `StringCodable<Int64>` or `SafeInt` as dictionary keys.
 The keys are encoded using their wrapper's `Codable` conformance and then unwrapped to their underlying values.
 
 Example:
 ```swift
 struct Data: Codable {
     let scores: [Int64: String]

     enum CodingKeys: String, CodingKey {
         case scores
     }

     init(from decoder: Decoder) throws {
         let container = try decoder.container(keyedBy: CodingKeys.self)
         self.scores = try container.decodeWrapper(
             DictionaryWithCodableWrapperKeys<StringCodable<Int64>, String>.self,
             forKey: .scores
         )
     }
     
     func encode(to encoder: Encoder) throws {
         var container = encoder.container(keyedBy: CodingKeys.self)
         try container.encode(
             DictionaryWithCodableWrapperKeys<StringCodable<Int64>, String>(scores),
             forKey: .scores
         )
     }
 }
 ```
 */
public typealias DictionaryWithCodableWrapperKeys<
    KW: CodableWrapper & Codable,
    V: Codable
> = CodableDictionaryWrapper<
    CodableWrapperDictionaryKeyCoder<KW>,
    DefaultDictionaryValueCoder<V>
> where KW.WrappedCodable: Hashable & Codable & LosslessStringConvertible

/**
 A type alias for dictionaries with `CodableWrapper` values.
 
 This wrapper encodes dictionary values using their wrapper's `Codable` conformance and unwraps them
 to their underlying values when decoding.
 
 Example:
 ```swift
 struct Data: Codable {
     let prices: [String: Int64]

     enum CodingKeys: String, CodingKey {
         case prices
     }

     init(from decoder: Decoder) throws {
         let container = try decoder.container(keyedBy: CodingKeys.self)
         self.prices = try container.decodeWrapper(
             DictionaryWithCodableWrapperValues<StringCodable<Int64>>.self,
             forKey: .prices
         )
     }
     
     func encode(to encoder: Encoder) throws {
         var container = encoder.container(keyedBy: CodingKeys.self)
         try container.encode(
             DictionaryWithCodableWrapperValues<StringCodable<Int64>>(prices),
             forKey: .prices
         )
     }
 }
 ```
 */
public typealias DictionaryWithCodableWrapperValues<
    VW: CodableWrapper & Codable
> = CodableDictionaryWrapper<
    DefaultDictionaryKeyCoder,
    CodableWrapperDictionaryValueCoder<VW>
> where VW.WrappedCodable: Codable

/**
 A type alias for dictionaries where both keys and values are `CodableWrapper` types.
 
 This combines the behavior of `DictionaryWithCodableWrapperKeys` and `DictionaryWithCodableWrapperValues`,
 encoding both keys and values using their wrapper's `Codable` conformance.
 
 Example:
 ```swift
 struct Data: Codable {
     let mapping: [Int64: Int64]

     enum CodingKeys: String, CodingKey {
         case mapping
     }

     init(from decoder: Decoder) throws {
         let container = try decoder.container(keyedBy: CodingKeys.self)
         self.mapping = try container.decodeWrapper(
             DictionaryWithCodableWrapperKeysAndValues<StringCodable<Int64>, StringCodable<Int64>>.self,
             forKey: .mapping
         )
     }
     
     func encode(to encoder: Encoder) throws {
         var container = encoder.container(keyedBy: CodingKeys.self)
         try container.encode(
             DictionaryWithCodableWrapperKeysAndValues<StringCodable<Int64>, StringCodable<Int64>>(mapping),
             forKey: .mapping
         )
     }
 }
 ```
 */
public typealias DictionaryWithCodableWrapperKeysAndValues<
    KW: CodableWrapper & Codable,
    VW: CodableWrapper & Codable
> = CodableDictionaryWrapper<
    CodableWrapperDictionaryKeyCoder<KW>,
    CodableWrapperDictionaryValueCoder<VW>
> where KW.WrappedCodable: Hashable & Codable & LosslessStringConvertible, VW.WrappedCodable: Codable