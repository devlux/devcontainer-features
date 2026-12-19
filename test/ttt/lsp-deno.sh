#!/usr/bin/env bash
set -e

# Scenario: lsp-deno (deno feature present, npm-based servers requested).
# Checks run as the image's remote user, so they also prove the shared
# /opt/ttt/lsp install is usable by non-root users.
source dev-container-features-test-lib

check "ttt is on PATH" bash -c "command -v ttt"
check "deno is available (typescript key uses 'deno lsp')" bash -c "command -v deno"
check "yaml-language-server is installed" bash -c "command -v yaml-language-server"
check "yaml-language-server runs" bash -c "yaml-language-server --version | grep -Eq '^[0-9]'"
check "vscode-json-language-server is installed" bash -c "command -v vscode-json-language-server"
check "vscode-css-language-server is installed" bash -c "command -v vscode-css-language-server"
check "vscode-html-language-server is installed" bash -c "command -v vscode-html-language-server"
check "marksman is installed" bash -c "marksman --version"

reportResults
