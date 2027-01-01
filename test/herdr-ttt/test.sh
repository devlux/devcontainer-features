#!/usr/bin/env bash
set -e

# Default scenario: herdr-ttt alone; the dependsOn features
# (ghcr.io/jsburckhardt/devcontainer-features/herdr and
# ghcr.io/devlux/devcontainer-features/ttt) are pulled in automatically.
source dev-container-features-test-lib

check "herdr is on PATH" bash -c "command -v herdr"
check "herdr reports a version" bash -c "herdr --version | grep -E '^herdr [0-9]+\.[0-9]+\.[0-9]'"
check "ttt is on PATH" bash -c "command -v ttt"
check "ttt reports a version" bash -c "ttt --version | grep -E '^ttt v[0-9]+\.[0-9]+\.[0-9]'"
check "ripgrep is installed" bash -c "command -v rg"
# The plugin is registered per-user; the test runs as the image's default
# (remote) user, the same user the feature registered the plugin for.
check "ttt plugin registered for current user" bash -c "herdr plugin list | grep -q 'ttt.editor'"
check "ttt keybinding in herdr config" bash -c "grep -q 'ttt.editor' \"\$HOME/.config/herdr/config.toml\""

reportResults
