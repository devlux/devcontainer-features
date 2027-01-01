# GitUI (gitui)

Installs [gitui](https://gitui.org) — a git TUI client that gives you the comfort of a git GUI right in your terminal: staging, committing (incl. hooks), stashing, branching, fetching/pushing, and a searchable commit log.

Upstream publishes a statically linked (musl) Linux binary only for `linux/amd64`; the `linux/arm64`, `linux/armv7` and `linux/arm` release binaries are linked against glibc. This feature therefore works on:

- **glibc-based images** (Debian, Ubuntu, Fedora, ...) on all supported architectures, using the upstream release binaries.
- **musl-based images** (Alpine) on `linux/amd64` via the static binary, and on ARM by falling back to Alpine's own `gitui` package (`apk add gitui`), because the upstream ARM binaries cannot run on musl.

## Example Usage

```jsonc
"features": {
    "ghcr.io/devlux/devcontainer-features/gitui:1": {}
}
```

Pin a specific version:

```jsonc
"features": {
    "ghcr.io/devlux/devcontainer-features/gitui:1": {
        "version": "0.28.1"
    }
}
```

## Options

| Options | Description | Default |
| ------- | ----------- | ------- |
| `version` | gitui version to install (GitHub release tag, with or without the `v` prefix). Use `latest` for the newest release. | `latest` |

## How it works

The install script downloads the official `gitui-linux-<arch>.tar.gz` release archive from the [gitui GitHub releases](https://github.com/gitui-org/gitui/releases), extracts the binary and installs it to `/usr/local/bin/gitui`. The releases ship no checksums file, so integrity relies on the HTTPS download plus a `gitui --version` sanity check. The only exception is musl-based (Alpine) images on ARM, where the script installs Alpine's `gitui` package with `apk` instead (see above).

## Notes and caveats

- **Run it in a terminal**: gitui is a TUI. Start it with `gitui` from an interactive terminal inside a git repository (e.g. the VS Code integrated terminal in your dev container).
- **git required**: gitui drives repositories through libgit2 (bundled) but still needs a `git` binary for common operations; most dev container images already provide it (e.g. via the [common-utils feature](https://github.com/devcontainers/features/tree/main/src/common-utils)).
- **credential.helper**: for HTTPS remotes, gitui requires an *explicitly* configured credential helper (see [gitui #800](https://github.com/gitui-org/gitui/issues/800)).
- **no self-update**: update by bumping the `version` option and rebuilding the container.
- **Alpine on ARM**: upstream ships no musl binaries for ARM, so the feature installs Alpine's `gitui` package instead. A pinned `version` is only accepted if it matches the version Alpine provides (otherwise the build fails with a clear message); `latest` installs whatever Alpine ships.

## OS Requirements

This feature is supported on any Linux distribution with `curl` (it will be installed if missing) and `tar`.
