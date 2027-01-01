# Dev Container Features

A collection of [Dev Container Features](https://containers.dev/implementors/features/) for use in `devcontainer.json`.

## Features

| Feature | Description |
| --- | --- |
| [`ttt`](src/ttt/README.md) | Installs the [TTT editor](https://tttedit.dev/) (Terminal Text Tool), a TUI IDE with LSP, DAP debugger, git integration and an integrated terminal. |
| [`gitui`](src/gitui/README.md) | Installs [gitui](https://gitui.org), a git TUI client for staging, committing, stashing, branching and browsing history in the terminal. |
| [`herdr-ttt`](src/herdr-ttt/README.md) | Registers the official [TTT herdr plugin](https://github.com/eugenioenko/ttt/tree/main/herdr-plugin), opening TTT as a pane inside [Herdr](https://herdr.dev); Herdr and TTT come in as feature dependencies. |

## Usage

Reference a feature in your `devcontainer.json`:

```jsonc
{
  "image": "mcr.microsoft.com/devcontainers/base:ubuntu",
  "features": {
    "ghcr.io/devlux/devcontainer-features/ttt:1": {}
  }
}
```

See each feature's README for available options.

## Development

This repo follows the standard [feature collection](https://containers.dev/implementors/features-distribution/) layout:

- `src/<id>/` — feature source (`devcontainer-feature.json` + `install.sh`)
- `test/<id>/` — default test (`test.sh`) and extra `scenarios.json` scenarios
- `.github/workflows/` — CI: `test-collection.yaml` runs the test suite via the Dev Containers CLI; `publish.yaml` publishes features to GitHub Container Registry with [`devcontainers/action`](https://github.com/devcontainers/action).

Run the tests locally (requires Docker):

```bash
npx @devcontainers/cli features test
```

Or test a single scenario:

```bash
npx @devcontainers/cli features test --id ttt
```
