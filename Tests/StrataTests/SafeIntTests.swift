import Foundation
import Testing
@testable import Strata

/**
 A test helper struct that wraps a single value and encodes/decodes it using `SafeInt`.
 
 This struct is used in tests to verify that `SafeInt` properly encodes
 Int64 values as numbers while validating they are within JavaScript safe integer range.
 */
fileprivate struct Just: Codable, Equatable {
    let value: Int64
    
    enum CodingKeys: String, CodingKey {
        case value
    }
    
    init(_ value: Int64) {
        self.value = value
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.value = try container.decodeWrapper(SafeInt.self, forKey: .value)
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(SafeInt(self.value), forKey: .value)
    }
}

@Test("Encode max safe integer")
func encodeMaxSafeInteger() throws {
    let input = Just(SafeInt.maxSafeInteger)
    let jsonData = try JSONEncoder().encode(input)
    let json = try JSONSerialization.jsonObject(with: jsonData) as! [String: Any]
    #expect(json["value"] as? Int64 == SafeInt.maxSafeInteger)
    let output = try JSONDecoder().decode(Just.self, from: jsonData)
    #expect(input == output)
}

@Test("Encode min safe integer")
func encodeMinSafeInteger() throws {
    let input = Just(SafeInt.minSafeInteger)
    let jsonData = try JSONEncoder().encode(input)
    let json = try JSONSerialization.jsonObject(with: jsonData) as! [String: Any]
    #expect(json["value"] as? Int64 == SafeInt.minSafeInteger)
    let output = try JSONDecoder().decode(Just.self, from: jsonData)
    #expect(input == output)
}

@Test("Encode zero")
func encodeZero() throws {
    let input = Just(0)
    let jsonData = try JSONEncoder().encode(input)
    let json = try JSONSerialization.jsonObject(with: jsonData) as! [String: Any]
    #expect(json["value"] as? Int64 == 0)
    let output = try JSONDecoder().decode(Just.self, from: jsonData)
    #expect(input == output)
}

@Test("Encode value within safe range")
func encodeValueWithinSafeRange() throws {
    let testValue: Int64 = 1234567890
    let input = Just(testValue)
    let jsonData = try JSONEncoder().encode(input)
    let json = try JSONSerialization.jsonObject(with: jsonData) as! [String: Any]
    #expect(json["value"] as? Int64 == testValue)
    let output = try JSONDecoder().decode(Just.self, from: jsonData)
    #expect(input == output)
}

@Test("Encode value just above max safe integer throws error")
func encodeValueAboveMaxThrowsError() throws {
    let unsafeValue = SafeInt.maxSafeInteger + 1
    let input = Just(unsafeValue)
    
    expectThrowsInvalidValueError(
        "Value \(unsafeValue) is outside JavaScript safe integer range (\(SafeInt.minSafeInteger) to \(SafeInt.maxSafeInteger))",
        at: "/value"
    ) {
        _ = try JSONEncoder().encode(input)
    }
}

@Test("Encode value just below min safe integer throws error")
func encodeValueBelowMinThrowsError() throws {
    let unsafeValue = SafeInt.minSafeInteger - 1
    let input = Just(unsafeValue)
    
    expectThrowsInvalidValueError(
        "Value \(unsafeValue) is outside JavaScript safe integer range (\(SafeInt.minSafeInteger) to \(SafeInt.maxSafeInteger))",
        at: "/value"
    ) {
        _ = try JSONEncoder().encode(input)
    }
}

@Test("Encode Int64.max throws error")
func encodeInt64MaxThrowsError() throws {
    let input = Just(Int64.max)
    
    expectThrowsInvalidValueError(
        "Value \(Int64.max) is outside JavaScript safe integer range (\(SafeInt.minSafeInteger) to \(SafeInt.maxSafeInteger))",
        at: "/value"
    ) {
        _ = try JSONEncoder().encode(input)
    }
}

@Test("Encode Int64.min throws error")
func encodeInt64MinThrowsError() throws {
    let input = Just(Int64.min)
    
    expectThrowsInvalidValueError(
        "Value \(Int64.min) is outside JavaScript safe integer range (\(SafeInt.minSafeInteger) to \(SafeInt.maxSafeInteger))",
        at: "/value"
    ) {
        _ = try JSONEncoder().encode(input)
    }
}

@Test("Decode max safe integer from JSON")
func decodeMaxSafeIntegerFromJSON() throws {
    let jsonString = """
    {
        "value": \(SafeInt.maxSafeInteger)
    }
    """
    let jsonData = jsonString.data(using: .utf8)!
    let output = try JSONDecoder().decode(Just.self, from: jsonData)
    #expect(output.value == SafeInt.maxSafeInteger)
}

@Test("Decode min safe integer from JSON")
func decodeMinSafeIntegerFromJSON() throws {
    let jsonString = """
    {
        "value": \(SafeInt.minSafeInteger)
    }
    """
    let jsonData = jsonString.data(using: .utf8)!
    let output = try JSONDecoder().decode(Just.self, from: jsonData)
    #expect(output.value == SafeInt.minSafeInteger)
}

@Test("Decode value within safe range from JSON")
func decodeValueWithinSafeRangeFromJSON() throws {
    let testValue: Int64 = -987654321
    let jsonString = """
    {
        "value": \(testValue)
    }
    """
    let jsonData = jsonString.data(using: .utf8)!
    let output = try JSONDecoder().decode(Just.self, from: jsonData)
    #expect(output.value == testValue)
}

@Test("Decode value above max safe integer throws error")
func decodeValueAboveMaxThrowsError() throws {
    let unsafeValue = SafeInt.maxSafeInteger + 1
    let jsonString = """
    {
        "value": \(unsafeValue)
    }
    """
    let jsonData = jsonString.data(using: .utf8)!
    
    expectThrowsDataCorruptedError(
        "Value \(unsafeValue) is outside JavaScript safe integer range (\(SafeInt.minSafeInteger) to \(SafeInt.maxSafeInteger))",
        at: "/value"
    ) {
        _ = try JSONDecoder().decode(Just.self, from: jsonData)
    }
}

@Test("Decode value below min safe integer throws error")
func decodeValueBelowMinThrowsError() throws {
    let unsafeValue = SafeInt.minSafeInteger - 1
    let jsonString = """
    {
        "value": \(unsafeValue)
    }
    """
    let jsonData = jsonString.data(using: .utf8)!
    
    expectThrowsDataCorruptedError(
        "Value \(unsafeValue) is outside JavaScript safe integer range (\(SafeInt.minSafeInteger) to \(SafeInt.maxSafeInteger))",
        at: "/value"
    ) {
        _ = try JSONDecoder().decode(Just.self, from: jsonData)
    }
}

@Test("Direct initialization with safe value succeeds")
func directInitWithSafeValue() throws {
    let safeInt = SafeInt(42)
    #expect(safeInt.wrappedValue == 42)
}

@Test("Direct initialization with max safe value succeeds")
func directInitWithMaxSafeValue() throws {
    let safeInt = SafeInt(SafeInt.maxSafeInteger)
    #expect(safeInt.wrappedValue == SafeInt.maxSafeInteger)
}

@Test("Direct initialization with min safe value succeeds")
func directInitWithMinSafeValue() throws {
    let safeInt = SafeInt(SafeInt.minSafeInteger)
    #expect(safeInt.wrappedValue == SafeInt.minSafeInteger)
}

@Test("Equality comparison between SafeInt instances")
func equalityBetweenSafeIntInstances() throws {
    let a = SafeInt(100)
    let b = SafeInt(100)
    let c = SafeInt(200)
    
    #expect(a == b)
    #expect(!(a == c))
}

@Test("Equality comparison between SafeInt and Int64")
func equalityBetweenSafeIntAndInt64() throws {
    let safeInt = SafeInt(100)
    
    #expect(safeInt == 100)
    #expect(100 == safeInt)
    #expect(!(safeInt == 200))
}

@Test("Hash consistency")
func hashConsistency() throws {
    let a = SafeInt(12345)
    let b = SafeInt(12345)
    
    var hasher1 = Hasher()
    a.hash(into: &hasher1)
    
    var hasher2 = Hasher()
    b.hash(into: &hasher2)
    
    #expect(hasher1.finalize() == hasher2.finalize())
}

@Test("CodableWrapper conformance - unwrap")
func codableWrapperUnwrap() throws {
    let safeInt = SafeInt(42)
    let unwrapped: Int64 = safeInt.unwrap()
    #expect(unwrapped == 42)
}

@Test("Encoded as number not string")
func encodedAsNumberNotString() throws {
    let input = Just(42)
    let jsonData = try JSONEncoder().encode(input)
    let jsonString = String(data: jsonData, encoding: .utf8)!
    
    // Verify the JSON contains a number (no quotes around the value)
    #expect(jsonString.contains("\"value\":42") || jsonString.contains("\"value\": 42"))
    #expect(!jsonString.contains("\"value\":\"42\""))
}

@Test("Constants verify JavaScript safe integer values")
func constantsVerifyJavaScriptSafeIntegerValues() {
    // Verify the constants match JavaScript's Number.MAX_SAFE_INTEGER and Number.MIN_SAFE_INTEGER
    #expect(SafeInt.maxSafeInteger == 9007199254740991)  // 2^53 - 1
    #expect(SafeInt.minSafeInteger == -9007199254740991) // -(2^53 - 1)
}

// MARK: - Custom Bounds

/// A bound unrelated to JavaScript's safe integer range, used to check that
/// `Bounded` reports the range it was actually given.
fileprivate struct Percentage: BoundedCodable {
    typealias Value = Double
    static let minimum: Double = 0.0
    static let maximum: Double = 100.0
}

fileprivate struct Product: Codable {
    @Bounded<Percentage> var discount: Double
}

@Test("Custom bounds report their own range, not JavaScript's")
func customBoundsReportTheirOwnRange() throws {
    let json = #"{"discount":150.0}"#.data(using: .utf8)!

    expectThrowsDataCorruptedError(
        "Value 150.0 is outside the allowed range (0.0 to 100.0)",
        at: "/discount"
    ) {
        _ = try JSONDecoder().decode(Product.self, from: json)
    }
}

@Test("Custom bounds accept in-range values")
func customBoundsAcceptInRangeValues() throws {
    let decoded = try JSONDecoder().decode(Product.self, from: #"{"discount":42.5}"#.data(using: .utf8)!)
    #expect(decoded.discount == 42.5)

    let encoded = try JSONEncoder().encode(decoded)
    #expect(String(data: encoded, encoding: .utf8) == #"{"discount":42.5}"#)
}

@Test("SafeInt and SafeUInt are usable as CodableWrapper")
func safeIntegersAreCodableWrappers() throws {
    #expect(SafeInt(42).unwrap() == 42)
    #expect(SafeUInt(42).unwrap() == 42)
    #expect(SafeInt(wrappedValue: 7) == SafeInt(7))
}
