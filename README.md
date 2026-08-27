# mise-blender

A [mise-en-place](https://mise.jdx.dev) plugin for [Blender](https://www.blender.org),
the free and open-source 3D creation suite.

`mise-blender` is a native mise/vfox [tool plugin](https://mise.jdx.dev/tool-plugin-development.html)
written in Lua 5.1. It replaces the older shell-based asdf approach (Linux-only,
hand-maintained version list) with a cross-platform plugin that discovers
versions dynamically and verifies every download against Blender's official
SHA-256 checksums.

- [Features](#features)
- [Requirements](#requirements)
- [Installation](#installation)
- [Usage](#usage)
- [Supported platforms](#supported-platforms)
- [Supported versions](#supported-versions)
- [How it works](#how-it-works)
- [Security](#security)
- [Troubleshooting](#troubleshooting)
- [Documentation](#documentation)
- [License](#license)

## Features

- Downloads official builds directly from `download.blender.org`.
- Verifies every download against Blender's published SHA-256 checksums.
- Discovers all available versions dynamically — no hard-coded list to maintain.
- Supports Linux, macOS, and Windows.
- Marks Blender LTS releases in `mise ls-remote`.
- Handles Linux/Windows archives and macOS `.dmg` bundles correctly.

## Requirements

- [mise](https://mise.jdx.dev/getting-started.html). The plugin declares
  `minRuntimeVersion = "0.2.0"`, so any recent mise works.
- No other dependencies: downloads, extraction, and checksum verification are
  handled by the plugin using mise's built-in Lua modules.

## Installation

### From GitHub

```sh
mise plugin install blender https://github.com/udoschneider/mise-blender
```

### From the registry

Once published to the [mise registry](https://mise.jdx.dev/registry.html), the
plugin can be used without an explicit install step:

```sh
mise use blender@latest
```

## Usage

```sh
# List every available version (newest at the bottom; LTS versions are tagged)
mise ls-remote blender

# Latest version of a series
mise latest blender@4.4     # -> 4.4.3
mise latest blender         # -> the newest release overall

# Install a specific version
mise install blender@4.4.3

# Install the latest and activate it
mise use blender@latest          # current project (writes .mise.toml)
mise use -g blender@latest       # global

# Run it
blender --version
```

After installation the `blender` command is available on `PATH`. Versions can be
pinned per-project in `mise.toml`:

```toml
[tools]
blender = "4.4.3"
```

## Supported platforms

| OS      | Architecture            | Archive   | Availability                        |
| ------- | ----------------------- | --------- | ----------------------------------- |
| Linux   | x64                     | `.tar.xz` | all supported versions              |
| macOS   | arm64 (Apple Silicon)   | `.dmg`    | Blender 3.0+                        |
| macOS   | x64 (Intel)             | `.dmg`    | Blender 2.83 – 4.x                  |
| Windows | x64                     | `.zip`    | all supported versions              |
| Windows | arm64                   | `.zip`    | Blender 4.x+                        |

Not available (no official Blender builds):

- Linux arm64
- macOS x64 starting with Blender 5.0 (Intel macOS support was dropped upstream)

If you request a version that has no build for your platform, the plugin fails
with a clear message (e.g. `Blender 5.0.1 is not available for darwin/amd64`).

## Supported versions

Blender **2.83 and later** (the LTS era) can be installed. Releases older than
2.83 predate the per-version `<version>.sha256` checksum files this plugin relies
on and are therefore not listed.

LTS series are tagged in `mise ls-remote`: 2.83, 2.93, 3.3, 3.6, and 4.2.

## How it works

1. **Discovery** — the `Available` hook scrapes the release index at
   `https://download.blender.org/release/` and each `BlenderX.Y/` directory to
   enumerate every installable version.
2. **Resolution** — the `PreInstall` hook maps a version to its release
   directory (e.g. `4.4.3` → `Blender4.4/`) and reads the release's
   `blender-4.4.3.sha256` file, which is the single source of truth for both the
   exact archive filename and its SHA-256 checksum for the current platform.
3. **Download & verify** — mise downloads the archive and verifies its SHA-256
   before extracting.
4. **Extract** — Linux/Windows archives are extracted automatically. On macOS
   the `.dmg` is mounted, `Blender.app` is copied into place, and a `blender`
   wrapper script is created that launches the app-bundle binary at its real
   path, so the command name is consistent across platforms.

See [docs/architecture.md](docs/architecture.md) for the full details.

## Security

- Every download is verified against the SHA-256 checksum published by the
  Blender project.
- Checksums and archives are fetched over HTTPS from the official
  `download.blender.org` host.
- The plugin performs no code execution other than extraction — no build steps,
  no scripts sourced from the network.

## Troubleshooting

### `No download available for Blender X.Y.Z (checksum file returned HTTP 404)`

The version is older than 2.83 (unsupported) or doesn't exist. Run
`mise ls-remote blender` to see valid versions.

### `Blender X.Y.Z is not available for <os>/<arch>`

No build exists for your platform — for example, macOS Intel for Blender 5.0+,
or Linux arm64. See [Supported platforms](#supported-platforms).

### `Unsupported platform: linux/arm64`

No official Blender build exists for that platform.

### `Failed to mount ...dmg` (macOS)

The `hdiutil` tool (bundled with macOS) failed to mount the download. Re-run
with `MISE_DEBUG=1 mise install blender@X.Y.Z` for details.

## Documentation

- [docs/architecture.md](docs/architecture.md) — how the plugin works internally.
- [docs/development.md](docs/development.md) — local development and testing.

## License

[MIT](LICENSE)
