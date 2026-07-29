#!/bin/bash
#
# SessionStart hook: install a Swift toolchain for Claude Code on the web.
#
# The web containers ship without Swift, so without this an agent cannot run
# `swift build` or `swift test` and has to rely on CI for every verification.
#
# The container image is cached once this hook completes, so the ~1 GB toolchain
# download is paid once per environment rather than once per session.
#
set -euo pipefail

# Only run in Claude Code on the web. Local checkouts are expected to have a
# toolchain already, and we should never touch a developer's /opt.
if [ "${CLAUDE_CODE_REMOTE:-}" != "true" ]; then
  exit 0
fi

# Keep in step with the CI matrix in .github/workflows/ci.yml. Newer toolchains
# exist (6.3 at time of writing), but pinning to the top of the tested matrix
# means a local build failure is a real failure rather than a version skew.
SWIFT_VERSION="${SWIFT_VERSION:-6.2.3}"
SWIFT_ROOT="/opt/swift-${SWIFT_VERSION}"
SWIFT_BIN="${SWIFT_ROOT}/usr/bin"

log() { printf '[session-start] %s\n' "$*"; }
fail() { printf '[session-start] ERROR: %s\n' "$*" >&2; exit 1; }

# Download with resume. The ~1 GB toolchain transfer is long enough that a
# mid-stream connection reset is routine; plain --retry will not recover from
# one, since curl only retries a subset of errors unless told otherwise.
fetch() {
  local url="$1" dest="$2"
  curl -fsSL \
    --retry 5 --retry-delay 2 --retry-all-errors \
    --continue-at - \
    --connect-timeout 30 \
    -o "$dest" "$url"
}

# --- Toolchain already present? -------------------------------------------
# Idempotent: re-running the hook on a cached container is a no-op.
if [ -x "${SWIFT_BIN}/swift" ]; then
  log "Swift ${SWIFT_VERSION} already installed at ${SWIFT_ROOT}"
else
  # --- Platform detection --------------------------------------------------
  # shellcheck disable=SC1091
  . /etc/os-release
  [ "${ID:-}" = "ubuntu" ] || fail "expected Ubuntu, found '${ID:-unknown}'"

  # download.swift.org uses two different spellings of the same platform:
  # a compact directory component (ubuntu2404) and a dotted filename component
  # (ubuntu24.04), with an -aarch64 suffix on both for 64-bit ARM.
  UBUNTU_DOTTED="ubuntu${VERSION_ID}"        # e.g. ubuntu24.04
  UBUNTU_COMPACT="ubuntu${VERSION_ID//./}"   # e.g. ubuntu2404

  case "$(uname -m)" in
    x86_64)  ARCH_SUFFIX="" ;;
    aarch64) ARCH_SUFFIX="-aarch64" ;;
    *)       fail "unsupported architecture $(uname -m)" ;;
  esac

  PLATFORM_DIR="${UBUNTU_COMPACT}${ARCH_SUFFIX}"
  PLATFORM="${UBUNTU_DOTTED}${ARCH_SUFFIX}"

  # --- Runtime dependencies ------------------------------------------------
  # Package list per https://www.swift.org/install/linux/tarball/
  DEPS=(
    binutils git gnupg2 libc6-dev libcurl4-openssl-dev libedit2 libgcc-13-dev
    libpython3-dev libsqlite3-0 libstdc++-13-dev libxml2-dev libncurses-dev
    libz3-dev pkg-config tzdata unzip zlib1g-dev
  )

  MISSING=()
  for pkg in "${DEPS[@]}"; do
    dpkg-query -W -f='${Status}' "$pkg" 2>/dev/null | grep -q "ok installed" || MISSING+=("$pkg")
  done

  if [ ${#MISSING[@]} -gt 0 ]; then
    log "Installing ${#MISSING[@]} system package(s): ${MISSING[*]}"
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -qq
    apt-get install -y -qq --no-install-recommends "${MISSING[@]}"
  else
    log "System dependencies already satisfied"
  fi

  # --- Download ------------------------------------------------------------
  BASE="https://download.swift.org/swift-${SWIFT_VERSION}-release/${PLATFORM_DIR}/swift-${SWIFT_VERSION}-RELEASE"
  TARBALL="swift-${SWIFT_VERSION}-RELEASE-${PLATFORM}.tar.gz"

  WORKDIR="$(mktemp -d)"
  trap 'rm -rf "$WORKDIR"' EXIT

  log "Downloading Swift ${SWIFT_VERSION} for ${PLATFORM} (~1 GB)..."
  fetch "${BASE}/${TARBALL}" "${WORKDIR}/${TARBALL}" \
    || fail "failed to download ${BASE}/${TARBALL}"
  fetch "${BASE}/${TARBALL}.sig" "${WORKDIR}/${TARBALL}.sig" \
    || fail "failed to download signature for ${TARBALL}"

  # --- Verify --------------------------------------------------------------
  # Worth doing properly: outbound HTTPS is MITM'd by the agent proxy, so TLS
  # alone only proves the proxy vouched for the bytes. The PGP signature is an
  # end-to-end check against Apple's signing keys.
  log "Verifying PGP signature..."
  export GNUPGHOME="${WORKDIR}/gnupg"
  mkdir -p "$GNUPGHOME"
  chmod 700 "$GNUPGHOME"

  fetch https://www.swift.org/keys/all-keys.asc "${WORKDIR}/all-keys.asc" \
    || fail "failed to download Swift signing keys"
  gpg --batch --quiet --import "${WORKDIR}/all-keys.asc" || fail "failed to import Swift signing keys"
  gpg --batch --verify "${WORKDIR}/${TARBALL}.sig" "${WORKDIR}/${TARBALL}" 2>/dev/null \
    || fail "PGP signature verification FAILED for ${TARBALL} — refusing to install"
  log "Signature OK"

  # --- Install -------------------------------------------------------------
  # Extract to a temporary path and move into place, so an interrupted run
  # never leaves a half-populated SWIFT_ROOT that the check above would treat
  # as a valid install.
  log "Extracting to ${SWIFT_ROOT}..."
  STAGING="${WORKDIR}/staging"
  mkdir -p "$STAGING"
  tar -xzf "${WORKDIR}/${TARBALL}" -C "$STAGING" --strip-components=1

  rm -rf "${SWIFT_ROOT}.partial"
  mv "$STAGING" "${SWIFT_ROOT}.partial"
  rm -rf "$SWIFT_ROOT"
  mv "${SWIFT_ROOT}.partial" "$SWIFT_ROOT"

  [ -x "${SWIFT_BIN}/swift" ] || fail "install completed but ${SWIFT_BIN}/swift is missing"
  log "Installed $("${SWIFT_BIN}/swift" --version 2>&1 | head -1)"
fi

# --- Expose on PATH ---------------------------------------------------------
export PATH="${SWIFT_BIN}:${PATH}"

if [ -n "${CLAUDE_ENV_FILE:-}" ]; then
  # Guard against duplicate entries when the hook runs again (resume, clear).
  if ! grep -qF "${SWIFT_BIN}" "$CLAUDE_ENV_FILE" 2>/dev/null; then
    echo "export PATH=\"${SWIFT_BIN}:\$PATH\"" >> "$CLAUDE_ENV_FILE"
  fi
fi

# --- Warm the build cache ---------------------------------------------------
# Cached with the container, so the first `swift test` of a session is fast.
# Non-fatal: a broken build on the branch should not stop the session starting,
# it is the thing the agent is here to fix.
PROJECT_DIR="${CLAUDE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
if [ -f "${PROJECT_DIR}/Package.swift" ]; then
  log "Warming build cache..."
  if (cd "$PROJECT_DIR" && swift build --build-tests 2>&1 | tail -20); then
    log "Build cache warm"
  else
    log "WARNING: 'swift build --build-tests' failed; toolchain is installed and usable"
  fi
fi

log "Ready. swift $("${SWIFT_BIN}/swift" --version 2>&1 | grep -oE 'Swift version [0-9.]+' | head -1 || echo "${SWIFT_VERSION}")"
