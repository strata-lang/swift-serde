/// Internal utility extension that provides a JSON Pointer representation of the coding path.
/// JSON Pointer is a syntax for identifying a specific value within a JSON document (RFC 6901).
extension DecodingError.Context {
    var jsonPointer: String {
        "/\(self.codingPath.map(\.stringValue).joined(separator: "/"))"
    }
}

/// Internal utility extension that provides a JSON Pointer representation of the coding path.
/// JSON Pointer is a syntax for identifying a specific value within a JSON document (RFC 6901).
extension EncodingError.Context {
    var jsonPointer: String {
        "/\(self.codingPath.map(\.stringValue).joined(separator: "/"))"
    }
}
