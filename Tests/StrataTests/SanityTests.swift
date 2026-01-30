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