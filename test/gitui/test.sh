#!/usr/bin/env bash
set -e

# default scenario: latest version on the default test image.
source dev-container-features-test-lib

check "gitui is on PATH" bash -c "command -v gitui"
check "gitui reports a version" bash -c "gitui --version | grep -E '^gitui [0-9]+\.[0-9]+\.[0-9]'"

reportResults
