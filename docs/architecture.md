# Architecture

`mise-blender` is a mise/vfox [tool plugin](https://mise.jdx.dev/tool-plugin-development.html).
This document explains how it works internally so changes can be made correctly.

## File layout

| File                     | Purpose                                            |
| ------------------------ | -------------------------------------------------- |
| `metadata.lua`           | Plugin metadata; defines the global `PLUGIN` table |
| `hooks/available.lua`    | `Available(ctx)` — lists all installable versions  |
| `hooks/pre_install.lua`  | `PreInstall(ctx)` — resolves URL + SHA-256         |
| `hooks/post_install.lua` | `PostInstall(ctx)` — macOS `.dmg` extraction       |
| `hooks/env_keys.lua`     | `EnvKeys(ctx)` — adds the install root to `PATH`   |
| `lib/util.lua`           | Platform detection, checksum parsing, version sort |

## Runtime environment

Hooks run in a Lua 5.1 interpreter embedded in mise. The following are
available to every hook:

- Global `PLUGIN` — the table set in `metadata.lua`.
- Global `RUNTIME` — `osType` (`"darwin"`, `"linux"`, `"windows"`) and
  `archType` (`"amd64"`, `"arm64"`).
- Built-in modules via `require`: `http`, `json`, `file`, `archiver`, `semver`,
  `strings`, `cmd`, `env`, `log`.
- `require("util")` — resolves `lib/util.lua` (mise adds `lib/?.lua` and
  `hooks/?.lua` to the Lua package path).

## Version discovery — `Available`

1. Fetch the release index `https://download.blender.org/release/`.
2. Extract `BlenderX.Y/` directory names. Only `2.83+` is considered (older
   releases lack per-version checksum files).
3. For each directory, fetch its HTML listing and extract version strings from
   `blender-<version>-…` filenames, restricted to the archive extensions
   `.tar.xz`, `.tar.bz2`, `.zip`, and `.dmg`.
4. Drop pre-release versions (`rc`, `alpha`, `beta`) and attach an `LTS` note
   for the 2.83, 2.93, 3.3, 3.6, and 4.2 series.

> **Ordering is critical.** `Available` must return versions **newest-first
> (descending)**. mise reverses the result internally: `mise ls-remote` then
> prints oldest-first, while `mise latest` and partial resolution
> (`blender@4.4`) take the last element. Returning ascending order silently
> breaks `mise latest` while `mise ls-remote` still looks plausible.

## Download resolution — `PreInstall`

Blender's download layout:

- Version `X.Y.Z` lives in directory `BlenderX.Y/`.
- Each release ships a `blender-X.Y.Z.sha256` file containing one
  `SHA-256  filename` line per platform.

`PreInstall` derives the release directory from the version, fetches that
checksum file, picks the line matching the current platform, and returns
`{ version, url, sha256 }`. mise then downloads and verifies the archive.

### Platform naming drift

The checksum file is the single source of truth, because Blender's archive
naming has changed over time:

| Era                    | Linux            | macOS                           | Windows              |
| ---------------------- | ---------------- | ------------------------------- | -------------------- |
| legacy (2.83–2.92)     | `linux64`        | `macOS` (x64, no arch token)    | `windows64`          |
| modern (2.83.14+, 3.0+) | `linux-x64`     | `macos-x64`, `macos-arm64`      | `windows-x64`, `windows-arm64` |

`lib/util.lua` declares the candidate tokens for each platform (modern first)
and `find_download` matches the first line whose filename ends with the expected
extension and contains a candidate token. This is why the plugin never hardcodes
a filename.

## Extraction

- `.tar.xz`, `.tar.bz2`, `.zip` — extracted automatically by mise, which flattens
  the single top-level directory so the `blender` binary lands at the install
  root.
- `.dmg` — not handled by mise. mise moves the file into the install directory,
  and `PostInstall` mounts it with `hdiutil`, copies `Blender.app` with `ditto`,
  detaches, and writes a `blender` wrapper script that `exec`s
  `Blender.app/Contents/MacOS/Blender` at its real path.

  The wrapper is important: Blender resolves its bundled resources (fonts,
  Python, data files) relative to the executable path inside the bundle.
  Running the bare binary through a **symlink** makes Blender resolve resources
  relative to the symlink's location and fail to start (missing fonts, broken
  Python). A wrapper script preserves the true executable path.

## PATH

`EnvKeys` adds the install root to `PATH`. The `blender` executable (or the
macOS wrapper script) lives there, so no `bin/` subdirectory is involved.

## Gotchas

- Some releases include `.msi`/`.msix` installers with a spurious trailing `.0`
  in the version (e.g. `blender-2.83.3.0-windows64.msix`) and `blenderlts-*`
  files. Both must be excluded from version extraction, otherwise `mise ls-remote`
  shows phantom versions like `2.83.3.0`.
- `RUNTIME.osType`/`archType` are lowercase (`"darwin"`, `"amd64"`), unlike some
  out-of-date docs that claim capitalized values.
- macOS x64 builds stopped at Blender 5.0; Linux arm64 has no official builds.
