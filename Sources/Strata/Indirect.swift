/**
 A property wrapper that stores its value indirectly, on the heap, so a value
 type can contain itself.

 Swift structs are laid out inline, so a stored property that transitively
 contains its own type has infinite size and the compiler rejects it:

 ```
 value type 'LinkedListNode' cannot have a stored property that recursively contains it
 ```

 Enums solve this with the `indirect` keyword. Structs have no equivalent —
 `indirect` cannot be applied to a struct, and allowing it on struct stored
 properties has been discussed on Swift Evolution for years without landing.
 `@Indirect` fills that gap:

 ```swift
 public struct LinkedListNode: Codable, Equatable, Hashable {
     public let value: Int64
     @Indirect public var next: LinkedListNode?
 }
 ```

 The name follows the language keyword deliberately. If Swift ever ships
 indirect stored properties natively, migrating off this wrapper is a
 mechanical rename.

 ## Immutability

 Swift does not allow a property wrapper on a `let`, so a wrapped property
 must be declared `var`. `wrappedValue` is get-only, so the property is
 immutable in substance regardless: there is no setter to call.

 ## Codable transparency

 `Indirect` encodes and decodes as its wrapped value, with no marker of its
 own, so the JSON is identical whether or not a property is wrapped. This
 matters for Strata specifically: the wrapper is applied because of Swift's
 memory layout, and memory layout must not change the wire format.

 Note that Swift's synthesized `Codable` conformance encodes a wrapped
 property using the WRAPPER's type, which is exactly why this conformance
 must delegate rather than add nesting.
 */
@propertyWrapper
public struct Indirect<Value> {
    /// The heap allocation that breaks the size cycle. A `final class` is
    /// what makes this indirect at all — the struct then stores a pointer of
    /// fixed size rather than the value itself.
    /// `@unchecked Sendable` is sound here and load-bearing for the
    /// conditional conformance below. `Storage` has exactly one stored
    /// property, a `let`, so an instance is deeply immutable and can be read
    /// concurrently. The checker cannot verify that for an unconstrained
    /// generic `Value`, and a nested generic class cannot carry a conditional
    /// conformance of its own — so the claim is made here and the PUBLIC
    /// conformance is still gated on `Value: Sendable`. No `Indirect` over a
    /// non-Sendable `Value` is ever presented as Sendable.
    private final class Storage: @unchecked Sendable {
        let value: Value

        init(_ value: Value) {
            self.value = value
        }
    }

    private let storage: Storage

    public var wrappedValue: Value {
        storage.value
    }

    public init(wrappedValue: Value) {
        self.storage = Storage(wrappedValue)
    }
}

// MARK: - Codable

extension Indirect: Decodable where Value: Decodable {
    public init(from decoder: Decoder) throws {
        // A single-value container, so the wrapper contributes no nesting and
        // the encoded form is exactly the wrapped value's.
        let container = try decoder.singleValueContainer()
        self.init(wrappedValue: try container.decode(Value.self))
    }
}

extension Indirect: Encodable where Value: Encodable {
    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(wrappedValue)
    }
}

// MARK: - Value semantics

// `Storage` is a reference type, so every conformance below must forward to
// the wrapped value. Synthesis would compare or hash the POINTER, which would
// make two structurally identical values compare unequal — the opposite of
// what a value type promises.

extension Indirect: Equatable where Value: Equatable {
    public static func == (lhs: Indirect<Value>, rhs: Indirect<Value>) -> Bool {
        lhs.wrappedValue == rhs.wrappedValue
    }
}

extension Indirect: Hashable where Value: Hashable {
    public func hash(into hasher: inout Hasher) {
        hasher.combine(wrappedValue)
    }
}

extension Indirect: CustomStringConvertible {
    public var description: String {
        String(describing: wrappedValue)
    }
}

// MARK: - Optional convenience

extension Indirect: ExpressibleByNilLiteral where Value: ExpressibleByNilLiteral {
    /// Lets a wrapped optional be written as `nil`, so `@Indirect var next:
    /// Node? = nil` reads the way an unwrapped property would.
    public init(nilLiteral: ()) {
        self.init(wrappedValue: nil)
    }
}

extension Indirect: Sendable where Value: Sendable {}
