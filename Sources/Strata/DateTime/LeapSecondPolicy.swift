import Foundation

/// Controls whether parsing a ``DateTimeOffset`` or ``Timestamp`` accepts
/// second 60 (a leap second).
///
/// RFC 3339 allows `:60` in any minute; it doesn't check the published
/// leap-second table. The default, ``reject``, refuses it. Pass ``accept`` to
/// a string initializer, or set it in a decoder's `userInfo` under
/// `CodingUserInfoKey.strataLeapSecondPolicy`, to accept it.
///
/// ``DateTime`` and ``Time`` reject second 60 under either policy, because a
/// wall clock has no leap second.
public enum LeapSecondPolicy: Sendable, Equatable {
    /// Reject second 60 with ``DateTimeParseError/invalidValue(field:value:)``.
    case reject
    /// Accept second 60. A ``Timestamp`` maps it to second 0 of the next
    /// minute, as ``DateTimeOffset/timestamp`` does.
    case accept

    /// The policy set in `decoder.userInfo`, or ``reject`` when none is set.
    static func from(_ decoder: Decoder) -> LeapSecondPolicy {
        decoder.userInfo[.strataLeapSecondPolicy] as? LeapSecondPolicy ?? .reject
    }
}

extension CodingUserInfoKey {
    /// The `userInfo` key whose ``LeapSecondPolicy`` value controls whether
    /// decoding a ``DateTimeOffset`` or ``Timestamp`` accepts second 60.
    ///
    /// ```swift
    /// let decoder = JSONDecoder()
    /// decoder.userInfo[.strataLeapSecondPolicy] = LeapSecondPolicy.accept
    /// ```
    public static let strataLeapSecondPolicy = CodingUserInfoKey(
        rawValue: "org.strata-lang.leapSecondPolicy"
    )!
}
