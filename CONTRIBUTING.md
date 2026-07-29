# Contributing to Strata

Thanks for your interest in the project. Strata is a small, focused package
maintained by a very small team, so please read this before opening a pull
request — it will save us both time.

## Open an issue first

**Please open an issue to discuss your change before writing code.** This is the
single most important thing in this document.

Strata's public API is its product, and every symbol added to it is something we
have to support indefinitely. Pull requests that add or change public API without
prior discussion may be declined regardless of how well they are written, and we
would much rather tell you that in a two-line issue reply than after you have
spent an evening on a patch.

You can skip the issue for:

- Typo and documentation fixes
- Test coverage for existing behavior
- Fixes for a bug that already has an open issue

Everything else — new types, new property wrappers, new public methods, changes
to encoding or decoding behavior, new platform support — please discuss first.

## Getting set up

Strata has no runtime dependencies. You need a Swift 6.0 or newer toolchain.

```sh
git clone https://github.com/strata-lang/swift-serde.git
cd swift-serde
swift build
swift test
```

To run the benchmarks (always in release configuration — debug numbers are
meaningless):

```sh
swift run -c release Benchmarks
```

To build the documentation locally, see [DOCS.md](DOCS.md). Note that the DocC
plugin is gated behind an environment variable so that consumers of the package
do not inherit it as a dependency:

```sh
STRATA_BUILD_DOCS=1 swift package generate-documentation --target Strata
```

## What we look for in a pull request

- **Tests.** New behavior needs test coverage. The suite uses
  [swift-testing](https://github.com/swiftlang/swift-testing) (`import Testing`)
  for new tests; some older tests still use XCTest, which is fine to leave alone.
- **Documentation comments.** Public symbols need DocC comments (`///`). If you
  add a significant type, add it to the relevant topic group in
  `Sources/Strata/Strata.docc/Strata.md`, or it will not appear in the published
  documentation.
- **Cross-platform code.** CI builds on macOS and Linux. Avoid Apple-only APIs
  in `Sources/Strata`; the package currently imports nothing beyond `Foundation`
  and we would like to keep it that way.
- **Style.** Match the surrounding code. There is no enforced formatter, so
  consistency with the file you are editing matters more than any particular
  convention.
- **Focused commits.** One logical change per pull request. Unrelated
  reformatting makes review much harder.

## Performance-sensitive code

The date and time parsing and formatting paths in `Sources/Strata/DateTime/` are
deliberately written to operate directly on UTF-8 bytes without heap allocation.
If you change anything in that directory, please include before-and-after
benchmark output from `swift run -c release Benchmarks` in your pull request, and
note the machine and Swift version you measured on.

## Versioning

Strata follows [Semantic Versioning](https://semver.org/spec/v2.0.0.html), with
the usual pre-1.0 caveat: **while the version is below 1.0, minor version bumps
may contain breaking changes.** Patch releases will not.

Anything in the public API is covered. Anything `internal`, and the exact text of
error messages, is not.

Please add an entry to [CHANGELOG.md](CHANGELOG.md) under `## [Unreleased]` as
part of your pull request.

## Code of conduct

This project is governed by the [Code of Conduct](CODE_OF_CONDUCT.md). By
participating, you are expected to uphold it.

## Licensing of contributions

Strata is released under the [MIT License](LICENSE). By submitting a pull
request, you agree that your contribution is licensed under the same terms. There
is no CLA to sign.
