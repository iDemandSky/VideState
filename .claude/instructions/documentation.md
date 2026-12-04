# Documentation

Whenever you add, edit, or delete a feature, update the documentation in the same change. Scope it by class:

| Class | Source | Docs to update |
|---|---|---|
| `Rule` | `libs/videstate/src/Engine/Rule/` | `docs/guide/rules.md` |
| `Handler` | `libs/videstate/src/Engine/Handler/` | `docs/guide/handlers.md`, and `docs/guide/transitions.md` for `onTransition` |
| `Schemas` | `libs/videstate/src/Schemas/` | `docs/guide/schemas.md` |
| `debug` | `libs/videstate/src/Engine/Debug/` | `docs/guide/debug.md` |
| `info` | `libs/videstate/src/Engine/Info.luau` | `docs/guide/info.md` |
| `everyHandler` | `libs/videstate/src/Engine/Every/` | `docs/guide/every-handler.md` |
| Manual clock | `libs/videstate/src/Engine/Clock.luau` | `docs/guide/testing.md` |
| Reduced motion, custom easing, `tween` | `libs/videstate/src/Engine/ReducedMotion.luau`, `libs/videstate/src/Core/` | `docs/guide/transitions.md` |
| `rules.extendDynamic`, `rules.extendStatic` | `libs/videstate/src/Engine/Rule/Extend.luau`, `ExtendStatic.luau`, `Merge.luau` | `docs/guide/rules.md` |
| `rules.static` | `libs/videstate/src/Engine/Rule/Static.luau`, `Handler/StateSet.luau` | `docs/guide/rules.md` |

- Also update any `docs/examples/` page and the README section that uses the changed API.
- Every usage example in `docs/` goes in a `::: code-group` with a file-name label that says which script or module it
  belongs to, such as ```` ```luau [ReplicatedStorage/ButtonRule.luau] ````. Use a `StarterPlayerScripts/<Name>.client.luau` label
  for a script that runs, and `ReplicatedStorage/<Name>.luau` for a module. Examples that continue the same script use the
  same label. Signatures and type definitions have no label.
- Every usage example in `docs/` must define the names it uses. Start it with the `require` lines for `VideState` and
  `Vide` (`const VideState = require("@VideState")`, `const Vide = require("@packages/Vide")`), then a local for each namespace it uses, `const schemas = VideState.schemas` and `const rules = VideState.rules`, so the code calls `schemas.float()` and `rules.dynamic(...)` instead of repeating `VideState.`. The user asked for these locals on 2026-11-30. API signature blocks keep the full `VideState.rules.dynamic` form, because they show where a function lives, and create or explain
  every handler, rule, or value it uses, either in the block or in a setup block at the top of the page. API signature
  blocks and type definitions are exempt.
- Public type changes in `libs/videstate/src/Engine/Types.luau` and `libs/videstate/src/Core/Types.luau` go in the doc of the class they belong to.
- Removed features must be removed from the docs too, not left as stale references.
- The guides and examples describe how to use the current API, and nothing else. Do not write notes about what changed, what something used to be called, or what to move from, and keep removed and deprecated APIs out of them. That belongs in the changelogs and on the pages under `docs/versions/`, and the migration page is the only page that names a removed API. The user asked for this on 2026-11-30.
- Every API entry has a version badge at the end of its heading line, such as `<Badge type="tip" text="Added in 0.1.0" />`. When you change an API, add or update a `Changed in <version>` warning badge on its heading, with no note in the body. A heading keeps only the latest `Changed in` badge: the user confirmed on 2026-12-01 that it stays, appears once, and names the latest change. When a type gains a field, update the type's listing and its badge too. When an API is removed, delete its entry from the guides. Use the version in `libs/videstate/ember.toml` that the change will ship in, and add the matching entry to `libs/videstate/CHANGELOG.md`. A change inside one package also goes in that package's own `CHANGELOG.md`, under its own version.
- Commit the docs together with the code they describe.
- `docs/introduction/performance.md` has only the numbers of the current version. When a change moves the speed or the memory, update those numbers, and add the before and after to the version's section at the top of `docs/versions/performance.md`, with the heading `## <version> {#in-<version with dashes>}`, latest first. The user split the version history out of the Performance page on 2026-11-30, and grouped it with the migration page under Versions.
- When a release changes the API in a way that needs the user's code to change, add a section for it at the top of `docs/versions/migration.md`, the one migration page, with a before and after. The heading is the version with an anchor, such as `## 0.9.0 {#to-0-9-0}`, and the sections run from the latest version at the top to the oldest at the bottom. The sidebar's Versions group keeps one Migration entry, so a new version needs no sidebar change. A release with no breaking change still gets a short section that says so. The user merged the per-version pages into this page so the sidebar stays short as versions pile up.
