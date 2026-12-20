#!/usr/bin/env bash
set -e

# scenario: specific-version (version pinned to 0.28.0)
source dev-container-features-test-lib

check "gitui is on PATH" bash -c "command -v gitui"
check "gitui version is 0.28.0" bash -c "gitui --version | grep -q '0\.28\.0'"

reportResults
