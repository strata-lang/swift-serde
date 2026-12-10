# ``Strata``

A Swift package for robust decoding and encoding with helpful wrappers, and RFC 3339 date and time types.

## Overview

Strata provides a collection of property wrappers, utilities, and value types to make working with `Codable` more robust and flexible. It helps you handle common scenarios like:

- Parsing, formatting, and round-tripping RFC 3339 dates, times, and date-times
- Encoding numeric values as strings for compatibility with systems that don't support large integers
- Safely handling integers that exceed JavaScript's safe integer range
- Validating and transforming values during decoding
- Providing custom decoding behaviors for edge cases

The package is designed to work seamlessly with Swift's `Codable` protocol while adding powerful transformation capabilities.

## Topics

### Essentials

- <doc:GettingStarted>

### Date & Time

- ``DateTimeOffset``
- ``DateTime``
- ``GregorianDate``
- ``Time``
- ``Timestamp``
- ``FractionalSecondsPolicy``
- ``LeapSecondPolicy``
- ``DateTimeParseError``

### Wrapper Types

- ``CodableWrapper``
- ``StringCodable``
- ``Indirect``
- ``Bytes``

### Bounded Integers

- ``Bounded``
- ``SafeInt``
- ``SafeUInt``
- ``BoundedCodable``

### Dictionary Wrappers

- ``CodableDictionaryWrapper``
- ``DictionaryWithCodableWrapperKeys``
- ``DictionaryWithCodableWrapperValues``
- ``DictionaryWithCodableWrapperKeysAndValues``

### Dictionary Key & Value Coders

- ``DictionaryKeyCoder``
- ``DictionaryValueCoder``
- ``DefaultDictionaryKeyCoder``
- ``DefaultDictionaryValueCoder``
- ``CodableWrapperDictionaryKeyCoder``
- ``CodableWrapperDictionaryValueCoder``
- ``LosslessStringConvertibleDictionaryKeyCoder``
- ``LosslessStringConvertibleDictionaryValueCoder``

### Decoding Utilities

- ``Swift/KeyedDecodingContainer``
