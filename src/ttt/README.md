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

Preinstall language servers for TTT (see [LSP servers](#lsp-servers)):

```jsonc
"features": {
    "ghcr.io/devcontainers-community/features/deno": {},
    "ghcr.io/devlux/devcontainer-features/ttt:1": {
        "lspServers": "typescript,json,yaml,dockerfile,markdown"
    }
}
```

## Options

| Options | Description | Default |
| ------- | ----------- | ------- |
| `version` | TTT version to install (GitHub release tag, with or without the `v` prefix). Use `latest` for the newest release. | `latest` |
| `installRipgrep` | Install ripgrep, which TTT uses for workspace search. | `true` |
| `lspServers` | Comma-separated LSP servers to preinstall for TTT (see [LSP servers](#lsp-servers)). | `""` |

## LSP servers

`lspServers` installs language-server binaries at image build time so TTT finds
them without any setup step. Known keys and what they install:

| Key | Binary | Requires |
| --- | ------ | -------- |
| `typescript` | `deno lsp` (nothing installed) when deno is present; otherwise `typescript-language-server` + `typescript@6` via npm | deno *or* npm |
| `vue` | `vue-language-server` (`@vue/language-server`) | deno or npm |
| `astro` | `astro-ls` (`@astrojs/language-server`) | deno or npm |
| `json` / `css` / `html` | `vscode-json-language-server` / `vscode-css-language-server` / `vscode-html-language-server` (`vscode-langservers-extracted`) | deno or npm |
| `yaml` | `yaml-language-server` | deno or npm |
| `bash` | `bash-language-server` | deno or npm |
| `dockerfile` | `docker-langserver` (`dockerfile-language-server-nodejs`) | deno or npm |
| `csharp` | `csharp-ls` (dotnet tool, build matched to the installed runtime) | dotnet |
| `markdown` | `marksman` (pinned release binary, sha256-verified) | — |

Contract and mechanics:

- **Skip, never fail.** Unknown keys and keys whose runtime is missing print a
  warning and are skipped; the build still succeeds. This keeps the feature
  usable on minimal images.
- On deno images, npm-based servers install through Deno into a shared,
  world-readable cache under `/opt/ttt/lsp` (no npm needed), with wrapper
  scripts in `/usr/local/bin`; they work for any user, not just the one that
  built the image.
- `typescript` prefers **`deno lsp`**, Deno's built-in language server, which is
  the correct server for Deno projects; `typescript-language-server` cannot
  resolve tsserver from a deno global install. Configure the matching command
  in TTT's `lsp.servers` (`["deno", "lsp"]` vs
  `["typescript-language-server", "--stdio"]`).
- `astro-ls` needs a `typescript.tsdk` `initializationOptions` entry pointing
  at the project's `node_modules/typescript/lib`.
- `csharp-ls` is preview-stage software and its builds are framework-specific:
  0.28.0 is the latest build targeting .NET 10, while 0.29.0+ target .NET 11
  only, and a dotnet tool never rolls over to a newer major runtime (it would
  install fine but fail to start). The install script therefore selects the
  matching build from the installed runtime (0.28.0 for .NET 10, 0.30.0 for
  .NET 11 — pins bumped deliberately) and verifies `csharp-ls --version`
  actually runs after installing, skipping with a warning if it does not.

## How it works

The install script downloads the official `ttt-linux-<arch>` release binary from the [ttt GitHub releases](https://github.com/eugenioenko/ttt/releases), verifies its SHA-256 checksum against the release's `checksums.txt`, and installs it to `/usr/local/bin/ttt`.

## Notes and caveats

- **Run it in a terminal**: TTT is a TUI. Start it with `ttt` from an interactive terminal (e.g. the VS Code integrated terminal in your dev container).
- **In-app updater**: TTT ships a self-update, but the binary installed by this feature is root-owned and cannot be replaced by a non-root user. Update by bumping the `version` option and rebuilding the container instead.
- **Language servers** are opt-in via the [`lspServers`](#lsp-servers) option; debug adapters (debugpy, dlv, ...) are still not bundled. Missing servers can also be set up later with TTT's built-in *Language Tools*.
- **ripgrep** is installed by default because TTT's workspace search shells out to `rg`. Set `installRipgrep` to `false` if your image already provides it.

## OS Requirements

This feature is supported on any Linux distribution with `curl` (it will be installed if missing) and one of `apt-get`, `dnf`, `yum`, or `apk` (only needed when `installRipgrep` is `true` or `curl` is missing).
