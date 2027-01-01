#!/usr/bin/env bash
set -e

# Scenario: lsp-deno-image (the official denoland/deno image, which sets
# DENO_INSTALL_ROOT=/usr/local so deno's own global shims land there instead
# of $HOME/.deno/bin; the feature must not depend on that location)
source dev-container-features-test-lib

check "ttt is on PATH" bash -c "command -v ttt"
check "deno is available" bash -c "command -v deno"
check "yaml-language-server is installed" bash -c "command -v yaml-language-server"
check "yaml-language-server runs" bash -c "yaml-language-server --version | grep -Eq '^[0-9]'"

reportResults
