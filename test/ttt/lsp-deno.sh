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
# Deno reads the project it is launched in, so the wrappers must isolate
# themselves (--no-config --no-lock --node-modules-dir=none). A package.json
# makes deno look for a lockfile and node_modules there; a deno.lock it cannot
# parse (deno auto-creates one in package.json projects) then stops the
# server from starting at all.
check "yaml-language-server runs from a project dir" bash -c '
    dir="$(mktemp -d)"
    printf "%s" "{\"name\": \"demo\", \"dependencies\": {}}" > "${dir}/package.json"
    printf "%s" "not-a-valid-lockfile" > "${dir}/deno.lock"
    cd "${dir}" && yaml-language-server --version | grep -Eq "^[0-9]"
'
check "vscode-json-language-server is installed" bash -c "command -v vscode-json-language-server"
check "vscode-css-language-server is installed" bash -c "command -v vscode-css-language-server"
check "vscode-html-language-server is installed" bash -c "command -v vscode-html-language-server"
check "marksman is installed" bash -c "marksman --version"

reportResults
