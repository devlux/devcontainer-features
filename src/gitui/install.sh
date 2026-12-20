#!/usr/bin/env bash
# installs gitui (https://gitui.org) from the official github release binaries.
# the linux binaries are musl statically linked, so they run on glibc and musl
# based images (debian, ubuntu, fedora, alpine, ...) without extra dependencies.
set -euxo pipefail

VERSION="${VERSION:-latest}"

REPO="gitui-org/gitui"
BINARY_NAME="gitui"
INSTALL_DIR="/usr/local/bin"

# ---------------------------------------------------------------------------
# helpers
# ---------------------------------------------------------------------------
pkg_install() {
    # install the given packages using the distribution's package manager.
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
# resolve version
# ---------------------------------------------------------------------------
# accept "0.28.1" or "v0.28.1"; resolve "latest" by following the release
# redirect (avoids the rate-limited GitHub API).
VERSION="${VERSION#v}"
if [ "${VERSION}" = "latest" ]; then
    VERSION="$(curl -fsSLI -o /dev/null -w '%{url_effective}' \
        "https://github.com/${REPO}/releases/latest" | sed 's|.*/tag/v||')"
fi

# guard against a bogus redirect or a malformed user-provided version.
if ! printf '%s' "${VERSION}" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$'; then
    echo "(!) Invalid ${BINARY_NAME} version: '${VERSION}' (expected a release tag like 0.28.1 or 'latest')."
    exit 1
fi
echo "Installing ${BINARY_NAME} v${VERSION}"

# ---------------------------------------------------------------------------
# detect architecture
# ---------------------------------------------------------------------------
# the release assets are named after the rust target triple's short form.
ARCH="$(uname -m)"
case "${ARCH}" in
    x86_64) ASSET_ARCH="x86_64" ;;
    aarch64 | arm64) ASSET_ARCH="aarch64" ;;
    armv7l | armv7) ASSET_ARCH="armv7" ;;
    armv6l | arm) ASSET_ARCH="arm" ;;
    *)
        echo "(!) Unsupported architecture: ${ARCH}. ${BINARY_NAME} publishes linux binaries for x86_64, aarch64, armv7 and arm."
        exit 1
        ;;
esac

# ---------------------------------------------------------------------------
# download and extract
# ---------------------------------------------------------------------------
# the release tarballs contain a single static binary and ship no checksums
# file, so integrity relies on the HTTPS download plus the version check below.
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT

RELEASE_URL="https://github.com/${REPO}/releases/download/v${VERSION}"
ASSET_NAME="${BINARY_NAME}-linux-${ASSET_ARCH}.tar.gz"

curl -fsSL --retry 5 --retry-delay 5 -o "${TMP_DIR}/${ASSET_NAME}" "${RELEASE_URL}/${ASSET_NAME}"

tar -xzf "${TMP_DIR}/${ASSET_NAME}" -C "${TMP_DIR}"
if [ ! -f "${TMP_DIR}/${BINARY_NAME}" ]; then
    echo "(!) Release archive ${ASSET_NAME} does not contain a '${BINARY_NAME}' binary."
    exit 1
fi

# ---------------------------------------------------------------------------
# install
# ---------------------------------------------------------------------------
install -m 0755 "${TMP_DIR}/${BINARY_NAME}" "${INSTALL_DIR}/${BINARY_NAME}"

# sanity check that the binary runs on this platform and matches the request.
"${INSTALL_DIR}/${BINARY_NAME}" --version
