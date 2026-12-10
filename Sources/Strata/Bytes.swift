import Foundation

/**
 A sequence of octets that travels in JSON as a base64 string.

 `Bytes` is a ``CodableWrapper`` over Foundation `Data`. Generated code declares
 properties as `Data` and routes them through `Bytes`, so the wire form doesn't
 depend on the caller's `JSONEncoder.dataEncodingStrategy` or
 `JSONDecoder.dataDecodingStrategy`.

 Encoding always writes the canonical form: standard base64 (RFC 4648 section 4),
 padded, with no line breaks.

 Decoding is lenient. It reads the standard or URL-safe alphabet, with padding
 complete or absent, and ignores non-zero trailing padding bits. It rejects
 everything else: characters outside both alphabets, a single leftover character,
 padding in the middle or too much of it, and partial padding such as `Zg=`.

 Example:
 ```swift
 struct Avatar: Codable {
     let image: Data

     enum CodingKeys: String, CodingKey { case image }

     init(from decoder: Decoder) throws {
         let container = try decoder.container(keyedBy: CodingKeys.self)
         self.image = try container.decodeWrapper(Bytes.self, forKey: .image)
     }

     func encode(to encoder: Encoder) throws {
         var container = encoder.container(keyedBy: CodingKeys.self)
         try container.encode(Bytes(image), forKey: .image)
     }
 }
 ```
 */
public struct Bytes: Codable, Hashable, Sendable, LosslessStringConvertible, CodableWrapper {
    public typealias WrappedCodable = Data

    /// The octets this value holds.
    public let data: Data

    /// Creates a value holding `data`.
    public init(_ data: Data) {
        self.data = data
    }

    /// Creates a value holding the octets of a sequence.
    public init<S: Sequence>(_ octets: S) where S.Element == UInt8 {
        self.data = Data(octets)
    }

    /// Returns the octets this value holds.
    public func unwrap() -> Data {
        data
    }

    /// The canonical text: standard base64, padded, with no line breaks.
    public var description: String {
        data.base64EncodedString()
    }

    /// Creates a value from base64 text, or returns `nil` when the text isn't valid.
    ///
    /// Reads the standard and URL-safe alphabets, with padding complete or absent.
    /// Non-zero trailing padding bits are ignored.
    public init?(_ description: String) {
        var text = description.replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        let unpadded = text.utf8.prefix { $0 != UInt8(ascii: "=") }.count
        let padding = text.utf8.count - unpadded
        // Any `=` must be trailing, and at most two of them.
        guard padding <= 2,
              text.utf8.suffix(padding).allSatisfy({ $0 == UInt8(ascii: "=") }),
              unpadded % 4 != 1
        else {
            return nil
        }
        // Partial padding (`Zg=`) leaves a padded length that isn't a multiple of 4.
        if padding > 0 && (unpadded + padding) % 4 != 0 {
            return nil
        }
        if padding == 0 {
            text += String(repeating: "=", count: (4 - unpadded % 4) % 4)
        }
        guard let data = Data(base64Encoded: text) else {
            return nil
        }
        self.data = data
    }

    /// Reads a base64 string from a single-value container.
    ///
    /// - Throws: `DecodingError.dataCorrupted` when the text isn't valid base64, or
    ///   the container's own type mismatch when the value isn't a string.
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let text = try container.decode(String.self)
        guard let value = Bytes(text) else {
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Invalid base64 string: \"\(text)\""
            )
        }
        self = value
    }

    /// Writes the canonical base64 text to a single-value container.
    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(description)
    }
}
