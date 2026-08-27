# AGENTS.md

## What this is
A [mise](https://mise.jdx.dev) plugin for Blender, written as a native vfox-style
**tool plugin** in Lua 5.1 — not the legacy asdf bash format. It installs Blender
builds straight from `download.blender.org`.

## Plugin mechanics (non-obvious)
- Structure: `metadata.lua` (defines global `PLUGIN`) + `hooks/*.lua` +
  `lib/util.lua`. `require("util")` resolves `lib/util.lua`; `require("http")`,
  `require("file")`, etc. are built-in. `PLUGIN` and `RUNTIME` are globals in hooks.
- `RUNTIME.osType` is lowercase `"darwin"|"linux"|"windows"`; `RUNTIME.archType`
  is `"amd64"|"arm64"`.
- **`Available` must return versions newest-first (descending).** mise `.rev()`s
  the result internally: `mise ls-remote` then prints oldest-first, and
  `mise latest` / partial resolution (`blender@4.4`) take the last element.
  Returning ascending order silently breaks `mise latest` while `ls-remote`
  still looks correct.

## Version / URL model
- Version `X.Y.Z` lives in dir `BlenderX.Y`; the per-release
  `blender-X.Y.Z.sha256` file is the single source of truth. `pre_install.lua`
  derives BOTH filename and SHA-256 from it by matching platform tokens — do not
  hardcode filenames (naming drifted: `linux64`→`linux-x64`, `macOS`→`macos-x64`/
  `macos-arm64`, `windows64`→`windows-x64`).
- Supported: Blender 2.83+ only (older releases lack `.sha256` files). macOS x64
  builds stopped at Blender 5.0.
- Version listing must match only `blender-*.{tar.xz,tar.bz2,zip,dmg}` names:
  `.msi`/`.msix` files carry a spurious trailing `.0` (`2.83.3.0`) and
  `blenderlts-*` names must be excluded too.

## Extraction
- mise auto-extracts `tar.xz`/`tar.bz2`/`zip` (stripping the single top-level
  dir) so `blender` lands at the install root. It does NOT handle `.dmg`;
  `post_install.lua` mounts it with `hdiutil`, copies `Blender.app`, and writes
  a `blender` **wrapper script** (not a symlink) that execs the bundle binary at
  its real path. A symlink breaks Blender's resource resolution (missing fonts,
  broken Python).

## Commit conventions
- Follow [Conventional Commits](https://www.conventionalcommits.org):
  `type(scope): description` — e.g. `feat:`, `fix:`, `docs:`, `chore:`,
  `refactor:`, `test:`. Keep the subject in the imperative, lowercase.

## Commands
- Link & test locally: `mise plugin link --force blender .` then `mise cache clear`
- `mise ls-remote blender` / `mise latest blender` / `mise install blender@X.Y.Z`
  (a real install downloads ~200MB+; `mise uninstall blender@X.Y.Z` cleans up)
- `mise run test` — smoke test (links plugin, lists versions, checks `latest`)
- `mise run format` — stylua (config in `stylua.toml`)
- `mise run lint` shells out to `luacheck`, which is neither declared in
  `[tools]` nor in the mise registry — it needs a system install to work.
- `.luacheckrc` declares `PLUGIN`/`RUNTIME` globals for editor/CI linting.
