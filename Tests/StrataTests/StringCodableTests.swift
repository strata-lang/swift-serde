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
        self.value = try container.decode(StringCodable<T>.self, forKey: .value).unwrap()
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(StringCodable(self.value), forKey: .value)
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
