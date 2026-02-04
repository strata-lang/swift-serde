import Foundation
import Testing
import Strata

@Test("Nested dictionaries with DictionaryWrappingStrategy")
func nestedDictionariesWithStrategy() throws {
    struct Model: Codable {
        // Outer dict: String keys, no wrapping needed
        // Inner dict: Int64 keys and values, both need wrapping
        let nested: [String: [Int64: Int64]]
        
        enum CodingKeys: String, CodingKey {
            case nested
        }
        
        init(nested: [String: [Int64: Int64]]) {
            self.nested = nested
        }
        
        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            
            // CURRENT APPROACH: Use native Dictionary extension
            // The outer dict has Value = DictionaryWithCodableWrapperKeysAndValues which is a CodableWrapper
            self.nested = try container.decodeWrapper(
                [String: DictionaryWithCodableWrapperKeysAndValues<StringCodable<Int64>, StringCodable<Int64>>].self,
                forKey: .nested
            )
            
            // QUESTION: Could we use DictionaryWrappingStrategy here?
            // Something like this would be ideal:
            // self.nested = try container.decodeDictionary(
            //     .wrappingNestedValues(.wrappingKeysAndValues(Int64.self, Int64.self)),
            //     forKey: .nested
            // )
        }
        
        func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            
            // Same for encoding - use native Dictionary extension
            try container.encode(
                [String: DictionaryWithCodableWrapperKeysAndValues<StringCodable<Int64>, StringCodable<Int64>>](
                    self.nested
                ),
                forKey: .nested
            )
        }
    }
    
    let input = Model(nested: [
        "group1": [1: 100, 2: 200],
        "group2": [3: 300, 4: 400]
    ])
    
    let encoded = try JSONEncoder().encode(input)
    let decoded = try JSONDecoder().decode(Model.self, from: encoded)
    
    #expect(decoded.nested == input.nested)
}

@Test("Deeply nested dictionaries")
func deeplyNestedDictionaries() throws {
    struct Model: Codable {
        // Three levels of dictionaries
        let deep: [String: [String: [Int64: Int64]]]
        
        enum CodingKeys: String, CodingKey {
            case deep
        }
        
        init(deep: [String: [String: [Int64: Int64]]]) {
            self.deep = deep
        }
        
        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            
            // Type becomes quite verbose with current approach
            self.deep = try container.decodeWrapper(
                [String: [String: DictionaryWithCodableWrapperKeysAndValues<StringCodable<Int64>, StringCodable<Int64>>]].self,
                forKey: .deep
            )
        }
        
        func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            
            try container.encode(
                [String: [String: DictionaryWithCodableWrapperKeysAndValues<StringCodable<Int64>, StringCodable<Int64>>]](
                    self.deep
                ),
                forKey: .deep
            )
        }
    }
    
    let input = Model(deep: [
        "level1": [
            "level2": [1: 10, 2: 20]
        ]
    ])
    
    let encoded = try JSONEncoder().encode(input)
    let decoded = try JSONDecoder().decode(Model.self, from: encoded)
    
    #expect(decoded.deep == input.deep)
}
