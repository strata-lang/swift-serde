import Foundation
import Testing
@testable import Strata

/// Strata bounds offsets at ±18:00; `DateTimeOffset` and `Timestamp` reject
/// anything past it on read, and no `DateTimeOffset` can hold one.
@Suite struct OffsetBoundTests {

    static let rejected = ["+18:01", "-18:01", "+23:59", "-23:59"]

    private func stamp(_ offset: String) -> String { "2024-06-15T08:30:00\(offset)" }

    private func decodeOffset(_ s: String) throws -> DateTimeOffset {
        try JSONDecoder().decode([DateTimeOffset].self, from: Data("[\"\(s)\"]".utf8))[0]
    }

    private func decodeTimestamp(_ s: String) throws -> Timestamp {
        try JSONDecoder().decode([Timestamp].self, from: Data("[\"\(s)\"]".utf8))[0]
    }

    private func expectDataCorrupted(
        _ body: () throws -> Void, sourceLocation: SourceLocation = #_sourceLocation
    ) {
        do {
            try body()
            Issue.record("expected DecodingError.dataCorrupted", sourceLocation: sourceLocation)
        } catch DecodingError.dataCorrupted {
        } catch {
            Issue.record("expected DecodingError.dataCorrupted, got \(error)", sourceLocation: sourceLocation)
        }
    }

    @Test(arguments: rejected)
    func dateTimeOffsetStringRejects(_ offset: String) {
        #expect(throws: (any Error).self) { try DateTimeOffset(stamp(offset)) }
    }

    @Test(arguments: rejected)
    func dateTimeOffsetDecodeRejects(_ offset: String) {
        expectDataCorrupted { _ = try decodeOffset(stamp(offset)) }
    }

    @Test(arguments: rejected)
    func timestampStringRejects(_ offset: String) {
        #expect(throws: (any Error).self) { try Timestamp(stamp(offset)) }
    }

    @Test(arguments: rejected)
    func timestampDecodeRejects(_ offset: String) {
        expectDataCorrupted { _ = try decodeTimestamp(stamp(offset)) }
    }

    @Test(arguments: ["+18:00", "-18:00"])
    func boundaryRoundTrips(_ offset: String) throws {
        let json = "[\"\(stamp(offset))\"]"
        let dto = try decodeOffset(stamp(offset))
        #expect(abs(dto.offsetSeconds) == 64_800)
        let encoded = try JSONEncoder().encode([dto])
        #expect(String(decoding: encoded, as: UTF8.self) == json)
        #expect(try JSONDecoder().decode([DateTimeOffset].self, from: encoded) == [dto])
        _ = try decodeTimestamp(stamp(offset))
        _ = try Timestamp(stamp(offset))
    }

    @Test(arguments: [64_860, -64_860, 86_340, -86_340])
    func componentInitRejectsPastBound(_ seconds: Int) {
        #expect(throws: (any Error).self) {
            try DateTimeOffset(
                year: 2024, month: 6, day: 15, hour: 8, minute: 30, second: 0,
                offsetSeconds: seconds)
        }
    }

    @Test(arguments: [64_800, -64_800])
    func componentInitAcceptsBound(_ seconds: Int) throws {
        let dt = try DateTimeOffset(
            year: 2024, month: 6, day: 15, hour: 8, minute: 30, second: 0,
            offsetSeconds: seconds)
        #expect(dt.offsetSeconds == seconds)
    }

    @Test func withOffsetRejectsPastBound() throws {
        let dt = try DateTime("2024-06-15T08:30:00")
        #expect(throws: (any Error).self) { try dt.withOffset(seconds: 64_860) }
        #expect(try dt.withOffset(seconds: 64_800).offsetSeconds == 64_800)
    }

    @Test func componentsTimestampRejectsPastBound() {
        let c = DateTimeOffset.Components(
            year: 2024, month: 6, day: 15, hour: 8, minute: 30, second: 0,
            nanosecond: 0, offsetSeconds: 64_860)
        #expect(throws: (any Error).self) { try c.timestamp }
    }
}
