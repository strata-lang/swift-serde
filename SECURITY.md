# Security Policy

## Supported versions

Strata is pre-1.0. Security fixes are applied to the latest released version
only. If you are pinned to an older tag, please upgrade before reporting.

| Version | Supported |
| ------- | --------- |
| 0.1.x   | ✅        |

## Reporting a vulnerability

**Please do not report security vulnerabilities through public GitHub issues,
pull requests, or discussions.**

Report privately through GitHub Security Advisories:

1. Go to the [Security tab](https://github.com/strata-lang/swift-serde/security)
   of this repository.
2. Click **Report a vulnerability**.

This creates a private advisory visible only to the maintainers.

> [!NOTE]
> **Maintainer TODO:** GitHub's private vulnerability reporting must be turned on
> for the button above to appear. Enable it under **Settings → Advanced Security
> → Private vulnerability reporting**. Until then, this section has no working
> channel. If you would rather publish a dedicated security contact address,
> replace this note with it.

### What to include

- The type of issue (for example: input that causes a crash, unbounded
  allocation, incorrect validation, or an infinite loop in a parser)
- Affected source file and, if you have it, the specific function
- A minimal reproducing input — for the RFC 3339 parsers, the exact string is
  usually enough
- The version or commit you tested against, and your platform and Swift version
- What an attacker could do with it

### What to expect

This is a small project maintained in spare time. We will acknowledge your
report as soon as we reasonably can, and will keep you updated as we work on a
fix. We will credit you in the advisory and the changelog unless you ask us not
to.

## Scope notes

Strata is a parsing and serialization library, so the interesting attack surface
is untrusted input. Reports involving the following are in scope:

- Crashes, traps, or hangs triggered by untrusted input to the RFC 3339 parsers
  (`DateTimeOffset`, `DateTime`, `GregorianDate`, `Time`, `Timestamp`) or to any `Codable` conformance
- Integer overflow leading to incorrect validation in `Bounded`, `SafeInt`, or
  `SafeUInt`
- Unbounded memory growth from adversarial input

One thing that is **known and by design**: decoding errors may include the
offending value in the error message, which can end up in logs. If that is a
concern for your deployment, treat Strata's error descriptions as sensitive.
Making this configurable is tracked as planned work in the README roadmap — a
report about it is welcome as a feature discussion, but it is not a
vulnerability.
