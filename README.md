## Future enhancements
- Add a configurable option to NOT encode StringCodable wrappers as Strings and use the native type instead. This can enable interoperability with wire formats aside from JSON.
- Add a configurable option to NOT include invalid values in error messages to provide tools to avoid leaking confidential information to error logs.