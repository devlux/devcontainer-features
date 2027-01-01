#!/usr/bin/env bash
set -euo pipefail

# Usage: check-version-bump.sh <base-commit>
#
# Fails when a feature's content changed between <base-commit> and HEAD while
# its devcontainer-feature.json version stayed the same. devcontainers/action
# silently skips versions already present in the registry (warning only, the
# publish run stays green), so an un-bumped feature is never published.
#
# README.md-only changes are exempt: they do not change what the feature
# installs. New or removed features need no bump.

base="${1:-}"

if [ -z "${base}" ] || [ "${base}" = "0000000000000000000000000000000000000000" ] \
        || ! git cat-file -e "${base}^{commit}" 2>/dev/null; then
    echo "::warning::no usable base commit to compare against ('${base}'); skipping."
    exit 0
fi

# Feature ids whose published content changed: anything under src/<id>/
# except the feature README.
features="$(git diff --name-only "${base}" HEAD -- src/ \
    | grep -E '^src/[^/]+/.+' \
    | grep -vE '^src/[^/]+/README\.md$' \
    | cut -d/ -f2 | sort -u || true)"

if [ -z "${features}" ]; then
    echo "No feature content changed."
    exit 0
fi

status=0
for id in ${features}; do
    manifest="src/${id}/devcontainer-feature.json"
    if ! git cat-file -e "HEAD:${manifest}" 2>/dev/null; then
        echo "Feature '${id}' was removed or has no manifest on HEAD; nothing to bump."
        continue
    fi
    old="$(git show "${base}:${manifest}" 2>/dev/null | jq -r '.version // empty' || true)"
    new="$(git show "HEAD:${manifest}" | jq -r '.version // empty')"
    if [ -z "${old}" ]; then
        echo "Feature '${id}' is new (version ${new}); no bump required."
    elif [ "${old}" = "${new}" ]; then
        echo "::error::Feature '${id}' changed but ${manifest} still pins version ${old}. Bump it: devcontainers/action silently skips versions already published, so this change would never reach the registry."
        status=1
    else
        echo "Feature '${id}' bumped ${old} -> ${new}."
    fi
done
exit "${status}"
