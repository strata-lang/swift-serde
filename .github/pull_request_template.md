<!--
Please open an issue to discuss changes to public API before sending a pull
request. See CONTRIBUTING.md. Typo fixes, documentation, and tests for existing
behavior are welcome without one.
-->

## Summary

<!-- What does this change, and why? -->

## Related issue

<!-- e.g. Closes #123. Say "none needed" for typos, docs, or test-only changes. -->

## Checklist

- [ ] Tests cover the new behavior (or this change is not testable — say why)
- [ ] Public symbols have DocC comments, and significant new types are listed in
      `Sources/Strata/Strata.docc/Strata.md`
- [ ] `swift build` and `swift test` pass locally
- [ ] `CHANGELOG.md` updated under `## [Unreleased]`
- [ ] No Apple-only APIs added to `Sources/Strata` (CI builds on Linux too)

## Benchmarks

<!--
Required only if you touched Sources/Strata/DateTime/. Paste before-and-after
output from `swift run -c release Benchmarks`, and note your machine and Swift
version. Delete this section otherwise.
-->
