#!/usr/bin/env bash
set -e

# Scenario: alpine (musl-based image)
source dev-container-features-test-lib

check "ttt is on PATH" bash -c "command -v ttt"
check "ttt runs on musl" bash -c "ttt --version | grep -E '^ttt v[0-9]'"
check "ripgrep is installed" bash -c "command -v rg"

reportResults
