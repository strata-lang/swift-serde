/**
 Property wrapper that encodes/decodes UInt64 values limited to JavaScript safe integer range.
 JavaScript safe integers are limited to 53-bit precision: 0 to (2^53 - 1) for unsigned values.
 Values outside this range will throw a `.dataCorrupted` error during encoding or decoding.
 
 This is a typealias for `Bounded<SafeUInt64>` which provides a convenient wrapper for
 JavaScript-safe UInt64 values with a compact encoding format (just the value, not the bounds).
 
 Example:
 ```swift
 struct Data: Codable {
     @SafeUInt var id: UInt64
     @SafeUInt var count: UInt64
 }
 ```
 */
public typealias SafeUInt = Bounded<SafeUInt64>

extension SafeUInt {
    /// JavaScript's MAX_SAFE_INTEGER for unsigned values: 2^53 - 1
    public static var maxSafeInteger: UInt64 {
        SafeUInt64.maximum
    }
    
    /// Minimum safe integer for unsigned values: 0
    public static var minSafeInteger: UInt64 {
        SafeUInt64.minimum
    }
}
