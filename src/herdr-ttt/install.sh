#!/usr/bin/env bash
# Registers the official TTT editor herdr plugin
# (https://github.com/eugenioenko/ttt/tree/main/herdr-plugin), which opens TTT
# as a first-class pane inside a Herdr workspace.
#
# Herdr and TTT themselves are installed by hard feature dependencies
# (dependsOn in devcontainer-feature.json):
#   - ghcr.io/jsburckhardt/devcontainer-features/herdr
#   - ghcr.io/devlux/devcontainer-features/ttt
# This script only performs the per-user glue: plugin registration and the
# "open TTT" keybinding. Herdr plugins are per-user (they live under
# ~/.config/herdr), so they are set up for the dev container's remote user at
# image build time.
set -euxo pipefail

PLUGIN_REF="${PLUGINREF:-${PLUGIN_REF:-}}"
# Note the '-' without ':': an explicitly empty keybinding means "disabled",
# so only a truly unset variable falls back to the default.
KEYBINDING="${KEYBINDING-prefix+e}"

PLUGIN_SOURCE="eugenioenko/ttt/herdr-plugin"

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

# 'herdr plugin install' fetches plugin sources with git over HTTPS; minimal
# images may lack git or a CA bundle.
if ! type git >/dev/null 2>&1 || [ ! -f /etc/ssl/certs/ca-certificates.crt ]; then
    pkg_install git ca-certificates
fi

# The dependsOn features must have provided both binaries before this feature
# runs. Fail loudly here rather than with a confusing plugin error later.
for binary in herdr ttt; do
    if ! type "${binary}" >/dev/null 2>&1; then
        echo "(!) ${binary} is not on PATH. The herdr-ttt feature depends on the herdr and ttt features (see dependsOn in devcontainer-feature.json); something removed or shadowed them."
        exit 1
    fi
done

# ---------------------------------------------------------------------------
# Register the ttt herdr plugin for the remote user
# ---------------------------------------------------------------------------
REMOTE_USER="${_REMOTE_USER:-${REMOTE_USER:-codespaces}}"
if ! id -u "${REMOTE_USER}" >/dev/null 2>&1; then
    echo "(!) Remote user '${REMOTE_USER}' not found; registering the plugin for root instead."
    REMOTE_USER="root"
fi

# Validate the option before interpolating it into the remote-user command.
if [ -n "${PLUGIN_REF}" ] && ! grep -Eq '^[A-Za-z0-9._/-]+$' <<< "${PLUGIN_REF}"; then
    echo "(!) Invalid pluginRef: '${PLUGIN_REF}' (expected a branch, tag or commit)."
    exit 1
fi
REF_ARGS=""
[ -n "${PLUGIN_REF}" ] && REF_ARGS="--ref ${PLUGIN_REF}"

# --yes skips the interactive install preview; the plugin's build step finds
# the system-wide ttt installed by the ttt feature and skips its own installer.
su -s /bin/sh - "${REMOTE_USER}" -c \
    "herdr plugin install ${PLUGIN_SOURCE} ${REF_ARGS} --yes"

# ---------------------------------------------------------------------------
# Keybinding (keybinding option)
# ---------------------------------------------------------------------------
# Write the documented "open TTT" custom command into the user's herdr config
# so the plugin is reachable out of the box. Appending a [[keys.command]]
# table is valid TOML regardless of the existing file contents; a fresh file
# also disables first-run onboarding, which is noise in a dev container.
if [ -n "${KEYBINDING}" ]; then
    if ! grep -Eq '^[A-Za-z0-9._+-]+$' <<< "${KEYBINDING}"; then
        echo "(!) Invalid keybinding: '${KEYBINDING}'; skipping keybinding setup."
    else
        SNIPPET="$(mktemp)"
        cat > "${SNIPPET}" <<EOF

[[keys.command]]
key = "${KEYBINDING}"
type = "shell"
command = "herdr plugin pane open --plugin ttt.editor --entrypoint editor"
description = "open TTT editor"
EOF
        chmod 644 "${SNIPPET}"
        # Skip when a ttt keybinding is already configured so rebuilds do not
        # duplicate the entry.
        su -s /bin/sh - "${REMOTE_USER}" -c "
            set -e
            cfg=\"\$HOME/.config/herdr/config.toml\"
            mkdir -p \"\$(dirname \"\$cfg\")\"
            [ -f \"\$cfg\" ] || printf 'onboarding = false\n' > \"\$cfg\"
            grep -q 'ttt.editor' \"\$cfg\" || cat '${SNIPPET}' >> \"\$cfg\"
        "
        rm -f "${SNIPPET}"
    fi
fi
