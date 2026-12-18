#!/usr/bin/env bash
set -e

# Scenario: specific-version (version pinned to 2.0.0)
source dev-container-features-test-lib

check "ttt is on PATH" bash -c "command -v ttt"
check "ttt version is 2.0.0" bash -c "ttt --version | grep -q 'v2\.0\.0'"

reportResults
