# Herdr + TTT plugin (herdr-ttt)

Registers the official [TTT editor herdr plugin](https://github.com/eugenioenko/ttt/tree/main/herdr-plugin), which opens [TTT](https://tttedit.dev/) as a first-class pane inside your [Herdr](https://herdr.dev) workspace.

This feature is pure glue: Herdr and TTT themselves are installed by two **hard feature dependencies** (`dependsOn`), which are pulled in automatically:

- [`ghcr.io/jsburckhardt/devcontainer-features/herdr`](https://github.com/jsburckhardt/devcontainer-features/tree/main/src/herdr) — the Herdr terminal workspace manager
- [`ghcr.io/devlux/devcontainer-features/ttt`](../ttt/README.md) — the TTT editor (plus ripgrep and optional language servers via its `lspServers` option)

What this feature adds on top is the per-user plugin registration and an "open TTT" keybinding, which neither dependency feature provides.

## Example Usage

```jsonc
"features": {
    "ghcr.io/devlux/devcontainer-features/herdr-ttt:2": {}
}
```

Pin versions and use a custom keybinding by listing the dependency features explicitly:

```jsonc
"features": {
    "ghcr.io/jsburckhardt/devcontainer-features/herdr:1": { "version": "v0.9.5" },
    "ghcr.io/devlux/devcontainer-features/ttt:1": { "version": "2.1.0", "lspServers": "typescript,json" },
    "ghcr.io/devlux/devcontainer-features/herdr-ttt:2": {
        "keybinding": "prefix+alt+e"
    }
}
```

## Options

| Options | Description | Default |
| ------- | ----------- | ------- |
| `pluginRef` | Git ref (branch, tag or commit) of the ttt herdr plugin to install. Empty uses the repository default branch. | `""` |
| `keybinding` | Herdr key that opens TTT in a pane (e.g. `prefix+e`), written to the remote user's `~/.config/herdr/config.toml`. Empty string skips writing the keybinding. | `prefix+e` |

Herdr and TTT versions are controlled through the dependency features' own options (`version` on each), as shown above — `herdr-ttt` intentionally has no version options of its own. Note that `herdr-ttt` currently pins herdr to `v0.9.5` inside its `dependsOn`: the published `herdr:1` feature still resolves `latest` against the old repository owner (`ogulcancelik/herdr`) without following the API redirect, which fails since the upstream rename; pinned versions are unaffected. This pin can be relaxed once a fixed herdr feature release is published.

## How it works

1. The dev container tool resolves the `dependsOn` entries and installs the herdr and ttt features first — binaries, checksum verification (ttt), and ripgrep all come from there.
2. Registers the plugin for the dev container's remote user with `herdr plugin install eugenioenko/ttt/herdr-plugin --yes`. Herdr plugins are per-user (they live under `~/.config/herdr`), which is why this step runs as the remote user at image build time. The system-wide `ttt` from the ttt feature makes the plugin's own build step a no-op.
3. Appends the plugin's documented "open TTT" custom command keybinding to the remote user's `~/.config/herdr/config.toml` (only when the file has no ttt entry yet, so rebuilds do not duplicate it).

## Using it

Start Herdr from an interactive terminal, then open TTT with your keybinding (default <kbd>prefix</kbd>+<kbd>e</kbd>, i.e. <kbd>ctrl+b</kbd> then <kbd>e</kbd>) or from the command line:

```bash
herdr plugin pane open --plugin ttt.editor --entrypoint editor
```

The plugin also provides the `ttt.editor.open` and `ttt.editor.open-worktree` actions; see the [plugin README](https://github.com/eugenioenko/ttt/tree/main/herdr-plugin) for details.

## Notes and caveats

- **Version pinning and feature equality**: per the features spec, the same feature listed with *different options* counts as two different features and is installed twice. `herdr-ttt`'s `dependsOn` pins herdr to `v0.9.5` (see above) and uses ttt defaults; if you list either dependency feature with *different* options, both variants run and the winner is not guaranteed. Pin to the same version as the `dependsOn` entry (like the example above) to keep the result predictable.
- **Per-user plugin**: the plugin is registered for the dev container's remote user (`_REMOTE_USER`). Other users need their own `herdr plugin install eugenioenko/ttt/herdr-plugin --yes`.
- **Version floor**: the plugin declares `min_herdr_version = 0.8.2`; pinning herdr below that makes the plugin registration fail.
- **Self-updates**: `herdr update` and TTT's in-app updater cannot replace the root-owned binaries; bump the dependency feature options and rebuild the container instead.

## OS Requirements

The herdr dependency feature is `apt`-based, so this feature effectively requires **Debian or Ubuntu** based images (amd64 and arm64). `git` and a CA bundle are installed if missing.
