import Foundation
import Testing
@testable import Strata

/**
 This file contains tests used to verify the functionality of Swift Codable out of the box.
 */

/// Generic struct for testing key encoding
fileprivate struct KeyTestStruct<K: Codable & Hashable>: Codable {
    let it: [K: String]
}

/// Generic function to test that integer keys are encoded as strings in JSON
func testIntegerKeysAreEncodedAsStrings<T: FixedWidthInteger & Codable & Hashable>(
    _ type: T.Type,
    key1: T,
    key2: T,
    typeName: String
) throws {
    let input = KeyTestStruct(it: [
        key1: "first value",
        key2: "second value",
    ])
    
    let encoder = JSONEncoder()
    let jsonData = try encoder.encode(input)
    
    // Verify it's encoded as a dictionary with string keys
    let jsonObject = try JSONSerialization.jsonObject(with: jsonData)
    guard let dict = jsonObject as? [String: Any] else {
        Issue.record("[\(typeName)] Expected root to be a dictionary")
        return
    }
    
    guard let itValue = dict["it"] as? [String: String] else {
        Issue.record("[\(typeName)] Expected 'it' to be a string-keyed dictionary")
        return
    }
    
    // Verify keys are encoded as strings with correct values
    let key1String = String(describing: key1)
    let key2String = String(describing: key2)
    #expect(itValue[key1String] == "first value", "[\(typeName)] key \(key1String)")
    #expect(itValue[key2String] == "second value", "[\(typeName)] key \(key2String)")
    #expect(itValue.count == 2, "[\(typeName)] count")
}

/// Generic function to test that keys are encoded as a flat array with alternating keys and values
func testKeysAreEncodedAsArray<T: Codable & Hashable & Equatable>(
    _ type: T.Type,
    key1: T,
    key2: T,
    typeName: String
) throws {
    let input = KeyTestStruct(it: [
        key1: "first value",
        key2: "second value",
    ])
    
    let encoder = JSONEncoder()
    let jsonData = try encoder.encode(input)
    
    // Verify it's encoded as a flat array with alternating keys and values
    let jsonObject = try JSONSerialization.jsonObject(with: jsonData)
    guard let dict = jsonObject as? [String: Any] else {
        Issue.record("[\(typeName)] Expected root to be a dictionary")
        return
    }
    
    guard let itValue = dict["it"] as? [Any] else {
        Issue.record("[\(typeName)] Expected 'it' to be an array")
        return
    }
    
    // Verify it's a flat array with 4 elements (key, value, key, value)
    #expect(itValue.count == 4, "[\(typeName)] array count")
    
    // Verify the array contains alternating keys and values
    var foundFirst = false
    var foundSecond = false
    
    for i in stride(from: 0, to: itValue.count, by: 2) {
        if i + 1 < itValue.count {
            let keyValue = itValue[i]
            let valueString = itValue[i + 1] as? String
            
            if let key = keyValue as? T {
                if key == key1 {
                    #expect(valueString == "first value", "[\(typeName)] value for key1")
                    foundFirst = true
                } else if key == key2 {
                    #expect(valueString == "second value", "[\(typeName)] value for key2")
                    foundSecond = true
                }
            }
        }
    }
    
    #expect(foundFirst && foundSecond, "[\(typeName)] both keys found")
}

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
func allIntegerTypesEncodingBehavior() throws {
    // Only Int keys are encoded as string-keyed dictionaries
    try testIntegerKeysAreEncodedAsStrings(Int.self, key1: 42, key2: 0, typeName: "Int")
    
    // All other integer types are encoded as flat arrays (similar to Bool keys)
    // with alternating keys and values: [42, "first value", 0, "second value"]
    
    // Test all signed integer types (except Int)
    try testKeysAreEncodedAsArray(Int8.self, key1: 42, key2: 0, typeName: "Int8")
    try testKeysAreEncodedAsArray(Int16.self, key1: 42, key2: 0, typeName: "Int16")
    try testKeysAreEncodedAsArray(Int32.self, key1: 42, key2: 0, typeName: "Int32")
    try testKeysAreEncodedAsArray(Int64.self, key1: 42, key2: 0, typeName: "Int64")
    
    // Test all unsigned integer types
    try testKeysAreEncodedAsArray(UInt.self, key1: 42, key2: 0, typeName: "UInt")
    try testKeysAreEncodedAsArray(UInt8.self, key1: 42, key2: 0, typeName: "UInt8")
    try testKeysAreEncodedAsArray(UInt16.self, key1: 42, key2: 0, typeName: "UInt16")
    try testKeysAreEncodedAsArray(UInt32.self, key1: 42, key2: 0, typeName: "UInt32")
    try testKeysAreEncodedAsArray(UInt64.self, key1: 42, key2: 0, typeName: "UInt64")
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

