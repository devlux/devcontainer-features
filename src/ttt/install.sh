#!/usr/bin/env bash
# Installs the TTT editor (https://tttedit.dev/) from GitHub release binaries.
# ttt is a single statically-linked Go binary, so it works on glibc and musl
# based images (Debian, Ubuntu, Fedora, Alpine, ...) without extra dependencies.
set -euxo pipefail

VERSION="${VERSION:-latest}"
# The devcontainer CLI exports options as all-uppercase option names without
# underscores (installRipgrep -> INSTALLRIPGREP); accept the snake_case form
# too so the script also works when invoked directly.
INSTALL_RIPGREP="${INSTALLRIPGREP:-${INSTALL_RIPGREP:-true}}"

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

# ---------------------------------------------------------------------------
# LSP servers (lspServers option)
# ---------------------------------------------------------------------------
# Contract: unknown keys and missing runtimes warn and skip; this section never
# fails the build for them, so the feature stays usable on minimal images.
# Every installed binary is linked into ${INSTALL_DIR} so TTT finds it no
# matter which shell launches it.
LSP_SERVERS="${LSPSERVERS:-${LSP_SERVERS:-}}"
MARKSMAN_VERSION="${MARKSMAN_VERSION:-2026-12-18}"
# TTT's Language Tools sets up the official Microsoft Roslyn server for C#
# (NuGet roslyn-language-server), so that is what the csharp key preinstalls.
# Microsoft only publishes prereleases, hence the deliberate pin; the tool
# declares rollForward=Major, so it runs on the .NET 10 and 11 runtimes alike.
ROSLYN_LANGUAGE_SERVER_VERSION="${ROSLYN_LANGUAGE_SERVER_VERSION:-5.13.0-1.26514.10}"

# Shared, world-readable home for the LSP tooling so servers installed by the
# image build user (usually root) also run for the remote user.
LSP_HOME="/opt/ttt/lsp"

lsp_warn() { echo "(!) lspServers: $*"; }

# marksman publishes no checksums file, so the release-binary hashes are
# pinned here and bumped together with MARKSMAN_VERSION.
marksman_sha256() {
    case "$1" in
        linux-x64)        echo "17fefa47545f798cea8b92fe28a4a1e12c9bde016035c0f040a9cca363ca2f84" ;;
        linux-arm64)      echo "63ee15f8e766cdc1dc9546a15755077af7adf02b46777eb3b579e9ad1b79e7d0" ;;
        linux-musl-x64)   echo "b37a73a734dbb9617d4e414c0b700ead3705a3509fe06a2a8399dba6de6ac4d1" ;;
        linux-musl-arm64) echo "e0a4a647cbd36936298c709dbd688a71630fe3ca97d6adc5bd0d2bf900f524e5" ;;
    esac
}

# Install an npm-published server. Deno-only images have no npm, so the
# primary path is `deno install -g -A` (the -A is required because the
# Node-compat servers touch env/fs at startup and the generated shim bakes
# the permissions in). deno's own global shims live in the installing user's
# home and resolve packages from that user's cache, so instead we install
# into a shared DENO_DIR and emit our own wrapper per bin: it pins DENO_DIR
# to the shared cache, calls deno by absolute path, and reuses the exact
# package entry deno picked (handles multi-bin packages such as
# vscode-langservers-extracted). Deno's own shims isolate from the directory
# they are launched in via a private --config file; ours cannot depend on that
# file's location, so it isolates explicitly with --no-config --no-lock
# --node-modules-dir=none. Without them deno reads the open project (its
# deno.json, deno.lock, package.json and node_modules) and a stale or
# unparseable project lockfile stops the server from starting at all.
# Plain npm is the fallback for images that ship node.
lsp_install_npm() { # $1=npm package spec, $2..=bin names
    local pkg="$1"; shift
    local bin entry
    if type deno >/dev/null 2>&1; then
        mkdir -p "${LSP_HOME}"
        # 'deno install -g' writes its launcher to $HOME/.deno/bin only when
        # DENO_INSTALL_ROOT is unset (the official denoland/deno image sets it
        # to /usr/local), so pin the location with --root and read the
        # generated launcher from there. The temp root also holds a private
        # config the launcher references; our wrapper ignores both.
        shim_root="$(mktemp -d)"
        DENO_DIR="${LSP_HOME}/deno" deno install -g -f -A --root "${shim_root}" "npm:${pkg}"
        for bin in "$@"; do
            entry="$(sed -n "s|.*'\(npm:[^']*\)'.*|\1|p" "${shim_root}/bin/${bin}" 2>/dev/null || true)"
            [ -n "${entry}" ] || entry="npm:${pkg}"
            printf '#!/bin/sh\nexec env DENO_DIR="%s/deno" "%s" run --allow-all --no-config --no-lock --node-modules-dir=none "%s" "$@"\n' \
                "${LSP_HOME}" "$(command -v deno)" "${entry}" > "${INSTALL_DIR}/${bin}"
            chmod 0755 "${INSTALL_DIR}/${bin}"
            # Warm the shared cache: deno materializes a package's full runtime
            # dependency graph on first execution, and doing it here keeps the
            # image self-contained (no downloads when a server first starts).
            timeout 60 "${INSTALL_DIR}/${bin}" --version >/dev/null 2>&1 || true
        done
        rm -rf "${shim_root}"
        chmod -R a+rwX "${LSP_HOME}"
    elif type npm >/dev/null 2>&1; then
        npm install -g "${pkg}"
    else
        lsp_warn "'${pkg}' needs deno or npm in the image; skipping."
    fi
}

if [ -n "${LSP_SERVERS}" ]; then
    IFS=',' read -ra LSP_KEYS <<< "$(printf '%s' "${LSP_SERVERS}" | tr -d '[:space:]')"
    for lsp_key in "${LSP_KEYS[@]}"; do
        [ -z "${lsp_key}" ] && continue
        case "${lsp_key}" in
            typescript)
                # Deno ships its own language server and it is the right one for
                # Deno projects. typescript-language-server cannot resolve
                # tsserver from a deno global install (and TypeScript 7 dropped
                # tsserver entirely), so on npm images use the classic pairing.
                if type deno >/dev/null 2>&1; then
                    : # 'deno lsp' is already available; nothing to install.
                elif type npm >/dev/null 2>&1; then
                    npm install -g typescript-language-server typescript@6
                else
                    lsp_warn "'typescript' needs deno (uses 'deno lsp') or npm in the image; skipping."
                fi ;;
            vue)
                # ttt >= 2.1.0 hosts Vue through the @vue/typescript-plugin
                # bundled with @vue/language-server, running inside
                # typescript-language-server; the standalone vue-language-server
                # 3.x expects a separate tsserver bridge and can leave requests
                # unanswered. The plugin type-checks .vue files with the
                # project's own node_modules/typescript.
                lsp_install_npm typescript-language-server typescript-language-server
                lsp_install_npm @vue/language-server vue-language-server
                # tsserver loads plugins from <location>/node_modules/<name>;
                # deno's flat npm cache does not match that shape, so
                # materialize the stable directory the shared ttt settings
                # point at via lsp.servers.vue initializationOptions.
                vue_plugin=""
                if type deno >/dev/null 2>&1; then
                    vue_plugin="$(find "${LSP_HOME}/deno/npm" -maxdepth 5 -type d \
                        -path "*/@vue/typescript-plugin/*" 2>/dev/null | sort | tail -n1)"
                elif type npm >/dev/null 2>&1; then
                    vue_plugin="$(npm root -g)/@vue/typescript-plugin"
                fi
                if [ -n "${vue_plugin}" ] && [ -f "${vue_plugin}/package.json" ]; then
                    mkdir -p "${LSP_HOME}/vue/node_modules/@vue"
                    ln -sfn "${vue_plugin}" "${LSP_HOME}/vue/node_modules/@vue/typescript-plugin"
                    chmod -R a+rX "${LSP_HOME}/vue"
                else
                    lsp_warn "could not locate @vue/typescript-plugin after install; the vue plugin location will be missing."
                fi ;;
            astro)      lsp_install_npm @astrojs/language-server astro-ls ;;
            json)       lsp_install_npm vscode-langservers-extracted vscode-json-language-server ;;
            css)        lsp_install_npm vscode-langservers-extracted vscode-css-language-server ;;
            html)       lsp_install_npm vscode-langservers-extracted vscode-html-language-server ;;
            yaml)       lsp_install_npm yaml-language-server yaml-language-server ;;
            bash)       lsp_install_npm bash-language-server bash-language-server ;;
            dockerfile) lsp_install_npm dockerfile-language-server-nodejs docker-langserver ;;
            csharp)
                if type dotnet >/dev/null 2>&1; then
                    # --tool-path (not -g) so the tool lands in the shared
                    # world-readable LSP_HOME instead of the build user's home.
                    mkdir -p "${LSP_HOME}/tools"
                    echo "lspServers: installing roslyn-language-server ${ROSLYN_LANGUAGE_SERVER_VERSION}"
                    dotnet tool install --tool-path "${LSP_HOME}/tools" roslyn-language-server \
                        --version "${ROSLYN_LANGUAGE_SERVER_VERSION}"
                    chmod -R a+rX "${LSP_HOME}/tools"
                    ln -sf "${LSP_HOME}/tools/roslyn-language-server" "${INSTALL_DIR}/roslyn-language-server"
                    # 'dotnet tool install' succeeds even when the tool cannot
                    # start (a framework mismatch only surfaces at launch), so
                    # boot it once over stdio (EOF on stdin closes it cleanly)
                    # before keeping the link.
                    if ! timeout 60 "${INSTALL_DIR}/roslyn-language-server" --stdio </dev/null; then
                        lsp_warn "roslyn-language-server ${ROSLYN_LANGUAGE_SERVER_VERSION} does not start on the installed .NET runtime; skipping."
                        rm -f "${INSTALL_DIR}/roslyn-language-server"
                    fi
                else
                    lsp_warn "'roslyn-language-server' needs the dotnet feature; skipping."
                fi ;;
            markdown)
                mm_arch="${ASSET_ARCH/amd64/x64}"
                mm_variant="linux-${mm_arch}"
                [ -f /etc/alpine-release ] && mm_variant="linux-musl-${mm_arch}"
                mm_asset="marksman-${mm_variant}"
                curl -fsSL --retry 5 --retry-delay 5 -o "${TMP_DIR}/${mm_asset}" \
                    "https://github.com/artempyanykh/marksman/releases/download/${MARKSMAN_VERSION}/${mm_asset}"
                mm_expected="$(marksman_sha256 "${mm_variant}")"
                mm_actual="$(sha256sum "${TMP_DIR}/${mm_asset}" | awk '{print $1}')"
                if [ -z "${mm_expected}" ] || [ "${mm_expected}" != "${mm_actual}" ]; then
                    lsp_warn "checksum verification failed for ${mm_asset}; skipping."
                else
                    install -m 0755 "${TMP_DIR}/${mm_asset}" "${INSTALL_DIR}/marksman"
                fi ;;
            *) lsp_warn "unknown key '${lsp_key}'; skipping." ;;
        esac
    done
fi
