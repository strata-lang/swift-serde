import Foundation

// MARK: - KeyedEncodingContainer

extension KeyedEncodingContainer {
    /// Encode a LosslessStringConvertible value as a string
    mutating func encodeLosslessStringConvertible<T: LosslessStringConvertible & Encodable>(
        _ value: T,
        forKey key: K
    ) throws {
        try encode(String(value), forKey: key)
    }
    
    /// Optional variant of encodeLosslessStringConvertible
    mutating func encodeLosslessStringConvertibleIfPresent<T: LosslessStringConvertible & Encodable>(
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
