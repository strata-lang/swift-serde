import Foundation
import Testing
@testable import Strata

/// This test file demonstrates the new initializer-based API for CodableWrapper.
/// The new syntax `U(wrapping: value)` is more ergonomic and Swift-idiomatic
/// compared to the previous `U.wrap(value)` static method approach.

@Test("Initializer syntax is more ergonomic")
func initializerSyntaxExample() throws {
    // Example: Creating a wrapped Int64 value
    let value: Int64 = 42
    let wrapped = StringCodable(value)
    #expect(wrapped.unwrap() == 42)
    
    // Example: Creating wrapped arrays
    let arrayValue: [Int64] = [1, 2, 3]
    let wrappedArray = [StringCodable<Int64>](arrayValue)
    #expect(wrappedArray.unwrap() == [1, 2, 3])
    
    // Example: Creating wrapped nested arrays
    let nestedValue: [[Int64]] = [[1, 2], [3, 4]]
    let wrappedNested = [[StringCodable<Int64>]](nestedValue)
    #expect(wrappedNested.unwrap() == [[1, 2], [3, 4]])
    
    // Example: Creating wrapped dictionaries
    let dictValue: [String: Int64] = ["a": 1, "b": 2]
    let wrappedDict = [String: StringCodable<Int64>](dictValue)
    #expect(wrappedDict.unwrap() == ["a": 1, "b": 2])
    
    // Example: Creating wrapped optionals
    let optionalValue: Int64? = 42
    let wrappedOptional = StringCodable<Int64>?(optionalValue)
    #expect(wrappedOptional?.unwrap() == 42)
    
    let nilValue: Int64? = nil
    let wrappedNil = StringCodable<Int64>?(nilValue)
    #expect(wrappedNil == nil)
}
