# ``Strata``

A Swift package for robust decoding and encoding with helpful wrappers.

## Overview

Strata provides a collection of property wrappers and utilities to make Codable types more robust and flexible. It helps you handle common scenarios like:

- Encoding numeric values as strings for compatibility with systems that don't support large integers
- Safely handling integers that exceed JavaScript's safe integer range
- Validating and transforming values during decoding
- Providing custom decoding behaviors for edge cases

The package is designed to work seamlessly with Swift's `Codable` protocol while adding powerful transformation capabilities.

## Topics

### Wrapper Types

- ``CodableWrapper``
- ``StringCodable``
- ``SafeInt``

### Dictionary Wrappers

- ``CodableDictionaryWrapper``

### Decoding Utilities

- ``KeyedDecodingContainer``
- ``DynamicCodingKey``

### Error Handling

- ``DecodingError``
