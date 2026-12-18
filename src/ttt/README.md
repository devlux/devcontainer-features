# TTT Editor (ttt)

Installs the [TTT editor](https://tttedit.dev/) (Terminal Text Tool) — a TUI that feels like a GUI, with LSP intelligence, a DAP debugger, git integration, an integrated terminal and syntax highlighting for 120+ languages.

TTT is distributed as a single statically-linked binary, so this feature works on glibc and musl based images (Debian, Ubuntu, Fedora, Alpine, ...) on `linux/amd64` and `linux/arm64`.

## Example Usage

```jsonc
"features": {
    "ghcr.io/devlux/devcontainer-features/ttt:1": {}
}
```

Pin a specific version:

```jsonc
"features": {
    "ghcr.io/devlux/devcontainer-features/ttt:1": {
        "version": "2.0.0"
    }
}
```

## Options

| Options | Description | Default |
| ------- | ----------- | ------- |
| `version` | TTT version to install (GitHub release tag, with or without the `v` prefix). Use `latest` for the newest release. | `latest` |
| `installRipgrep` | Install ripgrep, which TTT uses for workspace search. | `true` |

## How it works

The install script downloads the official `ttt-linux-<arch>` release binary from the [ttt GitHub releases](https://github.com/eugenioenko/ttt/releases), verifies its SHA-256 checksum against the release's `checksums.txt`, and installs it to `/usr/local/bin/ttt`.

## Notes and caveats

- **Run it in a terminal**: TTT is a TUI. Start it with `ttt` from an interactive terminal (e.g. the VS Code integrated terminal in your dev container).
- **In-app updater**: TTT ships a self-update, but the binary installed by this feature is root-owned and cannot be replaced by a non-root user. Update by bumping the `version` option and rebuilding the container instead.
- **Language servers and debug adapters** (gopls, pyright, debugpy, ...) are *not* bundled. Install them with the appropriate language features or use TTT's built-in *Language Tools* to set them up.
- **ripgrep** is installed by default because TTT's workspace search shells out to `rg`. Set `installRipgrep` to `false` if your image already provides it.

## OS Requirements

This feature is supported on any Linux distribution with `curl` (it will be installed if missing) and one of `apt-get`, `dnf`, `yum`, or `apk` (only needed when `installRipgrep` is `true` or `curl` is missing).
