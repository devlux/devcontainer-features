#!/usr/bin/env bash
set -e

# Scenario: lsp-dotnet-10 (dotnet feature pinned to the .NET 10 SDK, so the
# installer must pick the net10.0 csharp-ls build; no deno/npm in the image)
source dev-container-features-test-lib

check "ttt is on PATH" bash -c "command -v ttt"
check "csharp-ls is installed" bash -c "command -v csharp-ls"
check "csharp-ls reports a version" bash -c "csharp-ls --version"
# The image has neither deno nor npm, so the npm-based yaml key must be
# skipped with a warning, not fail the build (skip-not-fail contract).
check "yaml key was skipped without a runtime" bash -c "! command -v yaml-language-server"

reportResults
