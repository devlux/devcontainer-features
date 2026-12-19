#!/usr/bin/env bash
set -e

# Scenario: lsp-no-runtime (no deno, no npm, no dotnet in the image).
# The build must succeed while unknown keys and missing runtimes are skipped
# with warnings (skip-not-fail contract).
source dev-container-features-test-lib

check "ttt is on PATH" bash -c "command -v ttt"
check "no deno or npm in this image" bash -c "! command -v deno && ! command -v npm"
check "typescript key was skipped without a runtime" bash -c "! command -v typescript-language-server"
check "unknown key did not install anything" bash -c "! command -v bogus"

reportResults
