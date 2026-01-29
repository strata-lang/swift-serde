extension DecodingError.Context {
    var jsonPointer: String {
        "/\(self.codingPath.map(\.stringValue).joined(separator: "/"))"
    }
}
