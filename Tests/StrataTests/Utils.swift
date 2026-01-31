import Foundation
import Testing
@testable import Strata

/**
 Encodes a `Codable` value to JSON and then decodes it back to the same type.
 
 This utility function is useful for testing round-trip encoding/decoding behavior.
 It uses pretty-printed JSON formatting for better readability when debugging.
 
 - Parameter codable: The value to encode and decode.
 - Parameter printJson: If `true`, prints the encoded JSON string to the console. Defaults to `false`.
 - Returns: A new instance of type `T` decoded from the JSON representation.
 - Throws: An error if encoding or decoding fails.
 */
func encodeThenDecode<T: Codable>(_ codable: T, printJson: Bool = false) throws -> T {
    let encoder = JSONEncoder()
    encoder.outputFormatting = .prettyPrinted

    let decoder = JSONDecoder()
    
    let jsonData = try encoder.encode(codable)
    
    if let jsonString = String(data: jsonData, encoding: .utf8), printJson {
        print(jsonString)
    }
    
    return try decoder.decode(T.self, from: jsonData)
}

/**
 Verifies that a block of code throws a `DecodingError.dataCorrupted` error with specific details.
 
 This test helper function executes the provided closure and verifies that it throws
 a `DecodingError.dataCorrupted` error with the expected debug description and JSON pointer.
 If the closure doesn't throw, throws a different error type, or has mismatched details,
 the test will fail with an appropriate issue recorded.
 
 - Parameter debugDescription: The expected debug description from the error context.
 - Parameter jsonPointer: The expected JSON pointer indicating where the error occurred.
 - Parameter body: A throwing closure to execute that should throw `DecodingError.dataCorrupted`.
 - Parameter fileID: The file ID where the function is called (automatically captured).
 - Parameter line: The line number where the function is called (automatically captured).
 */
func expectThrowsDataCorruptedError(
    _ debugDescription: String,
    at jsonPointer: String,
    body: () throws -> (),
    fileID: StaticString = #fileID,
    filePath: StaticString = #filePath,
    line: UInt = #line,
    column: UInt = #column
) {
    do {
        try body()
        Issue.record("Expected an error but none was thrown.", sourceLocation: SourceLocation(fileID: String(describing: fileID), filePath: String(describing: filePath), line: Int(line), column: Int(column)))
    }
    catch {
        guard case let DecodingError.dataCorrupted(context) = error else {
            Issue.record("Expected DecodingError.dataCorrupted, got: \(error)", sourceLocation: SourceLocation(fileID: String(describing: fileID), filePath: String(describing: filePath), line: Int(line), column: Int(column)))
            return
        }
        #expect(context.debugDescription == debugDescription, sourceLocation: SourceLocation(fileID: String(describing: fileID), filePath: String(describing: filePath), line: Int(line), column: Int(column)))
        #expect(context.jsonPointer == jsonPointer, sourceLocation: SourceLocation(fileID: String(describing: fileID), filePath: String(describing: filePath), line: Int(line), column: Int(column)))
    }
}

/**
 Verifies that a block of code throws an `EncodingError.invalidValue` error with specific details.
 
 This test helper function executes the provided closure and verifies that it throws
 an `EncodingError.invalidValue` error with the expected debug description and JSON pointer.
 If the closure doesn't throw, throws a different error type, or has mismatched details,
 the test will fail with an appropriate issue recorded.
 
 - Parameter debugDescription: The expected debug description from the error context.
 - Parameter jsonPointer: The expected JSON pointer indicating where the error occurred.
 - Parameter body: A throwing closure to execute that should throw `EncodingError.invalidValue`.
 - Parameter fileID: The file ID where the function is called (automatically captured).
 - Parameter line: The line number where the function is called (automatically captured).
 */
func expectThrowsInvalidValueError(
    _ debugDescription: String,
    at jsonPointer: String,
    body: () throws -> (),
    fileID: StaticString = #fileID,
    filePath: StaticString = #filePath,
    line: UInt = #line,
    column: UInt = #column
) {
    do {
        try body()
        Issue.record("Expected an error but none was thrown.", sourceLocation: SourceLocation(fileID: String(describing: fileID), filePath: String(describing: filePath), line: Int(line), column: Int(column)))
    }
    catch {
        guard case let EncodingError.invalidValue(_, context) = error else {
            Issue.record("Expected EncodingError.invalidValue, got: \(error)", sourceLocation: SourceLocation(fileID: String(describing: fileID), filePath: String(describing: filePath), line: Int(line), column: Int(column)))
            return
        }
        #expect(context.debugDescription == debugDescription, sourceLocation: SourceLocation(fileID: String(describing: fileID), filePath: String(describing: filePath), line: Int(line), column: Int(column)))
        #expect(context.jsonPointer == jsonPointer, sourceLocation: SourceLocation(fileID: String(describing: fileID), filePath: String(describing: filePath), line: Int(line), column: Int(column)))
    }
}