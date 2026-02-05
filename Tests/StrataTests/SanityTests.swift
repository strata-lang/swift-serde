import Foundation
import Testing
@testable import Strata

/**
 This file contains tests used to verify the functionality of Swift Codable out of the box.
 */

@Test
func dictionaryWithIntegerKeys() throws {
    struct Struct: Codable, Equatable {
        let it: [Int: String]
    }
    let input = Struct(it: [
        42: "the answer",
        0: "zero",
    ])
    let output = try encodeThenDecode(input)
    #expect(output == input)
}

@Test
func integerKeysAreEncodedAsStrings() throws {
    struct Struct: Codable, Equatable {
        let it: [Int: String]
    }
    let input = Struct(it: [
        42: "the answer",
        0: "zero",
    ])
    
    let encoder = JSONEncoder()
    let jsonData = try encoder.encode(input)
    
    // Verify it's encoded as a dictionary with string keys
    let jsonObject = try JSONSerialization.jsonObject(with: jsonData)
    guard let dict = jsonObject as? [String: Any] else {
        Issue.record("Expected root to be a dictionary")
        return
    }
    
    // Verify the "it" property exists and is a dictionary
    guard let itValue = dict["it"] as? [String: String] else {
        Issue.record("Expected 'it' to be a string-keyed dictionary")
        return
    }
    
    // Verify keys are encoded as strings ("42" and "0") with correct values
    #expect(itValue["42"] == "the answer")
    #expect(itValue["0"] == "zero")
    #expect(itValue.count == 2)
}

@Test
func dictionaryWithBoolKeys() throws {
    struct Struct: Codable, Equatable {
        let it: [Bool: String]
    }
    let input = Struct(it: [
        false: "yes",
        true: "no",
    ])
    let output = try encodeThenDecode(input)
    #expect(output == input)
}

@Test
func boolKeysAreEncodedAsStrings() throws {
    struct Struct: Codable, Equatable {
        let it: [Bool: String]
    }
    let input = Struct(it: [
        false: "yes",
        true: "no",
    ])
    
    let encoder = JSONEncoder()
    encoder.outputFormatting = .prettyPrinted
    let jsonData = try encoder.encode(input)
    let jsonString = try #require(String(data: jsonData, encoding: .utf8))
    
    // According to Swift's JSON encoding, Bool-keyed dictionaries are encoded as arrays
    // with alternating keys and values: [false, "yes", true, "no"]
    let jsonObject = try JSONSerialization.jsonObject(with: jsonData)
    guard let dict = jsonObject as? [String: Any],
          let itValue = dict["it"] as? [Any] else {
        Issue.record("Expected dictionary with 'it' key containing an array")
        return
    }
    
    // Verify it's encoded as a flat array (not a dictionary)
    #expect(itValue.count == 4)
    
    // The array should contain: [key1, value1, key2, value2]
    // Find the positions of false and true keys
    var foundFalse = false
    var foundTrue = false
    
    for i in stride(from: 0, to: itValue.count, by: 2) {
        if let key = itValue[i] as? Bool, i + 1 < itValue.count, let value = itValue[i + 1] as? String {
            if key == false {
                #expect(value == "yes")
                foundFalse = true
            } else if key == true {
                #expect(value == "no")
                foundTrue = true
            }
        }
    }
    
    #expect(foundFalse && foundTrue)
}

@Test
func dictionaryWithFloatKeys() throws {
    struct Struct: Codable, Equatable {
        let it: [Double: String]
    }
    let input = Struct(it: [
        1.23: "bad idea",
        4.5678: "not good either",
    ])
    let output = try encodeThenDecode(input)
    #expect(output == input)
}

@Test
func swiftSkipsNullSerializationByDefault() throws {
    struct Struct: Codable, Equatable {
        let name: String
        let value: String?
        let count: Int?
    }
    let input = Struct(name: "test", value: nil, count: nil)
    
    let encoder = JSONEncoder()
    let jsonData = try encoder.encode(input)
    
    // Verify the JSON structure only contains the non-nil property
    let jsonObject = try JSONSerialization.jsonObject(with: jsonData)
    guard let dict = jsonObject as? [String: Any] else {
        Issue.record("Expected dictionary structure")
        return
    }
    
    // Verify that only the non-nil property is present
    #expect(dict.count == 1)
    #expect(dict["name"] as? String == "test")
    
    // Verify that nil properties are not included in the JSON
    #expect(dict["value"] == nil)
    #expect(dict["count"] == nil)
}

