// MARK: - Key Coders

public protocol DictionaryKeyCoder {
    associatedtype Key: Hashable & Codable & LosslessStringConvertible
    static func decodeKey<CK: CodingKey>(_ containerKey: KeyedDecodingContainer<CK>.Key, in container: KeyedDecodingContainer<CK>) throws -> Key
}

public struct DefaultDictionaryKeyCoder: DictionaryKeyCoder {
    public typealias Key = String
    
    public static func decodeKey<CK: CodingKey>(_ containerKey: KeyedDecodingContainer<CK>.Key, in container: KeyedDecodingContainer<CK>) throws -> Key {
        containerKey.stringValue
    }
}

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

public protocol DictionaryValueCoder {
    associatedtype Value: Codable
    static func decodeValue<CK: CodingKey>(_ containerKey: KeyedDecodingContainer<CK>.Key, in container: KeyedDecodingContainer<CK>) throws -> Value
    
    static func encode<CK: CodingKey>(
        _ value: Value,
        forKey key: KeyedEncodingContainer<CK>.Key,
        in container: inout KeyedEncodingContainer<CK>
    ) throws
}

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
    
    public static func wrap(_ value: [Key: Value]) -> Self {
        .init(value)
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

public typealias DictionaryWithStringCodableKeys<
    K: Hashable & Codable & LosslessStringConvertible,
    V: Codable
> = CodableDictionaryWrapper<
    LosslessStringConvertibleDictionaryKeyCoder<K>,
    DefaultDictionaryValueCoder<V>
>

public typealias DictionaryWithStringCodableValues<
    V: Codable & LosslessStringConvertible
> = CodableDictionaryWrapper<
    DefaultDictionaryKeyCoder,
    LosslessStringConvertibleDictionaryValueCoder<V>
>

public typealias DictionaryWithStringCodableKeysAndValues<
    K: Hashable & Codable & LosslessStringConvertible,
    V: Codable & LosslessStringConvertible
> = CodableDictionaryWrapper<
    LosslessStringConvertibleDictionaryKeyCoder<K>,
    LosslessStringConvertibleDictionaryValueCoder<V>
>
