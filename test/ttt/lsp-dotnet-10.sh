#!/usr/bin/env bash
set -e

# Scenario: lsp-dotnet-10 (dotnet feature pinned to the .NET 10 SDK; the
# official Roslyn server declares rollForward=Major and must run here too;
# no deno/npm in the image)
source dev-container-features-test-lib

check "ttt is on PATH" bash -c "command -v ttt"
check "roslyn-language-server is installed" bash -c "command -v roslyn-language-server"
# No --version flag; boot it over stdio and let EOF close it (exit 0 = runs).
check "roslyn-language-server starts" bash -c "roslyn-language-server --stdio </dev/null"
# The image has neither deno nor npm, so the npm-based yaml key must be
# skipped with a warning, not fail the build (skip-not-fail contract).
check "yaml key was skipped without a runtime" bash -c "! command -v yaml-language-server"

reportResults
