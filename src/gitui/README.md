# GitUI (gitui)

Installs [gitui](https://gitui.org) — a git TUI client that gives you the comfort of a git GUI right in your terminal: staging, committing (incl. hooks), stashing, branching, fetching/pushing, and a searchable commit log.

gitui's Linux release binaries are musl statically linked, so this feature works on glibc and musl based images (Debian, Ubuntu, Fedora, Alpine, ...) on `linux/amd64`, `linux/arm64`, `linux/armv7` and `linux/arm`.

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

The install script downloads the official `gitui-linux-<arch>.tar.gz` release archive from the [gitui GitHub releases](https://github.com/gitui-org/gitui/releases), extracts the single static binary and installs it to `/usr/local/bin/gitui`. The releases ship no checksums file, so integrity relies on the HTTPS download plus a `gitui --version` sanity check.

## Notes and caveats

- **Run it in a terminal**: gitui is a TUI. Start it with `gitui` from an interactive terminal inside a git repository (e.g. the VS Code integrated terminal in your dev container).
- **git required**: gitui drives repositories through libgit2 (bundled) but still needs a `git` binary for common operations; most dev container images already provide it (e.g. via the [common-utils feature](https://github.com/devcontainers/features/tree/main/src/common-utils)).
- **credential.helper**: for HTTPS remotes, gitui requires an *explicitly* configured credential helper (see [gitui #800](https://github.com/gitui-org/gitui/issues/800)).
- **no self-update**: update by bumping the `version` option and rebuilding the container.

## OS Requirements

This feature is supported on any Linux distribution with `curl` (it will be installed if missing) and `tar`.
