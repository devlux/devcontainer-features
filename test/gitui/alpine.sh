#!/usr/bin/env bash
set -e

# scenario: alpine (musl-based image)
source dev-container-features-test-lib

check "gitui is on PATH" bash -c "command -v gitui"
check "gitui runs on musl" bash -c "gitui --version | grep -E '^gitui [0-9]'"

reportResults
