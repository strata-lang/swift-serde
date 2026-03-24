/// Errors produced by the byte-level RFC 3339 parser.
public enum DateTimeParseError: Error, Sendable, CustomStringConvertible {
    case unexpectedEnd(pos: Int)
    case unexpectedByte(pos: Int, got: UInt8, expected: String)
    case expectedDigit(pos: Int, got: UInt8)
    case trailingBytes(pos: Int)
    case invalidValue(field: String, value: Int)

    public var description: String {
        switch self {
        case .unexpectedEnd(let pos):
            return "Unexpected end of input at position \(pos)"
        case .unexpectedByte(let pos, let got, let expected):
            return "Expected \(expected) but got '\(Character(UnicodeScalar(got)))' at position \(pos)"
        case .expectedDigit(let pos, let got):
            return "Expected digit but got '\(Character(UnicodeScalar(got)))' at position \(pos)"
        case .trailingBytes(let pos):
            return "Unexpected trailing bytes at position \(pos)"
        case .invalidValue(let field, let value):
            return "Invalid \(field): \(value)"
        }
    }
}
