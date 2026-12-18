#!/usr/bin/env bash
# Installs the TTT editor (https://tttedit.dev/) from GitHub release binaries.
# ttt is a single statically-linked Go binary, so it works on glibc and musl
# based images (Debian, Ubuntu, Fedora, Alpine, ...) without extra dependencies.
set -euxo pipefail

VERSION="${VERSION:-latest}"
INSTALL_RIPGREP="${INSTALL_RIPGREP:-true}"

REPO="eugenioenko/ttt"
BINARY_NAME="ttt"
INSTALL_DIR="/usr/local/bin"

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------
pkg_install() {
    # Install the given packages using the distribution's package manager.
    if type apt-get >/dev/null 2>&1; then
        apt-get update -y && apt-get install -y --no-install-recommends "$@" && rm -rf /var/lib/apt/lists/*
    elif type dnf >/dev/null 2>&1; then
        dnf install -y "$@" && dnf clean all
    elif type yum >/dev/null 2>&1; then
        yum install -y "$@" && yum clean all
    elif type apk >/dev/null 2>&1; then
        apk add --no-cache "$@"
    else
        echo "(!) No supported package manager found to install: $*"
        return 1
    fi
}

# curl and a CA bundle are required for HTTPS downloads; bootstrap them on
# minimal images (e.g. debian:bookworm-slim ships curl but no ca-certificates).
if ! type curl >/dev/null 2>&1 || [ ! -f /etc/ssl/certs/ca-certificates.crt ]; then
    pkg_install curl ca-certificates
fi

# ---------------------------------------------------------------------------
# Resolve version
# ---------------------------------------------------------------------------
# Accept "2.0.0" or "v2.0.0"; resolve "latest" by following the release
# redirect (avoids the rate-limited GitHub API).
VERSION="${VERSION#v}"
if [ "${VERSION}" = "latest" ]; then
    VERSION="$(curl -fsSLI -o /dev/null -w '%{url_effective}' \
        "https://github.com/${REPO}/releases/latest" | sed 's|.*/tag/v||')"
fi

# Guard against a bogus redirect or a malformed user-provided version.
if ! printf '%s' "${VERSION}" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$'; then
    echo "(!) Invalid ${BINARY_NAME} version: '${VERSION}' (expected a release tag like 2.0.0 or 'latest')."
    exit 1
fi
echo "Installing ${BINARY_NAME} v${VERSION}"

# ---------------------------------------------------------------------------
# Detect architecture
# ---------------------------------------------------------------------------
ARCH="$(uname -m)"
case "${ARCH}" in
    x86_64) ASSET_ARCH="amd64" ;;
    aarch64 | arm64) ASSET_ARCH="arm64" ;;
    *)
        echo "(!) Unsupported architecture: ${ARCH}. ${BINARY_NAME} publishes linux/amd64 and linux/arm64 binaries."
        exit 1
        ;;
esac

# ---------------------------------------------------------------------------
# Download and verify
# ---------------------------------------------------------------------------
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT

RELEASE_URL="https://github.com/${REPO}/releases/download/v${VERSION}"
ASSET_NAME="${BINARY_NAME}-linux-${ASSET_ARCH}"

curl -fsSL --retry 5 --retry-delay 5 -o "${TMP_DIR}/${ASSET_NAME}" "${RELEASE_URL}/${ASSET_NAME}"
curl -fsSL --retry 5 --retry-delay 5 -o "${TMP_DIR}/checksums.txt" "${RELEASE_URL}/checksums.txt"

# checksums.txt is in sha256sum format: "<hash>  <filename>".
# Compare hashes as strings: sha256sum's check-mode flags differ between GNU
# coreutils (--check --status) and busybox (-c -s), but bare hashing is portable.
cd "${TMP_DIR}"
EXPECTED_SHA="$(grep "  ${ASSET_NAME}\$" checksums.txt | awk '{print $1}')"
ACTUAL_SHA="$(sha256sum "${ASSET_NAME}" | awk '{print $1}')"
if [ -z "${EXPECTED_SHA}" ] || [ "${EXPECTED_SHA}" != "${ACTUAL_SHA}" ]; then
    echo "(!) Checksum verification failed for ${ASSET_NAME} v${VERSION}."
    exit 1
fi

# ---------------------------------------------------------------------------
# Install
# ---------------------------------------------------------------------------
install -m 0755 "${TMP_DIR}/${ASSET_NAME}" "${INSTALL_DIR}/${BINARY_NAME}"

# TTT uses ripgrep for workspace search; install it alongside by default.
if [ "${INSTALL_RIPGREP}" = "true" ] && ! type rg >/dev/null 2>&1; then
    pkg_install ripgrep || echo "(!) Could not install ripgrep; TTT workspace search will be limited."
fi

# Sanity check that the binary runs on this platform.
"${INSTALL_DIR}/${BINARY_NAME}" --version
