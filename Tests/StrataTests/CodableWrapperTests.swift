import Foundation
import Testing
import Strata

/**
 This model uses the `DictionaryWithCodableWrapper*` variants from CodableDictionaryWrapper.swift
 to handle dictionaries where keys and/or values need wrapper-based encoding.
 */
fileprivate struct DictionaryTestModel: Codable {
    let stringCodableKeysAndValues: [Int64: Int64]
    let stringCodableValues: [String: Int64]
    let safeIntKeysAndValues: [Int64: Int64]
    let safeUIntKeysAndValues: [UInt64: UInt64]
    
    enum CodingKeys: String, CodingKey {
        case stringCodableKeysAndValues
        case stringCodableValues
        case safeIntKeysAndValues
        case safeUIntKeysAndValues
    }
    
    init(
        stringCodableKeysAndValues: [Int64 : Int64],
        stringCodableValues: [String : Int64],
        safeIntKeysAndValues: [Int64 : Int64],
        safeUIntKeysAndValues: [UInt64 : UInt64]
    ) {
        self.stringCodableKeysAndValues = stringCodableKeysAndValues
        self.stringCodableValues = stringCodableValues
        self.safeIntKeysAndValues = safeIntKeysAndValues
        self.safeUIntKeysAndValues = safeUIntKeysAndValues
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.stringCodableKeysAndValues = try container.decodeWrapper(DictionaryWithCodableWrapperKeysAndValues<StringCodable<Int64>, StringCodable<Int64>>.self, forKey: .stringCodableKeysAndValues)
        self.stringCodableValues = try container.decodeWrapper(DictionaryWithCodableWrapperValues<StringCodable<Int64>>.self, forKey: .stringCodableValues)
        self.safeIntKeysAndValues = try container.decodeWrapper(DictionaryWithCodableWrapperKeysAndValues<SafeInt, SafeInt>.self, forKey: .safeIntKeysAndValues)
        self.safeUIntKeysAndValues = try container.decodeWrapper(DictionaryWithCodableWrapperKeysAndValues<SafeUInt, SafeUInt>.self, forKey: .safeUIntKeysAndValues)
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(DictionaryWithCodableWrapperKeysAndValues<StringCodable<Int64>, StringCodable<Int64>>(self.stringCodableKeysAndValues), forKey: .stringCodableKeysAndValues)
        try container.encode(DictionaryWithCodableWrapperValues<StringCodable<Int64>>(self.stringCodableValues), forKey: .stringCodableValues)
        try container.encode(DictionaryWithCodableWrapperKeysAndValues<SafeInt, SafeInt>(self.safeIntKeysAndValues), forKey: .safeIntKeysAndValues)
        try container.encode(DictionaryWithCodableWrapperKeysAndValues<SafeUInt, SafeUInt>(self.safeUIntKeysAndValues), forKey: .safeUIntKeysAndValues)
    }
}