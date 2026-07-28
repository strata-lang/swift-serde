# Documentation Guide

This guide explains how to build and deploy documentation for the Strata Swift package.

## Overview

Strata uses Swift-DocC (Apple's documentation compiler) to generate rich, interactive documentation. The documentation is automatically built and deployed to GitHub Pages via GitHub Actions.

## Automatic Deployment

Documentation is automatically built and deployed when changes are pushed to the `main` branch.

### Setting up GitHub Pages

1. Go to your repository settings on GitHub
2. Navigate to **Pages** (under "Code and automation")
3. Under "Build and deployment":
   - Set **Source** to "GitHub Actions"
4. Push to the `main` branch to trigger the first deployment

The documentation will be available at: `https://strata-lang.github.io/swift-serde/`

> **`--hosting-base-path` must match the repository name (`swift-serde`).** GitHub
> Pages serves the site from a subdirectory, and DocC bakes this prefix into every
> asset URL. If it is wrong, the site loads a blank page with 404s for its CSS and
> JavaScript.

## Building Documentation Locally

### Using the DocC plugin (Recommended)

The `generate-documentation` command comes from
[swift-docc-plugin](https://github.com/apple/swift-docc-plugin). Strata gates that
dependency behind the `STRATA_BUILD_DOCS` environment variable so that consumers
of the package do not inherit it — **without the variable set, the subcommand does
not exist and the build fails with `Unknown subcommand or plugin name`.**

Preview with a live-reloading local server:

```bash
STRATA_BUILD_DOCS=1 swift package --disable-sandbox preview-documentation --target Strata
```

Or produce the same static output the deploy workflow does:

```bash
STRATA_BUILD_DOCS=1 swift package --allow-writing-to-directory ./docs \
  generate-documentation --target Strata \
  --include-extended-types \
  --disable-indexing \
  --transform-for-static-hosting \
  --hosting-base-path swift-serde \
  --output-path ./docs
```

`--include-extended-types` is required for Strata's public extensions on stdlib
types — without it, `KeyedDecodingContainer.decodeWrapper(_:forKey:)` is silently
omitted from the published documentation. Extended types are documented under a
`Swift/` path, so links to them are written ``` ``Swift/KeyedDecodingContainer`` ```
rather than ``` ``KeyedDecodingContainer`` ```.

### Using xcodebuild

Build the documentation archive:

```bash
xcodebuild docbuild \
  -scheme Strata \
  -derivedDataPath ./DerivedData \
  -destination 'generic/platform=macOS'
```

Transform for static hosting:

```bash
xcrun docc process-archive transform-for-static-hosting \
  ./DerivedData/Build/Products/Debug/Strata.doccarchive \
  --hosting-base-path swift-serde \
  --output-path ./docs
```

### Preview Documentation

To preview the documentation archive directly in Xcode:

```bash
open DerivedData/Build/Products/Debug/Strata.doccarchive
```

Or serve it locally with Python:

```bash
# After transforming to static hosting
cd docs
python3 -m http.server 8000
# Visit http://localhost:8000/swift-serde/documentation/strata/
```

## Documentation Structure

The documentation is organized as follows:

- **Sources/Strata/Strata.docc/** - DocC catalog containing:
  - `Strata.md` - Main documentation page
  - `GettingStarted.md` - Getting started tutorial
  
- **Source files** - All Swift source files contain inline documentation comments using triple-slash (`///`) or multi-line (`/** */`) syntax

## Writing Documentation

### Inline Documentation

Use DocC-formatted comments in your Swift code:

```swift
/// A brief description of the type or function.
///
/// A more detailed explanation that can span multiple paragraphs.
///
/// - Parameters:
///   - parameter1: Description of the first parameter
///   - parameter2: Description of the second parameter
/// - Returns: Description of what is returned
/// - Throws: Description of errors that can be thrown
public func myFunction(parameter1: String, parameter2: Int) throws -> Bool {
    // Implementation
}
```

### Adding Articles

Create new `.md` files in `Sources/Strata/Strata.docc/` and reference them in `Strata.md` under the appropriate topic.

### Cross-References

Link to other documentation using double backticks:

- \`\`CodableWrapper\`\` - Links to the CodableWrapper type
- \`\`StringCodable/init(wrappedValue:)\`\` - Links to a specific initializer

## CI/CD Workflow

The GitHub Actions workflow (`.github/workflows/documentation.yml`) automatically:

1. Checks out the repository
2. Sets up the latest stable Xcode
3. Builds the documentation with DocC
4. Transforms it for static hosting
5. Deploys to GitHub Pages

The workflow runs on:
- Every push to `main`
- Manual trigger (workflow_dispatch)

## Troubleshooting

### Documentation warnings

The build process may show warnings about missing documentation links. Update `Strata.md` to reference the correct symbols.

### Local build fails

Ensure you have:
- Xcode 13 or later installed
- The correct command-line tools selected: `sudo xcode-select -s /Applications/Xcode.app`

### GitHub Pages not updating

Check the Actions tab in your repository to see if the workflow completed successfully. If needed, you can manually trigger the workflow from the Actions tab.
