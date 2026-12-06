# WoWAddonTooling

Shared local deployment scripts and reusable GitHub Actions workflows for the
WoW addons maintained under `LoneWanderer-GH`.

## Add this tooling to an addon

Add a custom target list to the addon's root TOC. These targets are build
flavors, not a claim that the current game API has been tested:

```toc
## X-WoWAddonTooling-Targets: classic, bcc
```

Add this repository as a submodule:

```bash
git submodule add https://github.com/LoneWanderer-GH/WoWAddonTooling.git addon-tooling
git -C addon-tooling checkout v1.2.0
git add .gitmodules addon-tooling
```

Initialize it when cloning:

```bash
git clone --recurse-submodules <addon-repository>
# or, in an existing checkout:
git submodule update --init --recursive
```

Use the same reusable workflows in each addon. They read the target list from
the TOC, validate Lua syntax with wowlua, run the addon's Lua regression
scripts when it has any (see below) and build one package per flavor on
pushes and pull requests. The release workflow publishes on GitHub Release:

```yaml
name: Addon CI

on:
  push:
  pull_request:
  workflow_dispatch:

permissions:
  contents: read

jobs:
  package:
    uses: LoneWanderer-GH/WoWAddonTooling/.github/workflows/addon-ci.yml@v1.2.0
```

```yaml
name: Addon Release

on:
  release:
    types: [published]

permissions:
  contents: read

jobs:
  publish:
    uses: LoneWanderer-GH/WoWAddonTooling/.github/workflows/addon-release.yml@v1.2.0
    secrets: inherit
```

Configure the repository secret `CF_API_KEY` in each addon repository, or use
an organization secret available to all of them. The release workflow maps it
to the current packager variable `CF_API_TOKEN`. The publishing workflow
requires this secret; the pull-request build never receives publishing
credentials. Discord announcements are intentionally left out of the shared
workflow because their destinations and secret availability vary by project.

## WoWLua projects

Addons managed by [wowlua](https://github.com/DomenikIrrgang/wowlua) (a `wowlua.json` at the repository root, TOCs
generated into `dist/`, no hand-written root TOC or `.pkgmeta`) use two other reusable workflows. They are opt-in: the
`addon-*` workflows above are unchanged, and an addon switches only by changing its caller workflows.

| Addon has | CI | Release |
| --- | --- | --- |
| root `*.toc` + `.pkgmeta` | `addon-ci.yml` | `addon-release.yml` |
| `wowlua.json` | `wowlua-ci.yml` | `wowlua-release.yml` |

```yaml
name: WoWLua CI

on:
  push:
  pull_request:
  workflow_dispatch:

permissions:
  contents: read

jobs:
  build:
    uses: LoneWanderer-GH/WoWAddonTooling/.github/workflows/wowlua-ci.yml@v1.2.0
```

```yaml
name: WoWLua Release

on:
  release:
    types: [published]
  workflow_dispatch:

permissions:
  contents: read

jobs:
  publish:
    uses: LoneWanderer-GH/WoWAddonTooling/.github/workflows/wowlua-release.yml@v1.2.0
    with:
      dry-run: ${{ github.event_name == 'workflow_dispatch' }}
    secrets: inherit
```

`wowlua-ci.yml` installs the pinned wowlua, then runs `wowlua check`, `wowlua build`, `wowlua test` and
`wowlua package` (all `--locked`, so `wowlua.lock` must be committed and current) and uploads `dist/packages/` as an
artifact. The build step is there because a workspace member's tests load the dev build of the addons they depend on
(`test.addons` points into `dist/dev`), which a fresh checkout does not have. The flavors come from `wowlua.json`, not
from `X-WoWAddonTooling-Targets`, and the `addon-tooling` submodule is not checked out.

`wowlua-release.yml` runs `wowlua publish --locked`, which builds, tests, packages and uploads to the sites declared
under `publish.targets` in `wowlua.json`. A failing test stops the release. `CF_API_KEY` is required and is passed
to wowlua as `CF_API_TOKEN`, like the packager workflow. Both workflows take a `wowlua-version` input (a wowlua release
tag, default `v0.13.8`); the release workflow also takes `dry-run`, which builds, tests and packages but uploads nothing
(the caller above uses it for manual runs).

Before the first release of a wowlua addon:

- Declare the targets, for example `"publish": { "targets": { "curseforge": { "type": "curseforge", "project-id": <id> } } }`.
  **Without any target `wowlua publish` succeeds and uploads nothing**, so the release job is green and empty.
- Tag the release `v<package.version>` (for example `v0.1.0` for `"version": "0.1.0"`). A tag that does not match the
  version stops the build, and a build that is not on a tag is an alpha.
- Keep `dist/` in `.gitignore`.

## Lua regression scripts

`scripts/check-lua.sh` only compiles the Lua files with wowlua (syntax and
static checks): it never runs addon code. Addons can add behavior tests next to
it by shipping plain Lua scripts named `tests/**/*.lua.test`. Such a script
stubs the WoW client globals, loads the addon's own files with a root-relative
`loadfile("core.lua")`, and fails with an error (for example a failed
`assert`) so that the interpreter exits with a non-zero status.

`scripts/run-lua-tests.sh` runs every script in its own process, from the
addon root, reports each result and exits non-zero if any failed. It finds the
interpreter in `LUA_BIN`, or else `lua5.1`, `lua51` or `luajit` (WoW embeds
Lua 5.1, so a newer Lua is deliberately not a default). Pass file names to run
only some scripts, or set `WOWADDON_TESTS_DIR` to look somewhere other than
`tests`. It succeeds with a notice when there is nothing to run, and exits with
status 2 when no interpreter is available.

```bash
bash addon-tooling/scripts/run-lua-tests.sh                  # all scripts
bash addon-tooling/scripts/run-lua-tests.sh tests/a.lua.test # one script
LUA_BIN=/path/to/lua bash addon-tooling/scripts/run-lua-tests.sh
```

The reusable CI workflow has a `test` job that installs `lua5.1` and runs this
script, only when the addon has `tests/**/*.lua.test` files (it needs no
change in the addon's caller workflow). The release workflow does not run the
scripts. These tests exercise the addon logic against stubs; they do not
replace testing in the real game clients.

## Local deployment from WSL

Initialize all submodules, install Bash, Git, and Subversion in WSL as needed,
then set the WSL-visible path to your WoW installation:

```bash
export WOW_ROOT_LINUX="/mnt/i/BattleNet/World of Warcraft"
bash addon-tooling/scripts/deploy-local.sh
```

The script deploys only flavors declared in the TOC and only into client
folders that exist. Defaults are `_retail_` for Retail, `_classic_era_` for
Classic Era, and `_classic_` for Burning Crusade Classic. Override a local
folder name with `WOW_CLIENT_DIR_<FLAVOR>` (for example
`WOW_CLIENT_DIR_CLASSIC=_classic_`). Missing client folders are reported and
skipped; the script fails if it cannot deploy to any supported client.

The package is written directly into the client's `Interface/AddOns` folder.
This is a local development helper, not a test: run `/reload` and verify the
addon in the corresponding game client.

## Updating the shared tooling

Keep local deployment logic and reusable workflow implementation in this
repository. Addon repositories contain only the target metadata, the submodule
gitlink, and thin caller workflows.

For a tooling release:

1. Change and validate the scripts/workflows on a branch.
2. Tag the reviewed commit (for example `v1.1.0`) and push the branch and tag.
3. In each addon repository, update the `addon-tooling` submodule to that tag
   and change the reusable workflow reference to the same tag.
4. Build and verify each configured target before publishing a release.
