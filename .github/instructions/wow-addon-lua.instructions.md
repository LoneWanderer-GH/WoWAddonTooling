---
name: WoW AddOn Lua Development
description: "Use when developing or reviewing World of Warcraft AddOns in Lua: WoW APIs, Retail and Classic compatibility, WoWLua API definitions, Ace3, BigWigs Packager, or WoWAddonTooling."
applyTo:
  - "**/*.lua"
  - "**/*.toc"
  - "**/*.xml"
  - "**/.pkgmeta"
  - "**/.github/workflows/*.yml"
  - "**/.github/workflows/*.yaml"
---

# WoW AddOn development

- Treat WoW AddOn Lua as Lua 5.1 unless the target client and toolchain explicitly support otherwise. Follow the repository's existing module, localization, saved-variable, event, and compatibility patterns.
- Establish the addon's actual target clients from its TOC, target metadata, packaging workflow, and supported-client documentation. Do not infer client availability or API compatibility from a flavor name or packager target alone.
- For API questions, inspect local WoWLua/IDE API definitions and diagnostics, installed client UI/API sources, and repository tooling first. Use external documentation only when local evidence is unavailable or a current authoritative confirmation is needed. Distinguish verified facts from assumptions and call out when an in-client smoke test remains necessary.
- Verify API availability and behavior for each declared client. Prefer feature/API capability checks and small compatibility adapters over scattered client-version branches; gate client-specific code using established repository or packager patterns when needed. Never assume an API is shared merely because similarly named APIs exist on Retail and Classic.
- Preserve WoW-specific safety constraints, including secret/tainted values: do not compare, format, or otherwise inspect a value until its API contract and secrecy behavior have been checked.

## WoWLua, Ace3, and packaging

- Use the installed `wowlua` CLI and its local API definitions for syntax, lint, build, and API research. Prefer the narrowest applicable check; use repository scripts such as `addon-tooling/scripts/check-lua.sh` when they cover the changed files.
- Follow the repository's Ace3 bootstrap and library-loading patterns. Confirm each mixin/module is loaded by the TOC in the required order, and verify that the selected Ace3 API is available in every declared client.
- Treat BigWigs Packager behavior as version-specific. Inspect the checked-out `addon-tooling/packager` implementation and its pinned tag/commit before relying on tag detection, substitutions, version splitting, or upload behavior.
- Keep the addon's `X-WoWAddonTooling-Targets`, TOC `Interface-*` declarations, local target parser, and CI/release workflow references consistent. These are separate mechanisms: interface metadata declares client interface versions, target metadata selects tooling builds, and workflow refs select reusable workflow revisions.
- Validate packaging changes with the repository's local packager/tooling where possible. Do not claim in-game behavior is verified based on syntax checks or successful packaging alone.