#!/usr/bin/env bash
set -e

# Default scenario: latest version on the default test image.
source dev-container-features-test-lib

check "ttt is on PATH" bash -c "command -v ttt"
check "ttt reports a version" bash -c "ttt --version | grep -E '^ttt v[0-9]+\.[0-9]+\.[0-9]'"
check "ripgrep is installed" bash -c "command -v rg"
# With no lspServers option nothing extra may be installed.
check "no LSP servers without the option" bash -c "! command -v marksman && ! command -v roslyn-language-server && ! command -v yaml-language-server"

reportResults
