# Development

This document covers building, testing, and contributing to `mise-blender`.

## Setup

Link the plugin from a local checkout so mise runs your working copy:

```sh
mise plugin link --force blender .
```

`mise plugin link` infers the vfox backend from the presence of `metadata.lua`.
Use `mise plugin uninstall blender` (or re-link with `--force`) to switch back to
a published copy.

## Testing

```sh
mise cache clear
mise ls-remote blender
mise latest blender
mise latest blender@4.4
```

A full install is the definitive end-to-end test (it exercises `Available`,
`PreInstall`, `PostInstall`, and `EnvKeys`):

```sh
mise install blender@4.4.3
mise exec blender@4.4.3 -- blender --version
mise uninstall blender@4.4.3
```

> Note: Blender downloads are ~200 MB or more, so full installs are slow. The
> macOS path also mounts a `.dmg`, which requires `hdiutil` (always present on
> macOS).

### Smoke test task

```sh
mise run test
```

This links the plugin, clears the cache, and verifies that `mise ls-remote` and
`mise latest` return sensible results. It does **not** perform a full download.

## Formatting and linting

```sh
mise run format   # stylua (config: stylua.toml)
mise run lint     # luacheck (config: .luacheckrc)
```

`stylua` is declared in `[tools]` and installable via mise. `luacheck` is
**not** in the mise registry and is not declared in `[tools]`, so `mise run lint`
needs a system-level `luacheck` on `PATH` to work. `.luacheckrc` declares the
`PLUGIN` and `RUNTIME` globals that the Lua hooks use.

## Project structure

| Path        | Contents                                          |
| ----------- | ------------------------------------------------- |
| `hooks/`    | One Lua file per lifecycle hook                   |
| `lib/`      | Shared helpers, loaded via `require("util")`      |
| `docs/`     | `architecture.md` (internal design)               |
| `mise-tasks/` | The `test` task script                          |

See [docs/architecture.md](architecture.md) for how the hooks work and the
conventions that must be preserved (especially the newest-first ordering of
`Available`).

## Releasing

1. Bump `PLUGIN.version` in `metadata.lua`.
2. Tag the commit with the same version (e.g. `v1.0.0`).

To make `mise use blender@latest` work without an explicit
`mise plugin install`, submit the plugin to the [mise registry](https://mise.jdx.dev/registry.html).
