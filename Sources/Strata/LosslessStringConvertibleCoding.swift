import Foundation

// TODO: This code should be compatible with Swift 4.1 and above.

// MARK: - Properties

extension KeyedDecodingContainer {
    /// Decode a LosslessStringConvertible value from either a string or its native type
    /// Tries string format first (primary), then falls back to native type (backward compatibility)
    public func decodeLosslessStringConvertible<T: LosslessStringConvertible & Decodable>(
        _ type: T.Type,
        forKey key: K
    ) throws -> T {
        if let stringValue = try? decode(String.self, forKey: key) {
            guard let value = T(stringValue) else {
                throw DecodingError.dataCorrupted(
                    DecodingError.Context(
                        codingPath: [key],
                        debugDescription: "Invalid \(T.self) string: \(stringValue)"
                    )
                )
            }
            return value
        }
        else if let nativeValue = try? decode(T.self, forKey: key) {
            return nativeValue
        }
        else {
            throw DecodingError.typeMismatch(
                T.self,
                DecodingError.Context(
                    codingPath: [key],
                    debugDescription: "Expected String or \(T.self)"
                )
            )
        }
    }
    
    /// Optional variant of decodeLosslessStringConvertible
    public func decodeLosslessStringConvertibleIfPresent<T: LosslessStringConvertible & Decodable>(
        _ type: T.Type,
        forKey key: K
    ) throws -> T? {
        guard contains(key) else { return nil }
        return try decodeLosslessStringConvertible(type, forKey: key)
    }
}

extension KeyedEncodingContainer {
    /// Encode a LosslessStringConvertible value as a string
    public mutating func encodeLosslessStringConvertible<T: LosslessStringConvertible & Encodable>(
        _ value: T,
        forKey key: K
    ) throws {
        try encode(String(value), forKey: key)
    }
    
    /// Optional variant of encodeLosslessStringConvertible
    public mutating func encodeLosslessStringConvertibleIfPresent<T: LosslessStringConvertible & Encodable>(
        _ value: T?,
        forKey key: K
    ) throws {
        guard let value = value else { return }
        try encodeLosslessStringConvertible(value, forKey: key)
    }
}

// MARK: - Array Decoding

extension UnkeyedDecodingContainer {
    public mutating func decodeLosslessStringConvertible<T: LosslessStringConvertible & Decodable>(_ type: T.Type) throws -> T {
        if let stringValue = try? self.decode(String.self) {
            guard let value = T(stringValue) else {
                throw DecodingError.dataCorrupted(
                    DecodingError.Context(
                        codingPath: codingPath,
                        debugDescription: "Invalid \(T.self) string: \(stringValue)"
                    )
                )
            }
            return value
        }
        else if let value = try? self.decode(T.self) {
            return value
        }
        else {
            // TODO: Should this be a typeMismatch error? Can we pass an index as a coding key?
            throw DecodingError.dataCorruptedError(
                in: self,
                debugDescription: "Expected String or \(T.self)"
            )
        }
    }
}

extension KeyedDecodingContainer {
    public func decodeLosslessStringConvertibleArray<T: LosslessStringConvertible & Decodable>(
        _ type: [T].Type,
        forKey key: K
    ) throws -> [T] {
        var arrayContainer = try nestedUnkeyedContainer(forKey: key)
        var array: [T] = []
        while !arrayContainer.isAtEnd {
            let value = try arrayContainer.decodeLosslessStringConvertible(T.self)
            array.append(value)
        }
        return array
    }
    
    public func decodeLosslessStringConvertibleArrayIfPresent<T: LosslessStringConvertible & Decodable>(
        _ type: [T].Type,
        forKey key: K
    ) throws -> [T]? {
        guard contains(key) else { return nil }
        return try decodeLosslessStringConvertibleArray(type, forKey: key)
    }
}

// MARK: - Array Encoding

// Generic helper for encoding arrays of LosslessStringConvertible types as JSON arrays of strings
extension KeyedEncodingContainer {
    public mutating func encodeLosslessStringConvertibleArray<T: LosslessStringConvertible & Encodable>(
        _ array: [T],
        forKey key: K
    ) throws {
        var arrayContainer = nestedUnkeyedContainer(forKey: key)
        for value in array {
            try arrayContainer.encode(String(value))
        }
    }
    
    public mutating func encodeLosslessStringConvertibleArrayIfPresent<T: LosslessStringConvertible & Encodable>(
        _ array: [T]?,
        forKey key: K
    ) throws {
        guard let array = array else { return }
        try encodeLosslessStringConvertibleArray(array, forKey: key)
    }
}

// MARK: - Dictionary Decoding

// Generic helpers for decoding dictionaries with LosslessStringConvertible keys and/or values
extension KeyedDecodingContainer {
    /// Decode a dictionary where values conform to LosslessStringConvertible (keys are strings)
    public func decodeDictionaryWithLosslessStringConvertibleValues<
        DK: Decodable & Hashable,
        V: LosslessStringConvertible & Decodable
    >(
        _ type: [DK: V].Type,
        forKey key: K
    ) throws -> [String: V] {
        let dictContainer = try nestedContainer(keyedBy: DynamicCodingKey.self, forKey: key)
        var dict: [String: V] = [:]
        for containerKey in dictContainer.allKeys {
            let value = try dictContainer.decodeLosslessStringConvertible(V.self, forKey: containerKey)
            dict[containerKey.stringValue] = value
        }
        return dict
    }
    
    public func decodeDictionaryWithLosslessStringConvertibleValuesIfPresent<
        V: LosslessStringConvertible & Decodable
    >(
        _ type: [String: V].Type,
        forKey key: K
    ) throws -> [String: V]? {
        guard contains(key) else { return nil }
        return try decodeDictionaryWithLosslessStringConvertibleValues(type, forKey: key)
    }
    
    /// Decode a dictionary where keys conform to LosslessStringConvertible (values are any Decodable)
    func decodeDictionaryWithLosslessStringConvertibleKeys<DK: LosslessStringConvertible & Decodable & Hashable, V: Decodable>(
        _ type: [DK: V].Type,
        forKey key: K
    ) throws -> [DK: V] {
        let dictContainer = try nestedContainer(keyedBy: DynamicCodingKey.self, forKey: key)
        var dict: [DK: V] = [:]
        for containerKey in dictContainer.allKeys {
            // Keys in JSON are always strings, so we need to convert them
            guard let decodedKey = DK(containerKey.stringValue) else {
                throw DecodingError.dataCorruptedError(
                    forKey: containerKey,
                    in: dictContainer,
                    debugDescription: "Invalid \(DK.self) key: \(containerKey.stringValue)"
                )
            }
            let value = try dictContainer.decode(V.self, forKey: containerKey)
            dict[decodedKey] = value
        }
        return dict
    }
    
    public func decodeDictionaryWithLosslessStringConvertibleKeysIfPresent<DK: LosslessStringConvertible & Decodable & Hashable, V: Decodable>(
        _ type: [DK: V].Type,
        forKey key: K
    ) throws -> [DK: V]? {
        guard contains(key) else { return nil }
        return try decodeDictionaryWithLosslessStringConvertibleKeys(type, forKey: key)
    }
    
    /// Decode a dictionary where both keys and values conform to LosslessStringConvertible
    func decodeDictionaryWithLosslessStringConvertibleValuesAndKeys<DK: LosslessStringConvertible & Decodable & Hashable, V: LosslessStringConvertible & Decodable>(
        _ type: [DK: V].Type,
        forKey key: K
    ) throws -> [DK: V] {
        let dictContainer = try nestedContainer(keyedBy: DynamicCodingKey.self, forKey: key)
        var dict: [DK: V] = [:]
        for containerKey in dictContainer.allKeys {
            // Decode the key from string
            guard let decodedKey = DK(containerKey.stringValue) else {
                throw DecodingError.dataCorruptedError(
                    forKey: containerKey,
                    in: dictContainer,
                    debugDescription: "Invalid \(DK.self) key: \(containerKey.stringValue)"
                )
            }
            let decodedValue = try dictContainer.decodeLosslessStringConvertible(V.self, forKey: containerKey)
            dict[decodedKey] = decodedValue
        }
        return dict
    }
    
    public func decodeDictionaryWithLosslessStringConvertibleValuesAndKeysIfPresent<DK: LosslessStringConvertible & Decodable & Hashable, V: LosslessStringConvertible & Decodable>(
        _ type: [DK: V].Type,
        forKey key: K
    ) throws -> [DK: V]? {
        guard contains(key) else { return nil }
        return try decodeDictionaryWithLosslessStringConvertibleValuesAndKeys(type, forKey: key)
    }
}

// MARK: - Dictionary Encoding

// Generic helpers for encoding dictionaries with LosslessStringConvertible keys and/or values
extension KeyedEncodingContainer {
    /// Encode a dictionary where values conform to LosslessStringConvertible (keys are strings)
    public mutating func encodeDictionaryWithLosslessStringConvertibleValues<V: LosslessStringConvertible & Encodable>(
        _ dict: [String: V],
        forKey key: K
    ) throws {
        var dictContainer = nestedContainer(keyedBy: DynamicCodingKey.self, forKey: key)
        for (dictKey, value) in dict {
            guard let codingKey = DynamicCodingKey(stringValue: dictKey) else {
                throw EncodingError.invalidValue(
                    dictKey,
                    EncodingError.Context(
                        codingPath: codingPath,
                        debugDescription: "Invalid dictionary key: \(dictKey)"
                    )
                )
            }
            try dictContainer.encode(String(value), forKey: codingKey)
        }
    }
    
    public mutating func encodeDictionaryWithLosslessStringConvertibleValuesIfPresent<V: LosslessStringConvertible & Encodable>(
        _ dict: [String: V]?,
        forKey key: K
    ) throws {
        guard let dict = dict else { return }
        try encodeDictionaryWithLosslessStringConvertibleValues(dict, forKey: key)
    }
    
    /// Encode a dictionary where keys conform to LosslessStringConvertible (values are any Encodable)
    public mutating func encodeDictionaryWithLosslessStringConvertibleKeys<DK: LosslessStringConvertible & Encodable & Hashable, V: Encodable>(
        _ dict: [DK: V],
        forKey key: K
    ) throws {
        var dictContainer = nestedContainer(keyedBy: DynamicCodingKey.self, forKey: key)
        for (dictKey, value) in dict {
            let codingKey = try DynamicCodingKey.tryFrom(dictKey, codingPath: codingPath)
            try dictContainer.encode(value, forKey: codingKey)
        }
    }
    
    public mutating func encodeDictionaryWithLosslessStringConvertibleKeysIfPresent<DK: LosslessStringConvertible & Encodable & Hashable, V: Encodable>(
        _ dict: [DK: V]?,
        forKey key: K
    ) throws {
        guard let dict = dict else { return }
        try encodeDictionaryWithLosslessStringConvertibleKeys(dict, forKey: key)
    }
    
    /// Encode a dictionary where both keys and values conform to LosslessStringConvertible
    public mutating func encodeDictionaryWithLosslessStringConvertibleValuesAndKeys<DK: LosslessStringConvertible & Encodable & Hashable, V: LosslessStringConvertible & Encodable>(
        _ dict: [DK: V],
        forKey key: K
    ) throws {
        var dictContainer = nestedContainer(keyedBy: DynamicCodingKey.self, forKey: key)
        for (dictKey, value) in dict {
            let codingKey = try DynamicCodingKey.tryFrom(dictKey, codingPath: codingPath)
            try dictContainer.encode(String(value), forKey: codingKey)
        }
    }
    
    public mutating func encodeDictionaryWithLosslessStringConvertibleValuesAndKeysIfPresent<DK: LosslessStringConvertible & Encodable & Hashable, V: LosslessStringConvertible & Encodable>(
        _ dict: [DK: V]?,
        forKey key: K
    ) throws {
        guard let dict = dict else { return }
        try encodeDictionaryWithLosslessStringConvertibleValuesAndKeys(dict, forKey: key)
    }
}

/**
 Implementation of the `CodingKey` protocol to used by the LosslessStringConvertible extenstions when encoding and decoding key value pairs in dictionaries.
 */
fileprivate struct DynamicCodingKey: CodingKey {
    let stringValue: String
    let intValue: Int?
    
    init?(stringValue: String) {
        self.stringValue = stringValue
        self.intValue = nil
    }
    
    init?(intValue: Int) {
        self.stringValue = String(intValue)
        self.intValue = intValue
    }
    
    static func tryFrom<K: LosslessStringConvertible & Encodable & Hashable>(_ key: K, codingPath: [any CodingKey]) throws -> DynamicCodingKey {
        let stringKey = String(key)
        guard let codingKey = DynamicCodingKey(stringValue: stringKey) else {
            throw EncodingError.invalidValue(
                stringKey,
                EncodingError.Context(
                    codingPath: codingPath,
                    debugDescription: "Invalid dictionary key: \(stringKey)"
                )
            )
        }
        return codingKey
    }
}
