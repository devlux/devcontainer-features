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
| `vue` | `typescript-language-server` + `@vue/language-server` (ships `vue-language-server` and the `@vue/typescript-plugin` linked into `/opt/ttt/lsp/vue`) | deno or npm |
| `astro` | `astro-ls` (`@astrojs/language-server`) | deno or npm |
| `json` / `css` / `html` | `vscode-json-language-server` / `vscode-css-language-server` / `vscode-html-language-server` (`vscode-langservers-extracted`) | deno or npm |
| `yaml` | `yaml-language-server` | deno or npm |
| `bash` | `bash-language-server` | deno or npm |
| `dockerfile` | `docker-langserver` (`dockerfile-language-server-nodejs`) | deno or npm |
| `csharp` | `roslyn-language-server` (official Microsoft Roslyn LSP, dotnet tool, pinned prerelease) | dotnet |
| `markdown` | `marksman` (pinned release binary, sha256-verified) | — |

Contract and mechanics:

- **Skip, never fail.** Unknown keys and keys whose runtime is missing print a
  warning and are skipped; the build still succeeds. This keeps the feature
  usable on minimal images.
- On deno images, npm-based servers install through Deno into a shared,
  world-readable cache under `/opt/ttt/lsp` (no npm needed), with wrapper
  scripts in `/usr/local/bin`; they work for any user, not just the one that
  built the image. The wrappers run deno with `--no-config --no-lock
  --node-modules-dir=none`, so a server starts identically in every project
  instead of resolving against that project's deno config, lockfile or
  `node_modules`.
- `typescript` prefers **`deno lsp`**, Deno's built-in language server, which is
  the correct server for Deno projects; `typescript-language-server` cannot
  resolve tsserver from a deno global install. Configure the matching command
  in TTT's `lsp.servers` (`["deno", "lsp"]` vs
  `["typescript-language-server", "--stdio"]`).
- `astro-ls` needs a `typescript.tsdk` `initializationOptions` entry pointing
  at the project's `node_modules/typescript/lib`.
- `csharp` installs **`roslyn-language-server`**, the official Microsoft Roslyn
  server that TTT's Language Tools sets up for C# since v2.1.0 (it detects the
  `roslyn-language-server` executable on PATH; `csharp-ls` is not recognized
  and only works as a manually configured server). Microsoft publishes it as
  prereleases only, so the version is pinned in the install script and bumped
  deliberately; the tool declares `rollForward=Major` and runs on the .NET 10
  and 11 runtimes alike. The script boots it once over stdio after installing
  and skips with a warning if it does not start.

## How it works

The install script downloads the official `ttt-linux-<arch>` release binary from the [ttt GitHub releases](https://github.com/eugenioenko/ttt/releases), verifies its SHA-256 checksum against the release's `checksums.txt`, and installs it to `/usr/local/bin/ttt`.

## Notes and caveats

- **Run it in a terminal**: TTT is a TUI. Start it with `ttt` from an interactive terminal (e.g. the VS Code integrated terminal in your dev container).
- **In-app updater**: TTT ships a self-update, but the binary installed by this feature is root-owned and cannot be replaced by a non-root user. Update by bumping the `version` option and rebuilding the container instead.
- **Language servers** are opt-in via the [`lspServers`](#lsp-servers) option; debug adapters (debugpy, dlv, ...) are still not bundled. Missing servers can also be set up later with TTT's built-in *Language Tools*.
- **ripgrep** is installed by default because TTT's workspace search shells out to `rg`. Set `installRipgrep` to `false` if your image already provides it.

## OS Requirements

This feature is supported on any Linux distribution with `curl` (it will be installed if missing) and one of `apt-get`, `dnf`, `yum`, or `apk` (only needed when `installRipgrep` is `true` or `curl` is missing).
