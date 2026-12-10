import Foundation
import Testing
@testable import Strata

private struct Holder: Codable, Equatable {
    var one: Data
    var maybe: Data?
    var list: [Data]
    var map: [String: Data]

    enum CodingKeys: String, CodingKey { case one, maybe, list, map }

    init(one: Data, maybe: Data?, list: [Data], map: [String: Data]) {
        self.one = one; self.maybe = maybe; self.list = list; self.map = map
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        one = try c.decodeWrapper(Bytes.self, forKey: .one)
        maybe = try c.decodeWrapperIfPresent(Bytes.self, forKey: .maybe)
        list = try c.decodeWrapper([Bytes].self, forKey: .list)
        map = try c.decodeWrapper([String: Bytes].self, forKey: .map)
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(Bytes(one), forKey: .one)
        try c.encodeIfPresent(maybe.map { Bytes($0) }, forKey: .maybe)
        try c.encode(list.map { Bytes($0) }, forKey: .list)
        try c.encode(map.mapValues { Bytes($0) }, forKey: .map)
    }
}

private func octets(_ text: String) -> [UInt8]? {
    Bytes(text).map { Array($0.data) }
}

@Test("Canonical output")
func bytesCanonicalOutput() {
    #expect(String(describing: Bytes(Data([0x66, 0x6f, 0x6f, 0x62]))) == "Zm9vYg==")
    #expect(Bytes(Data()).description == "")
    #expect(Bytes([0xFB, 0xFF] as [UInt8]).description == "+/8=")
    #expect(Bytes([0x66] as [UInt8]).description == "Zg==")
    #expect(Bytes([0x66, 0x6f] as [UInt8]).description == "Zm8=")
    #expect(Bytes([0, 0, 0] as [UInt8]).description == "AAAA")
}

@Test("Long output has no line breaks")
func bytesNoLineBreaks() {
    let text = Bytes(Data((0..<1000).map { UInt8($0 % 256) })).description
    #expect(!text.contains("\n") && !text.contains("\r") && !text.contains(" "))
    #expect(text.count == 1336)
}

@Test("Lenient forms decode to the expected octets", arguments: [
    ("", []),
    ("Zg==", [0x66]), ("Zg", [0x66]), ("Zh==", [0x66]), ("Zh", [0x66]),
    ("Zm8=", [0x66, 0x6f]), ("Zm8", [0x66, 0x6f]),
    ("Zm9v", [0x66, 0x6f, 0x6f]),
    ("Zm9vYg==", [0x66, 0x6f, 0x6f, 0x62]), ("Zm9vYg", [0x66, 0x6f, 0x6f, 0x62]),
    ("Zm9vYh==", [0x66, 0x6f, 0x6f, 0x62]), ("Zm9vYh", [0x66, 0x6f, 0x6f, 0x62]),
    ("+/8=", [0xFB, 0xFF]), ("+/8", [0xFB, 0xFF]),
    ("-_8=", [0xFB, 0xFF]), ("-_8", [0xFB, 0xFF]),
] as [(String, [UInt8])])
func bytesLenientDecode(text: String, expected: [UInt8]) {
    #expect(octets(text) == expected)
}

@Test("Lenient input re-encodes canonically", arguments: [
    ("-_8", "+/8="), ("-_8=", "+/8="), ("+/8", "+/8="),
    ("Zm9vYg", "Zm9vYg=="), ("Zm9vYh", "Zm9vYg=="), ("Zh==", "Zg=="),
])
func bytesReencode(input: String, output: String) {
    #expect(Bytes(input)?.description == output)
}

@Test("Invalid text is rejected", arguments: [
    "Zm9v!", "Zm9vY", "Zg==Zg==", "Z===", "Zg=", "Z", "=Zg=", "Zg=A", "Zm8==", "Zm9v=", " Zg==", "Zg==\n",
])
func bytesRejects(text: String) throws {
    #expect(Bytes(text) == nil)
    let json = try JSONEncoder().encode([text])
    #expect(throws: DecodingError.self) { try JSONDecoder().decode([Bytes].self, from: json) }
}

@Test("A JSON non-string is rejected", arguments: ["102", "[102]", "{}", "true"])
func bytesRejectsNonString(json: String) {
    let doc = Data("{\"one\":\(json),\"list\":[],\"map\":{}}".utf8)
    #expect(throws: DecodingError.self) { try JSONDecoder().decode(Holder.self, from: doc) }
}

@Test("Bad input error names the input")
func bytesErrorMessage() throws {
    do {
        _ = try JSONDecoder().decode([Bytes].self, from: Data("[\"Zm9v!\"]".utf8))
        Issue.record("expected a throw")
    } catch DecodingError.dataCorrupted(let context) {
        #expect(context.debugDescription.contains("Zm9v!"))
    }
}

@Test("Equality and hashing are by octets")
func bytesEquality() {
    let a = Bytes(Data([1, 2, 3])), b = Bytes([1, 2, 3] as [UInt8]), c = Bytes(Data([1, 2, 4]))
    #expect(a == b && a.hashValue == b.hashValue)
    #expect(a != c)
    #expect(Set([a, b, c]).count == 2)
    #expect(Bytes("Zm9v") == Bytes([0x66, 0x6f, 0x6f] as [UInt8]))
    #expect(a.unwrap() == Data([1, 2, 3]))
}

@Test("Non-default strategies don't change the wire form")
func bytesStrategies() throws {
    let value = Holder(
        one: Data([0xFB, 0xFF]), maybe: Data(), list: [Data([0x66]), Data([0x66, 0x6f])],
        map: ["a": Data([0x66, 0x6f, 0x6f, 0x62])])
    let strategies: [JSONEncoder.DataEncodingStrategy] = [
        .base64, .deferredToData,
        .custom { data, encoder in
            var c = encoder.singleValueContainer()
            try c.encode(data.map { String($0) }.joined(separator: ","))
        },
    ]
    var outputs: [Data] = []
    for strategy in strategies {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        encoder.dataEncodingStrategy = strategy
        let json = try encoder.encode(value)
        outputs.append(json)
        let decoder = JSONDecoder()
        decoder.dataDecodingStrategy = .deferredToData
        #expect(try decoder.decode(Holder.self, from: json) == value)
    }
    #expect(outputs[0] == outputs[1] && outputs[1] == outputs[2])
    let object = try JSONSerialization.jsonObject(with: outputs[0]) as? NSDictionary
    let expected: NSDictionary = ["list": ["Zg==", "Zm8="], "map": ["a": "Zm9vYg=="], "maybe": "", "one": "+/8="]
    #expect(object == expected)
}

@Test("Absent and null optionals decode to nil")
func bytesOptionals() throws {
    let absent = try JSONDecoder().decode(Holder.self, from: Data(#"{"one":"","list":[],"map":{}}"#.utf8))
    #expect(absent.maybe == nil)
    let null = try JSONDecoder().decode(Holder.self, from: Data(#"{"one":"","maybe":null,"list":[],"map":{}}"#.utf8))
    #expect(null.maybe == nil)
    let lenient = try JSONDecoder().decode(
        Holder.self, from: Data(#"{"one":"-_8","maybe":"Zg","list":["-_8"],"map":{"k":"-_8"}}"#.utf8))
    #expect(lenient.one == Data([0xFB, 0xFF]) && lenient.list == [Data([0xFB, 0xFF])] && lenient.map["k"] == Data([0xFB, 0xFF]))
}
