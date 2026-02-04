import Foundation
import Testing
@testable import Strata

fileprivate struct TestModel<T: Hashable & Codable & LosslessStringConvertible>: Codable, Equatable {
    let keys: [T: String]
    let values: [String: T]
    let keysAndValues: [T: T]
    let optionalValues: [String: T?]
    let keysAndOptionalValues: [T: T?]

    enum CodingKeys: String, CodingKey {
        case keys
        case values
        case keysAndValues
        case optionalValues
        case keysAndOptionalValues
    }

    init(keys: [T: String], values: [String: T], keysAndValues: [T: T], optionalValues: [String: T?], keysAndOptionalValues: [T: T?]) {
        self.keys = keys
        self.values = values
        self.keysAndValues = keysAndValues
        self.optionalValues = optionalValues
        self.keysAndOptionalValues = keysAndOptionalValues
    }

    init(from: Decoder) throws {
        let container = try from.container(keyedBy: CodingKeys.self)
        self.keys = try container.decodeWrapper(DictionaryWithCodableWrapperKeys<StringCodable<T>, String>.self, forKey: .keys)
        self.values = try container.decodeWrapper(DictionaryWithCodableWrapperValues<StringCodable<T>>.self, forKey: .values)
        self.keysAndValues = try container.decodeWrapper(DictionaryWithCodableWrapperKeysAndValues<StringCodable<T>, StringCodable<T>>.self, forKey: .keysAndValues)
        
        // Decode optional values manually using StringCodable<T>?
        let optionalValuesWrapper = try container.decode([String: StringCodable<T>?].self, forKey: .optionalValues)
        self.optionalValues = optionalValuesWrapper.mapValues { $0?.unwrap() }
        
        let keysAndOptionalValuesDecoded = try container.decodeWrapper(DictionaryWithCodableWrapperKeys<StringCodable<T>, StringCodable<T>?>.self, forKey: .keysAndOptionalValues)
        self.keysAndOptionalValues = keysAndOptionalValuesDecoded.mapValues { $0?.unwrap() }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(DictionaryWithCodableWrapperKeys<StringCodable<T>, String>(keys), forKey: .keys)
        try container.encode(DictionaryWithCodableWrapperValues<StringCodable<T>>(values), forKey: .values)
        try container.encode(DictionaryWithCodableWrapperKeysAndValues<StringCodable<T>, StringCodable<T>>(keysAndValues), forKey: .keysAndValues)
        
        // Encode optional values manually using StringCodable<T>?
        let optionalValuesWrapper = optionalValues.mapValues { $0.map { StringCodable($0) } }
        try container.encode(optionalValuesWrapper, forKey: .optionalValues)
        
        let keysAndOptionalValuesWrapper = keysAndOptionalValues.mapValues { $0.map { StringCodable($0) } }
        try container.encode(DictionaryWithCodableWrapperKeys<StringCodable<T>, StringCodable<T>?>(keysAndOptionalValuesWrapper), forKey: .keysAndOptionalValues)
    }
}

@Test("Int64 dictionaries encode and decode with string values")
func int64DictionariesRoundTrip() throws {
    let input = TestModel<Int64>(
        keys: [
            -9223372036854775808: "min",
            0: "zero",
            9223372036854775807: "max"
        ],
        values: [
            "min": -9223372036854775808,
            "zero": 0,
            "max": 9223372036854775807
        ],
        keysAndValues: [
            -9223372036854775808: -1,
            0: 0,
            9223372036854775807: 1
        ],
        optionalValues: [
            "some": 42,
            "none": nil,
            "another": 100
        ],
        keysAndOptionalValues: [
            -1: -1,
            0: nil,
            1: 1
        ]
    )
    
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys]
    let jsonData = try encoder.encode(input)
    let jsonString = String(data: jsonData, encoding: .utf8)!
    
    let expectedJSON = "{\"keys\":{\"-9223372036854775808\":\"min\",\"0\":\"zero\",\"9223372036854775807\":\"max\"},\"keysAndOptionalValues\":{\"-1\":\"-1\",\"0\":null,\"1\":\"1\"},\"keysAndValues\":{\"-9223372036854775808\":\"-1\",\"0\":\"0\",\"9223372036854775807\":\"1\"},\"optionalValues\":{\"another\":\"100\",\"none\":null,\"some\":\"42\"},\"values\":{\"max\":\"9223372036854775807\",\"min\":\"-9223372036854775808\",\"zero\":\"0\"}}"
    #expect(jsonString == expectedJSON)
    
    let decoder = JSONDecoder()
    let output = try decoder.decode(TestModel<Int64>.self, from: jsonData)
    #expect(output == input)
}

@Test("Bool dictionaries encode and decode with string values")
func boolDictionariesRoundTrip() throws {
    let input = TestModel<Bool>(
        keys: [
            true: "yes",
            false: "no"
        ],
        values: [
            "yes": true,
            "no": false
        ],
        keysAndValues: [
            true: false,
            false: true
        ],
        optionalValues: [
            "maybe": true,
            "unknown": nil
        ],
        keysAndOptionalValues: [
            true: nil,
            false: false
        ]
    )
    
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys]
    let jsonData = try encoder.encode(input)
    let jsonString = String(data: jsonData, encoding: .utf8)!
    
    let expectedJSON = "{\"keys\":{\"false\":\"no\",\"true\":\"yes\"},\"keysAndOptionalValues\":{\"false\":\"false\",\"true\":null},\"keysAndValues\":{\"false\":\"true\",\"true\":\"false\"},\"optionalValues\":{\"maybe\":\"true\",\"unknown\":null},\"values\":{\"no\":\"false\",\"yes\":\"true\"}}"
    #expect(jsonString == expectedJSON)
    
    let decoder = JSONDecoder()
    let output = try decoder.decode(TestModel<Bool>.self, from: jsonData)
    #expect(output == input)
}

@Test("Float dictionaries encode and decode with string values")
func floatDictionariesRoundTrip() throws {
    let input = TestModel<Float>(
        keys: [
            1.5: "one-half",
            0.0: "zero",
            -3.14: "negative-pi"
        ],
        values: [
            "one-half": 1.5,
            "zero": 0.0,
            "negative-pi": -3.14
        ],
        keysAndValues: [
            1.5: 2.5,
            0.0: 0.0,
            -3.14: 3.14
        ],
        optionalValues: [
            "exists": 7.5,
            "missing": nil
        ],
        keysAndOptionalValues: [
            1.0: 2.0,
            2.0: nil
        ]
    )
    
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys]
    let jsonData = try encoder.encode(input)
    let jsonString = String(data: jsonData, encoding: .utf8)!
    
    let expectedJSON = "{\"keys\":{\"-3.14\":\"negative-pi\",\"0.0\":\"zero\",\"1.5\":\"one-half\"},\"keysAndOptionalValues\":{\"1.0\":\"2.0\",\"2.0\":null},\"keysAndValues\":{\"-3.14\":\"3.14\",\"0.0\":\"0.0\",\"1.5\":\"2.5\"},\"optionalValues\":{\"exists\":\"7.5\",\"missing\":null},\"values\":{\"negative-pi\":\"-3.14\",\"one-half\":\"1.5\",\"zero\":\"0.0\"}}"
    #expect(jsonString == expectedJSON)
    
    let decoder = JSONDecoder()
    let output = try decoder.decode(TestModel<Float>.self, from: jsonData)
    #expect(output == input)
}

@Test("Decode mixed native and string representations")
func decodeMixedNativeAndStringRepresentations() throws {
    let jsonString = """
    {
      "keys": {
        "-9223372036854775808": "min",
        "0": "zero",
        "9223372036854775807": "max"
      },
      "values": {
        "min": "-9223372036854775808",
        "zero": 0,
        "max": 9223372036854775807
      },
      "keysAndValues": {
        "-9223372036854775808": -1,
        "0": "0",
        "9223372036854775807": "1"
      },
      "optionalValues": {
        "some": "42",
        "none": null,
        "another": 100
      },
      "keysAndOptionalValues": {
        "-1": -1,
        "0": null,
        "1": "1"
      }
    }
    """
    
    let decoder = JSONDecoder()
    let jsonData = jsonString.data(using: .utf8)!
    let output = try decoder.decode(TestModel<Int64>.self, from: jsonData)
    
    let expected = TestModel<Int64>(
        keys: [
            -9223372036854775808: "min",
            0: "zero",
            9223372036854775807: "max"
        ],
        values: [
            "min": -9223372036854775808,
            "zero": 0,
            "max": 9223372036854775807
        ],
        keysAndValues: [
            -9223372036854775808: -1,
            0: 0,
            9223372036854775807: 1
        ],
        optionalValues: [
            "some": 42,
            "none": nil,
            "another": 100
        ],
        keysAndOptionalValues: [
            -1: -1,
            0: nil,
            1: 1
        ]
    )
    
    #expect(output == expected)
}

@Test("decodeWrapperIfPresent handles optional wrapper fields")
func decodeWrapperIfPresent() throws {
    struct ModelWithOptionalField: Codable, Equatable {
        let requiredId: Int64
        let optionalId: Int64?
        
        enum CodingKeys: String, CodingKey {
            case requiredId
            case optionalId
        }
        
        init(requiredId: Int64, optionalId: Int64?) {
            self.requiredId = requiredId
            self.optionalId = optionalId
        }
        
        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            self.requiredId = try container.decodeWrapper(StringCodable<Int64>.self, forKey: .requiredId)
            self.optionalId = try container.decodeWrapperIfPresent(StringCodable<Int64>.self, forKey: .optionalId)
        }
        
        func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(StringCodable(requiredId), forKey: .requiredId)
            try container.encode(optionalId.map { StringCodable($0) }, forKey: .optionalId)
        }
    }
    
    // Test with value present
    let withValue = ModelWithOptionalField(requiredId: 100, optionalId: 200)
    let encodedWithValue = try JSONEncoder().encode(withValue)
    let decodedWithValue = try JSONDecoder().decode(ModelWithOptionalField.self, from: encodedWithValue)
    #expect(decodedWithValue == withValue)
    #expect(decodedWithValue.optionalId == 200)
    
    // Test with nil value
    let withNil = ModelWithOptionalField(requiredId: 100, optionalId: nil)
    let encodedWithNil = try JSONEncoder().encode(withNil)
    let decodedWithNil = try JSONDecoder().decode(ModelWithOptionalField.self, from: encodedWithNil)
    #expect(decodedWithNil == withNil)
    #expect(decodedWithNil.optionalId == nil)
    
    // Test with missing key
    let jsonMissingKey = """
    {"requiredId": "999"}
    """
    let decodedMissingKey = try JSONDecoder().decode(ModelWithOptionalField.self, from: jsonMissingKey.data(using: .utf8)!)
    #expect(decodedMissingKey.requiredId == 999)
    #expect(decodedMissingKey.optionalId == nil)
}
@Test("Empty dictionary encodes and decodes correctly")
func emptyDictionary() throws {
    struct Model: Codable, Equatable {
        let dict: [Int64: String]
        
        enum CodingKeys: String, CodingKey {
            case dict
        }
        
        init(dict: [Int64: String]) {
            self.dict = dict
        }
        
        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            self.dict = try container.decodeWrapper(DictionaryWithCodableWrapperKeys<StringCodable<Int64>, String>.self, forKey: .dict)
        }
        
        func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(DictionaryWithCodableWrapperKeys<StringCodable<Int64>, String>(dict), forKey: .dict)
        }
    }
    
    let input = Model(dict: [:])
    let encoded = try JSONEncoder().encode(input)
    let jsonString = String(data: encoded, encoding: .utf8)!
    #expect(jsonString.contains("{}"))
    
    let decoded = try JSONDecoder().decode(Model.self, from: encoded)
    #expect(decoded == input)
    #expect(decoded.dict.isEmpty)
}

@Test("Invalid dictionary key throws error")
func invalidDictionaryKey() throws {
    let jsonString = """
    {"dict": {"not-a-number": "value"}}
    """
    
    struct Model: Codable {
        let dict: [Int64: String]
        
        enum CodingKeys: String, CodingKey {
            case dict
        }
        
        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            self.dict = try container.decodeWrapper(DictionaryWithCodableWrapperKeys<StringCodable<Int64>, String>.self, forKey: .dict)
        }
        
        func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(DictionaryWithCodableWrapperKeys<StringCodable<Int64>, String>(dict), forKey: .dict)
        }
    }
    
    let jsonData = jsonString.data(using: .utf8)!
    expectThrowsDataCorruptedError("Invalid Int64 key: not-a-number", at: "/dict/not-a-number") {
        _ = try JSONDecoder().decode(Model.self, from: jsonData)
    }
}

@Test("Invalid dictionary value throws error")
func invalidDictionaryValue() throws {
    let jsonString = """
    {"dict": {"key": "invalid-int"}}
    """
    
    struct Model: Codable {
        let dict: [String: Int64]
        
        enum CodingKeys: String, CodingKey {
            case dict
        }
        
        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            self.dict = try container.decodeWrapper(DictionaryWithCodableWrapperValues<StringCodable<Int64>>.self, forKey: .dict)
        }
        
        func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(DictionaryWithCodableWrapperValues<StringCodable<Int64>>(dict), forKey: .dict)
        }
    }
    
    let jsonData = jsonString.data(using: .utf8)!
    expectThrowsDataCorruptedError("Invalid Int64 string: invalid-int", at: "/dict/key") {
        _ = try JSONDecoder().decode(Model.self, from: jsonData)
    }
}