import Foundation
import Testing
@testable import Strata

/**
 A test helper struct that wraps a single value and encodes/decodes it using `StringCodable`.
 
 This struct is used in tests to verify that `StringCodable` properly encodes
 `LosslessStringConvertible` types as strings and can decode them back, regardless
 of whether they appear as strings or native types in the JSON.
 
 - Parameter T: A type that is `Codable`, `LosslessStringConvertible`, `Equatable`, and `Hashable`.
 */
fileprivate struct Just<T: Codable & LosslessStringConvertible & Equatable & Hashable>: Codable, Equatable {
    let value: T
    
    enum CodingKeys: String, CodingKey {
        case value
    }
    
    init(_ value: T) {
        self.value = value
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.value = try container.decodeWrapper(StringCodable<T>.self, forKey: .value)
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(StringCodable(self.value), forKey: .value)
    }
}

/**
 A test helper struct for testing collections and nested collections with `StringCodable` wrappers.
 
 This struct allows testing of arrays, dictionaries, sets, and their nested combinations
 while ensuring that `LosslessStringConvertible` values are properly encoded as strings.
 
 - Parameter T: The unwrapped value type (e.g., `[[Int64]]`, `[String: [UInt64]]`)
 - Parameter U: The wrapped codable type used for encoding/decoding (e.g., `[[StringCodable<Int64>]]`, `[String: [StringCodable<UInt64>]]`)
 
 Example usage:
 ```swift
 let original: [[Int64]] = [[1, 2], [3, 4]]
 let test = CollectionTest<[[Int64]], [[StringCodable<Int64>]]>(original)
 let jsonData = try JSONEncoder().encode(test)
 let decoded = try JSONDecoder().decode(CollectionTest<[[Int64]], [[StringCodable<Int64>]]>.self, from: jsonData)
 #expect(decoded.value == original)
 ```
 */
fileprivate struct CollectionTest<T: Codable & Equatable, U: Codable & Equatable & CodableWrapper>: Codable, Equatable where U.WrappedCodable == T {
    let value: T
    
    enum CodingKeys: String, CodingKey {
        case value
    }
    
    init(_ value: T) {
        self.value = value
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.value = try container.decodeWrapper(U.self, forKey: .value)
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(U(value), forKey: .value)
    }
    
    static func == (lhs: CollectionTest<T, U>, rhs: CollectionTest<T, U>) -> Bool {
        lhs.value == rhs.value
    }
}

@Test("Int64 max")
func int64Max() throws {
    let input = Just<Int64>(Int64.max)
    let jsonData = try JSONEncoder().encode(input)
    let json = try JSONSerialization.jsonObject(with: jsonData) as! [String: Any]
    #expect(json["value"] as? String == "\(Int64.max)")
    let output = try JSONDecoder().decode(Just<Int64>.self, from: jsonData)
    #expect(input == output)
}

@Test("Int64 min")
func int64Min() throws {
    let input = Just<Int64>(Int64.min)
    let jsonData = try JSONEncoder().encode(input)
    let json = try JSONSerialization.jsonObject(with: jsonData) as! [String: Any]
    #expect(json["value"] as? String == "\(Int64.min)")
    let output = try JSONDecoder().decode(Just<Int64>.self, from: jsonData)
    #expect(input == output)
}

@Test("UInt64 max")
func uint64Max() throws {
    let input = Just<UInt64>(UInt64.max)
    let jsonData = try JSONEncoder().encode(input)
    let json = try JSONSerialization.jsonObject(with: jsonData) as! [String: Any]
    #expect(json["value"] as? String == "\(UInt64.max)")
    let output = try JSONDecoder().decode(Just<UInt64>.self, from: jsonData)
    #expect(input == output)
}

@Test("Decode Int64 from native JSON number")
func decodeInt64FromNativeNumber() throws {
    let jsonString = """
    {
        "value": \(Int64.max)
    }
    """
    let jsonData = jsonString.data(using: .utf8)!
    let output = try JSONDecoder().decode(Just<Int64>.self, from: jsonData)
    #expect(output.value == Int64.max)
}

@Test("Decode UInt64 from native JSON number")
func decodeUInt64FromNativeNumber() throws {
    let jsonString = """
    {
        "value": 12345678901234567890
    }
    """
    let jsonData = jsonString.data(using: .utf8)!
    let output = try JSONDecoder().decode(Just<UInt64>.self, from: jsonData)
    #expect(output.value == 12345678901234567890)
}

@Test("Decode Bool from native JSON boolean")
func decodeBoolFromNativeBoolean() throws {
    let jsonStringTrue = """
    {
        "value": true
    }
    """
    let jsonDataTrue = jsonStringTrue.data(using: .utf8)!
    let outputTrue = try JSONDecoder().decode(Just<Bool>.self, from: jsonDataTrue)
    #expect(outputTrue.value == true)
    
    let jsonStringFalse = """
    {
        "value": false
    }
    """
    let jsonDataFalse = jsonStringFalse.data(using: .utf8)!
    let outputFalse = try JSONDecoder().decode(Just<Bool>.self, from: jsonDataFalse)
    #expect(outputFalse.value == false)
}

@Test("Decode Float from high-precision string with precision loss")
func floatPrecisionLoss() throws {
    // TODO: Reconsider whether lossy conversion should be allowed for Float/Double values.
    // For a cross-language SDL with guaranteed identical serialization results, precision loss
    // may be unacceptable. Consider adding round-trip validation to StringCodable that throws
    // an error if String(describing: decodedValue) != originalString.
    
    // This value has more precision than Float can represent
    let highPrecisionString = "1.23456789012345678901234567890"
    let jsonString = """
    {
        "value": "\(highPrecisionString)"
    }
    """
    let jsonData = jsonString.data(using: .utf8)!
    let output = try JSONDecoder().decode(Just<Float>.self, from: jsonData)
    
    // Verify it's approximately the expected value (within Float precision)
    let expectedFloat = Float(highPrecisionString)!
    #expect(output.value == expectedFloat)
    
    // Demonstrate precision loss: the decoded value won't exactly match the original string
    #expect(String(describing: output.value) != highPrecisionString)
}

@Test("Invalid bool strings")
func invalidBools() throws {
    let jsonString = """
    {
        "value": "yes"
    }
    """
    let jsonData = jsonString.data(using: .utf8)!
    expectThrowsDataCorruptedError("Invalid Bool string: yes", at: "/value") {
        _ = try JSONDecoder().decode(Just<Bool>.self, from: jsonData)
    }
}

@Test("Decode Int64 from an integer string > Int64.max")
func i64StringIsTooBig() throws {
    let jsonString = """
    {
        "value": "9223372036854775808",
    }
    """
    let jsonData = jsonString.data(using: .utf8)!
    expectThrowsDataCorruptedError("Invalid Int64 string: 9223372036854775808", at: "/value") {
        _ = try JSONDecoder().decode(Just<Int64>.self, from: jsonData)
    }
}

@Test("Decode Int64 from an integer string < Int64.min")
func i64StringIsTooSmall() throws {
    let jsonString = """
    {
        "value": "-9223372036854775809",
    }
    """
    let jsonData = jsonString.data(using: .utf8)!
    expectThrowsDataCorruptedError("Invalid Int64 string: -9223372036854775809", at: "/value") {
        _ = try JSONDecoder().decode(Just<Int64>.self, from: jsonData)
    }
}

@Test("Decode UInt64 from an integer string > UInt64.max")
func u64StringIsTooBig() throws {
    let jsonString = """
    {
        "value": "18446744073709551616"
    }
    """
    let jsonData = jsonString.data(using: .utf8)!
    expectThrowsDataCorruptedError("Invalid UInt64 string: 18446744073709551616", at: "/value") {
        _ = try JSONDecoder().decode(Just<UInt64>.self, from: jsonData)
    }
}

@Test("Decode UInt64 from an integer string < UInt64.min")
func u64StringIsTooSmall() throws {
    let jsonString = """
    {
        "value": "-1",
    }
    """
    let jsonData = jsonString.data(using: .utf8)!
    expectThrowsDataCorruptedError("Invalid UInt64 string: -1", at: "/value") {
        _ = try JSONDecoder().decode(Just<UInt64>.self, from: jsonData)
    }
}

@Test("Nested array of Int64 values are encoded as strings")
func nestedArrayOfInt64() throws {
    // Create a nested array of Int64 values
    let original: [[Int64]] = [
        [1, 2, 3],
        [Int64.max, Int64.min],
        [42, 100, 200]
    ]
    
    // Create test with the unwrapped value
    let test = CollectionTest<[[Int64]], [[StringCodable<Int64>]]>(original)
    
    // Encode to JSON
    let encoder = JSONEncoder()
    encoder.outputFormatting = .sortedKeys
    let jsonData = try encoder.encode(test)
    
    // Verify JSON structure contains string representations
    let jsonString = String(data: jsonData, encoding: .utf8)!
    let expectedJSON = """
    {"value":[["1","2","3"],["\(Int64.max)","\(Int64.min)"],["42","100","200"]]}
    """
    #expect(jsonString == expectedJSON)
    
    // Verify round-trip encoding/decoding
    let decoded = try JSONDecoder().decode(CollectionTest<[[Int64]], [[StringCodable<Int64>]]>.self, from: jsonData)
    #expect(decoded.value == original)
}

@Test("Triple nested array with optional Int64")
func tripleNestedOptionalInt64() throws {
    let original: [[[Int64?]]] = [
        [[1, 2, nil], [3, nil, 4]],
        [[Int64.max, nil], [nil, Int64.min]]
    ]
    
    let test = CollectionTest<[[[Int64?]]], [[[StringCodable<Int64>?]]]>(original)
    
    let encoder = JSONEncoder()
    encoder.outputFormatting = .sortedKeys
    let jsonData = try encoder.encode(test)
    
    let jsonString = String(data: jsonData, encoding: .utf8)!
    let expectedJSON = """
    {"value":[[["1","2",null],["3",null,"4"]],[["9223372036854775807",null],[null,"-9223372036854775808"]]]}
    """
    #expect(jsonString == expectedJSON)
    
    let decoded = try JSONDecoder().decode(CollectionTest<[[[Int64?]]], [[[StringCodable<Int64>?]]]>.self, from: jsonData)
    #expect(decoded.value == original)
}

@Test("Dictionary with String keys and Int64 values")
func dictionaryStringToInt64() throws {
    let original: [String: Int64] = [
        "a": 1,
        "b": Int64.max,
        "c": Int64.min
    ]
    
    let test = CollectionTest<[String: Int64], [String: StringCodable<Int64>]>(original)
    
    let encoder = JSONEncoder()
    encoder.outputFormatting = .sortedKeys
    let jsonData = try encoder.encode(test)
    
    let jsonString = String(data: jsonData, encoding: .utf8)!
    let expectedJSON = """
    {"value":{"a":"1","b":"9223372036854775807","c":"-9223372036854775808"}}
    """
    #expect(jsonString == expectedJSON)
    
    let decoded = try JSONDecoder().decode(CollectionTest<[String: Int64], [String: StringCodable<Int64>]>.self, from: jsonData)
    #expect(decoded.value == original)
}

@Test("Dictionary with Int64 keys and String values")
func dictionaryInt64ToString() throws {
    let original: [Int64: String] = [
        1: "one",
        Int64.max: "max",
        Int64.min: "min"
    ]
    
    let test = CollectionTest<[Int64: String], DictionaryWithCodableWrapperKeys<StringCodable<Int64>, String>>(original)
    
    let encoder = JSONEncoder()
    encoder.outputFormatting = .sortedKeys
    let jsonData = try encoder.encode(test)
    
    let jsonString = String(data: jsonData, encoding: .utf8)!
    let expectedJSON = """
    {"value":{"-9223372036854775808":"min","1":"one","9223372036854775807":"max"}}
    """
    #expect(jsonString == expectedJSON)
    
    let decoded = try JSONDecoder().decode(CollectionTest<[Int64: String], DictionaryWithCodableWrapperKeys<StringCodable<Int64>, String>>.self, from: jsonData)
    #expect(decoded.value == original)
}

@Test("Dictionary with String keys and optional Int64 values")
func dictionaryStringToOptionalInt64() throws {
    let original: [String: Int64?] = [
        "a": 1,
        "b": nil,
        "c": Int64.max
    ]
    
    let test = CollectionTest<[String: Int64?], [String: StringCodable<Int64>?]>(original)
    
    let encoder = JSONEncoder()
    encoder.outputFormatting = .sortedKeys
    let jsonData = try encoder.encode(test)
    
    let jsonString = String(data: jsonData, encoding: .utf8)!
    let expectedJSON = """
    {"value":{"a":"1","b":null,"c":"9223372036854775807"}}
    """
    #expect(jsonString == expectedJSON)
    
    let decoded = try JSONDecoder().decode(CollectionTest<[String: Int64?], [String: StringCodable<Int64>?]>.self, from: jsonData)
    #expect(decoded.value == original)
}

@Test("Nested dictionary with Int64 values")
func nestedDictionaryInt64() throws {
    let original: [String: [String: Int64]] = [
        "outer1": ["inner1": 1, "inner2": 2],
        "outer2": ["inner3": Int64.max, "inner4": Int64.min]
    ]
    
    let test = CollectionTest<[String: [String: Int64]], [String: [String: StringCodable<Int64>]]>(original)
    
    let encoder = JSONEncoder()
    encoder.outputFormatting = .sortedKeys
    let jsonData = try encoder.encode(test)
    
    let jsonString = String(data: jsonData, encoding: .utf8)!
    let expectedJSON = """
    {"value":{"outer1":{"inner1":"1","inner2":"2"},"outer2":{"inner3":"9223372036854775807","inner4":"-9223372036854775808"}}}
    """
    #expect(jsonString == expectedJSON)
    
    let decoded = try JSONDecoder().decode(CollectionTest<[String: [String: Int64]], [String: [String: StringCodable<Int64>]]>.self, from: jsonData)
    #expect(decoded.value == original)
}

@Test("Dictionary containing dictionary with Int64 keys")
func dictionaryContainingInt64KeyedDictionary() throws {
    let original: [String: [Int64: String]] = [
        "group1": [1: "one", 2: "two"],
        "group2": [Int64.max: "max", Int64.min: "min"]
    ]
    
    let test = CollectionTest<[String: [Int64: String]], [String: DictionaryWithCodableWrapperKeys<StringCodable<Int64>, String>]>(original)
    
    let encoder = JSONEncoder()
    encoder.outputFormatting = .sortedKeys
    let jsonData = try encoder.encode(test)
    
    let jsonString = String(data: jsonData, encoding: .utf8)!
    let expectedJSON = """
    {"value":{"group1":{"1":"one","2":"two"},"group2":{"-9223372036854775808":"min","9223372036854775807":"max"}}}
    """
    #expect(jsonString == expectedJSON)
    
    let decoded = try JSONDecoder().decode(CollectionTest<[String: [Int64: String]], [String: DictionaryWithCodableWrapperKeys<StringCodable<Int64>, String>]>.self, from: jsonData)
    #expect(decoded.value == original)
}

@Test("Triple nested dictionary with optional Int64")
func tripleNestedDictionaryOptionalInt64() throws {
    let original: [String: [String: [String: Int64?]]] = [
        "level1": [
            "level2a": ["level3a": 1, "level3b": nil],
            "level2b": ["level3c": Int64.max]
        ]
    ]
    
    let test = CollectionTest<[String: [String: [String: Int64?]]], [String: [String: [String: StringCodable<Int64>?]]]>(original)
    
    let encoder = JSONEncoder()
    encoder.outputFormatting = .sortedKeys
    let jsonData = try encoder.encode(test)
    
    let jsonString = String(data: jsonData, encoding: .utf8)!
    let expectedJSON = """
    {"value":{"level1":{"level2a":{"level3a":"1","level3b":null},"level2b":{"level3c":"9223372036854775807"}}}}
    """
    #expect(jsonString == expectedJSON)
    
    let decoded = try JSONDecoder().decode(CollectionTest<[String: [String: [String: Int64?]]], [String: [String: [String: StringCodable<Int64>?]]]>.self, from: jsonData)
    #expect(decoded.value == original)
}

@Test("Dictionary with arrays of sets of Int64")
func dictionaryWithArraysOfSets() throws {
    let original: [String: [Set<Int64>]] = [
        "group1": [Set([1, 2, 3]), Set([4, 5])],
        "group2": [Set([Int64.max, Int64.min])]
    ]
    
    let test = CollectionTest<[String: [Set<Int64>]], [String: [Set<StringCodable<Int64>>]]>(original)
    
    let encoder = JSONEncoder()
    encoder.outputFormatting = .sortedKeys
    let jsonData = try encoder.encode(test)
    
    // Note: Sets are unordered, so we can't compare exact JSON strings
    // Instead, we verify round-trip encoding/decoding
    let decoded = try JSONDecoder().decode(CollectionTest<[String: [Set<Int64>]], [String: [Set<StringCodable<Int64>>]]>.self, from: jsonData)
    #expect(decoded.value == original)
    
    // Verify that Int64 values are encoded as strings by checking the JSON contains string representations
    let jsonString = String(data: jsonData, encoding: .utf8)!
    #expect(jsonString.contains("\"1\""))
    #expect(jsonString.contains("\"9223372036854775807\""))
    #expect(jsonString.contains("\"-9223372036854775808\""))
}

@Test("Set of Int64")
func setOfInt64() throws {
    let original: Set<Int64> = [1, 2, 3, Int64.max, Int64.min]
    
    let test = CollectionTest<Set<Int64>, Set<StringCodable<Int64>>>(original)
    
    let encoder = JSONEncoder()
    encoder.outputFormatting = .sortedKeys
    let jsonData = try encoder.encode(test)
    
    // Verify round-trip encoding/decoding
    let decoded = try JSONDecoder().decode(CollectionTest<Set<Int64>, Set<StringCodable<Int64>>>.self, from: jsonData)
    #expect(decoded.value == original)
    
    // Verify that Int64 values are encoded as strings
    let jsonString = String(data: jsonData, encoding: .utf8)!
    #expect(jsonString.contains("\"1\""))
    #expect(jsonString.contains("\"2\""))
    #expect(jsonString.contains("\"3\""))
    #expect(jsonString.contains("\"9223372036854775807\""))
    #expect(jsonString.contains("\"-9223372036854775808\""))
}
@Test("Empty array encodes and decodes correctly")
func emptyArray() throws {
    let original: [Int64] = []
    let test = CollectionTest<[Int64], [StringCodable<Int64>]>(original)
    
    let encoder = JSONEncoder()
    let jsonData = try encoder.encode(test)
    let jsonString = String(data: jsonData, encoding: .utf8)!
    #expect(jsonString.contains("[]"))
    
    let decoded = try JSONDecoder().decode(CollectionTest<[Int64], [StringCodable<Int64>]>.self, from: jsonData)
    #expect(decoded.value == original)
    #expect(decoded.value.isEmpty)
}

@Test("Empty set encodes and decodes correctly")
func emptySet() throws {
    let original: Set<Int64> = []
    let test = CollectionTest<Set<Int64>, Set<StringCodable<Int64>>>(original)
    
    let encoder = JSONEncoder()
    let jsonData = try encoder.encode(test)
    let jsonString = String(data: jsonData, encoding: .utf8)!
    #expect(jsonString.contains("[]"))
    
    let decoded = try JSONDecoder().decode(CollectionTest<Set<Int64>, Set<StringCodable<Int64>>>.self, from: jsonData)
    #expect(decoded.value == original)
    #expect(decoded.value.isEmpty)
}

@Test("Empty nested array encodes and decodes correctly")
func emptyNestedArray() throws {
    let original: [[Int64]] = [[], [], []]
    let test = CollectionTest<[[Int64]], [[StringCodable<Int64>]]>(original)
    
    let encoder = JSONEncoder()
    let jsonData = try encoder.encode(test)
    let jsonString = String(data: jsonData, encoding: .utf8)!
    #expect(jsonString.contains("[[],[],[]]"))
    
    let decoded = try JSONDecoder().decode(CollectionTest<[[Int64]], [[StringCodable<Int64>]]>.self, from: jsonData)
    #expect(decoded.value == original)
}

@Test("Invalid value in array throws error")
func invalidValueInArray() throws {
    let jsonString = """
    {"value": ["1", "not-a-number", "3"]}
    """
    let jsonData = jsonString.data(using: .utf8)!
    
    expectThrowsDataCorruptedError("Invalid Int64 string: not-a-number", at: "/value/Index 1") {
        _ = try JSONDecoder().decode(CollectionTest<[Int64], [StringCodable<Int64>]>.self, from: jsonData)
    }
}

@Test("Invalid value in nested array throws error with correct path")
func invalidValueInNestedArray() throws {
    let jsonString = """
    {"value": [["1", "2"], ["3", "invalid"], ["5"]]}
    """
    let jsonData = jsonString.data(using: .utf8)!
    
    expectThrowsDataCorruptedError("Invalid Int64 string: invalid", at: "/value/Index 1/Index 1") {
        _ = try JSONDecoder().decode(CollectionTest<[[Int64]], [[StringCodable<Int64>]]>.self, from: jsonData)
    }
}
// MARK: - Property Wrapper Usage

/**
 A struct using `StringCodable` as a property wrapper, relying on synthesized
 `Codable` conformance rather than a hand-written `init(from:)`/`encode(to:)`.

 This is the usage the `@propertyWrapper` attribute exists to support, and it
 depends on `StringCodable` declaring `init(wrappedValue:)`.
 */
fileprivate struct WrappedUser: Codable, Equatable {
    @StringCodable var id: Int64
    @StringCodable var balance: Double
}

/// A struct assigning default values to wrapped properties, which the compiler
/// only permits when `init(wrappedValue:)` exists.
fileprivate struct WrappedDefaults: Codable, Equatable {
    @StringCodable var id: Int64 = 7
    @StringCodable var count: UInt64 = 0
}

@Test("Property wrapper memberwise init accepts unwrapped values")
func propertyWrapperTakesRawValues() throws {
    let user = WrappedUser(id: 9007199254740993, balance: 1.5)
    #expect(user.id == 9007199254740993)
    #expect(user.balance == 1.5)
}

@Test("Property wrapper encodes as strings")
func propertyWrapperEncodesAsStrings() throws {
    let data = try JSONEncoder().encode(WrappedUser(id: 9007199254740993, balance: 1.5))
    let object = try JSONSerialization.jsonObject(with: data) as! [String: Any]
    #expect(object["id"] as? String == "9007199254740993")
    #expect(object["balance"] as? String == "1.5")
}

@Test("Property wrapper decodes from strings")
func propertyWrapperDecodesFromStrings() throws {
    let json = #"{"id":"9007199254740993","balance":"1.5"}"#.data(using: .utf8)!
    let user = try JSONDecoder().decode(WrappedUser.self, from: json)
    #expect(user.id == 9007199254740993)
    #expect(user.balance == 1.5)
}

@Test("Property wrapper round-trips")
func propertyWrapperRoundTrips() throws {
    let original = WrappedUser(id: -9007199254740993, balance: 3.25)
    let decoded = try JSONDecoder().decode(WrappedUser.self, from: try JSONEncoder().encode(original))
    #expect(decoded == original)
}

@Test("Property wrapper supports default values")
func propertyWrapperSupportsDefaults() throws {
    let defaults = WrappedDefaults()
    #expect(defaults.id == 7)
    #expect(defaults.count == 0)

    let data = try JSONEncoder().encode(defaults)
    let object = try JSONSerialization.jsonObject(with: data) as! [String: Any]
    #expect(object["id"] as? String == "7")
    #expect(object["count"] as? String == "0")
}

@Test("Labeled and unlabeled initializers are equivalent")
func labeledAndUnlabeledInitsAgree() throws {
    #expect(StringCodable(wrappedValue: Int64(42)) == StringCodable(Int64(42)))
    #expect(StringCodable(wrappedValue: Int64(42)).wrappedValue == 42)
}

@Test("Failable initializer still returns nil for a nil value")
func failableInitStillReturnsNil() throws {
    let absent: Int64? = nil
    #expect(StringCodable(absent) == nil)
    #expect(StringCodable(Int64?(5))?.wrappedValue == 5)
}
