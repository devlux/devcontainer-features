#!/usr/bin/env bash
set -e

# Scenario: the dependency features are listed explicitly with pinned versions
# (the supported way to pin herdr/ttt; herdr-ttt itself has no version
# options). The plugin glue must still register the plugin and keybinding.
source dev-container-features-test-lib

check "herdr is on PATH" bash -c "command -v herdr"
check "herdr version is 0.9.5" bash -c "herdr --version | grep -q '0\.9\.5'"
check "ttt version is 2.1.0" bash -c "ttt --version | grep -q 'v2\.1\.0'"
check "ripgrep is installed" bash -c "command -v rg"
# The plugin is registered per-user; the test runs as the image's default
# (remote) user, the same user the feature registered the plugin for.
check "ttt plugin registered for current user" bash -c "herdr plugin list | grep -q 'ttt.editor'"
check "ttt keybinding in herdr config" bash -c "grep -q 'ttt.editor' \"\$HOME/.config/herdr/config.toml\""

reportResults
