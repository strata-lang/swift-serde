import Foundation
import Testing
@testable import Strata

/**
 A recursive struct — the shape that does not compile without `@Indirect`.

 Without the wrapper this declaration is rejected outright with "value type
 'Node' cannot have a stored property that recursively contains it", so the
 fact that this file compiles at all is the first assertion.
 */
fileprivate struct Node: Codable, Equatable, Hashable {
    let value: Int64
    @Indirect var next: Node?

    init(value: Int64, next: Node? = nil) {
        self.value = value
        self._next = Indirect(wrappedValue: next)
    }
}

@Suite("Indirect")
struct IndirectTests {
    @Test("stores and returns the wrapped value")
    func wrapsAndUnwraps() {
        let node = Node(value: 1, next: Node(value: 2))
        #expect(node.value == 1)
        #expect(node.next?.value == 2)
        #expect(node.next?.next == nil)
    }

    @Test("supports deep recursion without overflowing the struct")
    func deepChain() {
        var head = Node(value: 0)
        for i in 1...500 {
            head = Node(value: Int64(i), next: head)
        }
        var count = 0
        var cursor: Node? = head
        while let node = cursor {
            count += 1
            cursor = node.next
        }
        #expect(count == 501)
    }

    /// The wrapper must contribute NO nesting or marker of its own. A property
    /// gains `@Indirect` because of Swift's memory layout, and memory layout
    /// must not change the JSON.
    @Test("encodes transparently, exactly as an unwrapped property would")
    func encodesTransparently() throws {
        let node = Node(value: 1, next: Node(value: 2))
        let data = try JSONEncoder().encode(node)
        let json = try #require(
            try JSONSerialization.jsonObject(with: data) as? [String: Any]
        )

        #expect(json["value"] as? Int64 == 1 || json["value"] as? Int == 1)
        let next = try #require(json["next"] as? [String: Any])
        #expect(next["value"] as? Int64 == 2 || next["value"] as? Int == 2)
        // No wrapper key anywhere.
        #expect(json["storage"] == nil)
        #expect(json["wrappedValue"] == nil)
        #expect(next["storage"] == nil)
    }

    @Test("round-trips through Codable")
    func roundTrips() throws {
        let original = Node(value: 1, next: Node(value: 2, next: Node(value: 3)))
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(Node.self, from: data)
        #expect(decoded == original)
    }

    @Test("decodes a nil tail")
    func decodesNilTail() throws {
        let data = Data(#"{"value":7,"next":null}"#.utf8)
        let decoded = try JSONDecoder().decode(Node.self, from: data)
        #expect(decoded.value == 7)
        #expect(decoded.next == nil)
    }

    /// Storage is a reference type, so a synthesized conformance would compare
    /// POINTERS and report two structurally identical values as unequal.
    @Test("compares by value, not by storage identity")
    func equalityIsStructural() {
        let a = Node(value: 1, next: Node(value: 2))
        let b = Node(value: 1, next: Node(value: 2))
        #expect(a == b)
        #expect(a != Node(value: 1, next: Node(value: 3)))
    }

    @Test("hashes by value, not by storage identity")
    func hashingIsStructural() {
        let a = Node(value: 1, next: Node(value: 2))
        let b = Node(value: 1, next: Node(value: 2))
        #expect(a.hashValue == b.hashValue)
        #expect(Set([a, b]).count == 1)
    }
}
