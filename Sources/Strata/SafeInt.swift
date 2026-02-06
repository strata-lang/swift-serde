/**
 Property wrapper that encodes/decodes Int64 values limited to JavaScript safe integer range.
 JavaScript safe integers are limited to 53-bit precision: -(2^53 - 1) to (2^53 - 1).
 Values outside this range will throw a `.dataCorrupted` error during encoding or decoding.
 
 This is a typealias for `Bounded<SafeInt64>` which provides a convenient wrapper for
 JavaScript-safe Int64 values with a compact encoding format (just the value, not the bounds).
 
 Example:
 ```swift
 struct Data: Codable {
     @SafeInt var id: Int64
     @SafeInt var count: Int64
 }
 ```
 */
public typealias SafeInt = Bounded<SafeInt64>

extension SafeInt {
    /// JavaScript's MAX_SAFE_INTEGER: 2^53 - 1
    public static var maxSafeInteger: Int64 {
        SafeInt64.maximum
    }
    
    /// JavaScript's MIN_SAFE_INTEGER: -(2^53 - 1)
    public static var minSafeInteger: Int64 {
        SafeInt64.minimum
    }
}
