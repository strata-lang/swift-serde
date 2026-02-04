import Foundation

extension KeyedDecodingContainer {
    /// Decodes a CodableWrapper and automatically unwraps it to return the wrapped value.
    ///
    /// This eliminates the need for manual `.unwrap()` calls after decoding.
    ///
    /// Example:
    /// ```swift
    /// // Before:
    /// self.keys = try container.decode(DictionaryWithCodableWrapperKeys<StringCodable<T>, String>.self, forKey: .keys).unwrap()
    ///
    /// // After:
    /// self.keys = try container.decodeWrapper(DictionaryWithCodableWrapperKeys<StringCodable<T>, String>.self, forKey: .keys)
    /// ```
    ///
    /// For encoding, the unlabeled initializer is already clean:
    /// ```swift
    /// try container.encode(DictionaryWithCodableWrapperKeys<StringCodable<T>, String>(keys), forKey: .keys)
    /// ```
    public func decodeWrapper<T>(_ type: T.Type, forKey key: Key) throws -> T.WrappedCodable where T: CodableWrapper & Decodable {
        try decode(T.self, forKey: key).unwrap()
    }
    
    /// Decodes an optional CodableWrapper and automatically unwraps it to return the wrapped value if present.
    ///
    /// This eliminates the need for manual `?.unwrap()` calls after decoding optional fields.
    ///
    /// Example:
    /// ```swift
    /// // Before:
    /// self.optionalField = try container.decodeIfPresent(StringCodable<Int64>.self, forKey: .field)?.unwrap()
    ///
    /// // After:
    /// self.optionalField = try container.decodeWrapperIfPresent(StringCodable<Int64>.self, forKey: .field)
    /// ```
    public func decodeWrapperIfPresent<T>(_ type: T.Type, forKey key: Key) throws -> T.WrappedCodable? where T: CodableWrapper & Decodable {
        try decodeIfPresent(T.self, forKey: key)?.unwrap()
    }
}
