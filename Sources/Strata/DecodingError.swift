extension DecodingError.Context {
    var jsonPointer: String {
        "/\(self.codingPath.map(\.stringValue).joined(separator: "/"))"
    }
}

extension EncodingError.Context {
    var jsonPointer: String {
        "/\(self.codingPath.map(\.stringValue).joined(separator: "/"))"
    }
}
