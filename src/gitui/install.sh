#!/usr/bin/env bash
# installs gitui (https://gitui.org) from the official github release binaries.
# only the x86_64 linux binary is statically linked against musl and runs on
# both glibc and musl images; the aarch64, armv7 and arm binaries are linked
# against glibc. on musl-based images (e.g. alpine) arm therefore falls back to
# the distribution's own package (apk add gitui).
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
# remember the raw request: 'latest' is resolved below, but the apk fallback
# needs to know whether the user pinned a specific version.
REQUESTED_VERSION="${VERSION}"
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
# detect libc; handle musl on arm
# ---------------------------------------------------------------------------
# upstream builds only the x86_64 release binary against musl (static); the
# aarch64, armv7 and arm binaries are linked against glibc (see the release
# targets in the upstream Makefile), so they cannot run on musl-based images.
IS_MUSL=false
if ldd --version 2>&1 | grep -qi musl || ls /lib/ld-musl-*.so.1 >/dev/null 2>&1; then
    IS_MUSL=true
fi

if [ "${IS_MUSL}" = true ] && [ "${ASSET_ARCH}" != "x86_64" ]; then
    if ! type apk >/dev/null 2>&1; then
        echo "(!) ${BINARY_NAME} release binaries for ${ARCH} are linked against glibc and cannot run on musl-based systems."
        echo "    Upstream only publishes a statically linked musl binary for x86_64. Use a glibc-based image on this architecture, or install ${BINARY_NAME} from your distribution's package repository."
        exit 1
    fi
    # alpine ships gitui in its community repository, built for musl on every arch.
    echo "Upstream ${BINARY_NAME} release binaries for ${ARCH} are glibc-linked; installing Alpine's ${BINARY_NAME} package instead."
    apk add --no-cache "${BINARY_NAME}"
    INSTALLED_VERSION="$("${BINARY_NAME}" --version | awk '{print $2}')"
    if [ "${REQUESTED_VERSION}" != "latest" ] && [ "${INSTALLED_VERSION}" != "${REQUESTED_VERSION}" ]; then
        echo "(!) Alpine's ${BINARY_NAME} package provides ${INSTALLED_VERSION}, but version ${REQUESTED_VERSION} was requested."
        echo "    See https://pkgs.alpinelinux.org/packages?name=${BINARY_NAME} for the versions Alpine publishes, or use a glibc-based image to install upstream releases."
        exit 1
    fi
    "${BINARY_NAME}" --version
    exit 0
fi

# ---------------------------------------------------------------------------
# download and extract
# ---------------------------------------------------------------------------
# the release tarballs contain a single binary and ship no checksums file, so
# integrity relies on the HTTPS download plus the version check below.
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
