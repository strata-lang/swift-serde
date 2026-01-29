import Foundation
import Testing
@testable import Strata

struct Just<T: Codable & LosslessStringConvertible & Equatable>: Codable, Equatable {
    let value: T
    
    enum CodingKeys: String, CodingKey {
        case value
    }
    
    init(_ value: T) {
        self.value = value
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.value = try container.decodeLosslessStringConvertible(T.self, forKey: .value)
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeLosslessStringConvertible(self.value, forKey: .value)
    }
}

struct TestData: Codable, Equatable {
    let i64: Int64?
    let u64: UInt64?
    let bool: Bool?
    let i64Array: [Int64]?
    let i64NestedArray: [[Int64]]?
    // TODO: array and nestedArray where the inner value is optional.
    let u64ValueDict: [String: UInt64]?
    // TODO: dictionaries with optional values
    let i64KeyDict: [Int64: String]?
    let i64KeyValueDict: [Int64: UInt64]?
    let boolKeyDict: [Bool: String]?
    let string: String?
    
    enum CodingKeys: String, CodingKey {
        case i64
        case u64
        case bool
        case i64Array
        case i64NestedArray
        case u64ValueDict
        case i64KeyDict
        case i64KeyValueDict
        case boolKeyDict
        case string
    }
    
    init(
        i64: Int64? = nil,
        u64: UInt64? = nil,
        bool: Bool? = nil,
        i64Array: [Int64]? = nil,
        i64NestedArray: [[Int64]]? = nil,
        u64ValueDict: [String: UInt64]? = nil,
        i64KeyDict: [Int64: String]? = nil,
        i64KeyValueDict: [Int64: UInt64]? = nil,
        boolKeyDict: [Bool: String]? = nil,
        nestedArray: [[Int64]]? = nil,
        string: String? = nil
    ) {
        self.i64 = i64
        self.u64 = u64
        self.bool = bool
        self.i64Array = i64Array
        self.i64NestedArray = i64NestedArray
        self.u64ValueDict = u64ValueDict
        self.i64KeyDict = i64KeyDict
        self.i64KeyValueDict = i64KeyValueDict
        self.boolKeyDict = boolKeyDict
        self.string = string
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        // Decode scalar values encoded as strings.
        self.i64 = try container.decodeIfPresent(StringCodable<Int64>.self, forKey: .i64)?.unwrap()
        self.u64 = try container.decodeIfPresent(StringCodable<UInt64>.self, forKey: .u64)?.unwrap()
        self.bool = try container.decodeIfPresent(StringCodable<Bool>.self, forKey: .bool)?.unwrap()
        
        // Decode an array of scalar values encoded as strings.
        self.i64Array = try container.decodeIfPresent([StringCodable<Int64>].self, forKey: .i64Array)?.unwrap()
//        self.i64NestedArray = try container.decodeLosslessStringConvertibleArrayIfPresent([[Int64]].self, forKey: .i64Array)
        self.i64NestedArray = nil // TODO: Implement nested array decoding
        
        // Decode a dictionary with scalar values encoded as strings.
        self.u64ValueDict = try container.decodeIfPresent(DictionaryWithStringCodableValues<UInt64>.self, forKey: .u64ValueDict)?.unwrap()

        
        // Decode dictionaries with scalar keys encoded as strings.
        self.i64KeyDict = try container.decodeIfPresent(DictionaryWithStringCodableKeys<Int64, String>.self, forKey: .i64KeyDict)?.unwrap()
        self.boolKeyDict = try container.decodeIfPresent(DictionaryWithStringCodableKeys<Bool, String>.self, forKey: .boolKeyDict)?.unwrap()

        // Decode a dictionary with scalar keys and values encoded as strings.
        self.i64KeyValueDict = try container.decodeIfPresent(DictionaryWithStringCodableKeysAndValues<Int64, UInt64>.self, forKey: .i64KeyValueDict)?.unwrap()
        
        // Just decode a plain old string.
        self.string = try container.decodeIfPresent(String.self, forKey: .string)
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        
        // Encode scalar values as strings
        try container.encodeIfPresent(StringCodable(self.i64), forKey: .i64)
        try container.encodeIfPresent(StringCodable(self.u64), forKey: .u64)
        try container.encodeIfPresent(StringCodable(self.bool), forKey: .bool)
        
        // Encode an array of scalar values as strings
        try container.encodeLosslessStringConvertibleArrayIfPresent(self.i64Array, forKey: .i64Array)
//        try container.encodeLosslessStringConvertibleArrayIfPresent(self.i64NestedArray, forKey: .i64NestedArray)
        
        // Encode a dictionary with scalar values as strings
        try container.encodeIfPresent(DictionaryWithStringCodableValues(self.u64ValueDict), forKey: .u64ValueDict)
        
        // Encode dictionaries with scalar keys as strings
        try container.encodeIfPresent(DictionaryWithStringCodableKeys(self.i64KeyDict), forKey: .i64KeyDict)
        try container.encodeIfPresent(DictionaryWithStringCodableKeys(self.boolKeyDict), forKey: .boolKeyDict)
        
        // Encode a dictionary with both scalar keys and values as strings
        try container.encodeIfPresent(DictionaryWithStringCodableKeysAndValues(self.i64KeyValueDict), forKey: .i64KeyValueDict)
        
        // Just encode a plain old string.
        try container.encode(self.string, forKey: .string)
    }
}

@Suite struct LosslessConvertibleStringCodingTests {
    let encoder: JSONEncoder
    let decoder: JSONDecoder
    
    init() {
        encoder = JSONEncoder()
        encoder.outputFormatting = .prettyPrinted
        
        decoder = JSONDecoder()
    }
    
    func encodeThenDecode<T: Codable>(_ codable: T) throws -> T {
        let jsonData = try encoder.encode(codable)
        if let jsonString = String(data: jsonData, encoding: .utf8) {
            print(jsonString)
        }
        return try decoder.decode(T.self, from: jsonData)
    }
    
    @Test("Int64 and UInt64 extrema")
    func sixtyFourBitIntegerMaximums() throws {
        let input = TestData(
            i64: Int64.max,
            u64: UInt64.max,
            i64Array: [Int64.max, Int64.min],
//            i64NestedArray: [[Int64.max, Int64.min], [-1, 0, 1]],
            u64ValueDict: [
                "min": UInt64.min,
                "max": UInt64.max
            ],
            i64KeyDict: [
                Int64.min: "min",
                Int64.max: "max",
            ],
            i64KeyValueDict: [
                Int64.min: UInt64.min,
                Int64.max: UInt64.max,
            ]
        )
        let output = try encodeThenDecode(input)
        #expect(input == output)
    }
    
    @Test("Int64 and UInt64 property minimums")
    func sixtyFourBitIntegerPropertyMinimums() throws {
        let input = TestData(
            i64: Int64.min,
            u64: UInt64.min
        )
        let output = try encodeThenDecode(input)
        #expect(output.i64 == Int64.min)
        #expect(output.u64 == UInt64.min)
    }
    
    @Test("Encode and then decode all of the TestData cases")
    func everythingRoundTrip() throws {
        let input = TestData(
            i64: 9000000000000000000,
            u64: 18000000000000000000,
            bool: true,
            i64Array: [-9000000000000000000, -42, 0, 42, 9000000000000000000],
            u64ValueDict: [
                "big": 9000000000000000000,
                "zero": 0
            ],
            i64KeyDict: [
                -42: "negative",
                 0: "zero",
                 42: "positive"
            ],
            i64KeyValueDict: [
                -42: 9000000000000000000,
                 0: 0,
                 41: 67
            ],
            boolKeyDict: [
                true: "yes, YES, Y, TRUE, TrUe",
                false: "no, NO, N, FALSE, fAlSe"
            ],
            string: "Hello, world!"
        )
        let output = try encodeThenDecode(input)
        #expect(output.i64 == 9000000000000000000)
        #expect(output.u64 == 18000000000000000000)
        #expect(output.bool == true)
        #expect(output.i64Array == [-9000000000000000000, -42, 0, 42, 9000000000000000000])
        #expect(output.u64ValueDict == [
            "big": 9000000000000000000,
            "zero": 0
        ])
        #expect(output.i64KeyDict == [
            -42: "negative",
             0: "zero",
             42: "positive"
        ])
        #expect(output.i64KeyValueDict == [
            -42: 9000000000000000000,
             0: 0,
             41: 67
        ])
        #expect(output.boolKeyDict == [
            true: "yes, YES, Y, TRUE, TrUe",
            false: "no, NO, N, FALSE, fAlSe"
        ])
        #expect(output.string == "Hello, world!")
    }
    
    /**
     The LosslessStringConvertible decode functions should be able to decode native representations as well as strings.
     JSON does not support numeric or boolean keys so those cases are not included in this test.
     Notably, the size of some numbers in this test case exceeds what can be represented safely in JavaScript.
     */
    @Test("JSON contains bools and numbers NOT encoded as strings")
    func decodeNativeRepresentations() throws {
        let jsonString = """
        {
          "i64KeyValueDict" : {
            "41" : 67,
            "-42" : 9000000000000000000,
            "0" : 0
          },
          "u64" : 18000000000000000000,
          "u64ValueDict" : {
            "big" : 9000000000000000000,
            "zero" : 0
          },
          "i64" : 9000000000000000000,
          "i64Array" : [
            -9000000000000000000,
            -42,
            0,
            42,
            9000000000000000000
          ],
          "bool": true,
        }
        """
        let jsonData = jsonString.data(using: .utf8)!
        let output = try decoder.decode(TestData.self, from: jsonData)
        #expect(output.i64 == 9000000000000000000)
        #expect(output.u64 == 18000000000000000000)
        #expect(output.bool == true)
        #expect(output.i64Array == [-9000000000000000000, -42, 0, 42, 9000000000000000000])
        #expect(output.u64ValueDict == [
            "big": 9000000000000000000,
            "zero": 0
        ])
        #expect(output.i64KeyValueDict == [
            -42: 9000000000000000000,
             0: 0,
             41: 67
        ])
    }
    
    @Test("JSON contains bools and numbers NOT encoded as strings")
    func decodeMixedNativeAndStringRepresentations() throws {
        let jsonString = """
        {
          "i64KeyValueDict" : {
            "41" : "67",
            "-42" : 9000000000000000000,
            "0" : 0
          },
          "u64" : "18000000000000000000",
          "u64ValueDict" : {
            "big" : 9000000000000000000,
            "zero" : "0"
          },
          "i64" : 9000000000000000000,
          "i64Array" : [
            "-9000000000000000000",
            -42,
            0,
            "42",
            9000000000000000000
          ],
          "bool": true,
        }
        """
        let jsonData = jsonString.data(using: .utf8)!
        let output = try decoder.decode(TestData.self, from: jsonData)
        #expect(output.i64 == 9000000000000000000)
        #expect(output.u64 == 18000000000000000000)
        #expect(output.bool == true)
        #expect(output.i64Array == [-9000000000000000000, -42, 0, 42, 9000000000000000000])
        #expect(output.u64ValueDict == [
            "big": 9000000000000000000,
            "zero": 0
        ])
        #expect(output.i64KeyValueDict == [
            -42: 9000000000000000000,
             0: 0,
             41: 67
        ])
    }
    
    /*
     https://forums.swift.org/t/swift-testing-whats-the-recommend-approach-to-test-throwing-function/70806/2
     */
    @Test("Invalid bool strings")
    func invalidBools() throws {
        let jsonString = """
        {
          "value": "yes"
        }
        """
        let jsonData = jsonString.data(using: .utf8)!
        expectThrowsDataCorruptedError("Invalid Bool string: yes", at: "/value") {
            _ = try decoder.decode(Just<Bool>.self, from: jsonData)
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
            _ = try decoder.decode(Just<Int64>.self, from: jsonData)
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
            _ = try decoder.decode(Just<Int64>.self, from: jsonData)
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
            _ = try decoder.decode(Just<UInt64>.self, from: jsonData)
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
            _ = try decoder.decode(Just<UInt64>.self, from: jsonData)
        }
    }
    
    @Test()
    func nestedArrays() throws {
        
    }
        
    @Test("Apply the StringCodable wrapper")
    func stringCodableWrapper() async throws {
        struct Sample: Codable, Equatable {
            let p: StringCodable<Int64>
            let a2: [[StringCodable<Int64>]]
            let dkv: [StringCodable<Int64>: StringCodable<Int64>]
            let dk: [StringCodable<UInt64>: String]
            let dv: [String: StringCodable<Int64>]
            let d2kv: [String: [StringCodable<Int64>: StringCodable<Int64>]]
        }
        let input = Sample(
            p: .init(42),
            a2: [
                [.init(1), .init(2)],
                [.init(3), .init(4)]
            ],
            dkv: [
                .init(1): .init(10), 
                .init(2): .init(20)
            ],
            dk: [
                .init(1): "one",
                .init(2): "two"
            ],
            dv: [
                "one": .init(1), 
                "two": .init(2)
            ],
            d2kv: [
                "group1": [.init(1): .init(10), .init(2): .init(20)], 
                "group2": [.init(3): .init(30), .init(4): .init(40)]
            ]
        )
        let output = try encodeThenDecode(input)
        #expect(output == input)
    }
    
    // TODO: Invalid values in arrays, dictionary keys, and dictionary values.
    // TODO: Try floating point values.
    // TODO: Try floating point values that would result in precision loss when converted.
    // TODO: STOP including invalid values in error messages (could leak PII) ... consider a feature flag to enable/disable.
    // TODO: Test encoding/decoding an empty array
    // TODO: Test encoding/decoding empty dictionaries
    
    // TODO: Support a feature flag to NOT encode as strings.
    // TODO: Support sets
    
    
    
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
    
    /*
     TODO: Fix this. It generates this JSON.
     {
       "it" : [
         true,
         "no",
         false,
         "yes"
       ]
     }
     */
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
    
    /*
     TODO: Fix this. It generates this JSON. (Using floats as keys is a bad idea anyway.)
     {
       "it" : [
         1.23,
         "bad idea",
         4.5678,
         "not good either"
       ]
     }
     */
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
}

func expectThrowsDataCorruptedError(
    _ debugDescription: String,
    at jsonPointer: String,
    body: () throws -> ()
) {
    do {
        try body()
        Issue.record("Expected an error but none was thrown.")
    }
    catch {
        guard case let DecodingError.dataCorrupted(context) = error else {
            Issue.record("Expected DecodingError.dataCorrupted, got: \(error)")
            return
        }
        #expect(context.debugDescription == debugDescription)
        #expect(context.jsonPointer == jsonPointer)
    }
}
