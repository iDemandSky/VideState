# Documentation

Whenever you add, edit, or delete a feature, update the documentation in the same change. Scope it by class:

| Class | Source | Docs to update |
|---|---|---|
| `Rule` | `libs/engine/src/Rule/` | `docs/guide/rules.md` |
| `Handler` | `libs/engine/src/Handler/` | `docs/guide/handlers.md`, and `docs/guide/transitions.md` for `onTransition` |
| `Schemas` | `libs/schemas/src/` | `docs/guide/schemas.md` |
| `debug` | `libs/engine/src/Debug/` | `docs/guide/debug.md` |
| `info` | `libs/engine/src/Info.luau` | `docs/guide/info.md` |
| `everyHandler` | `libs/engine/src/Every/` | `docs/guide/every-handler.md` |
| Manual clock | `libs/engine/src/Clock.luau` | `docs/guide/testing.md` |
| Reduced motion, custom easing, `tween` | `libs/engine/src/ReducedMotion.luau`, `libs/core/src/` | `docs/guide/transitions.md` |
| `extend`, `extendStatic` | `libs/engine/src/Rule/Extend.luau`, `ExtendStatic.luau`, `Merge.luau` | `docs/guide/rules.md` |
| `staticRule` | `libs/engine/src/Rule/Static.luau`, `Handler/StateSet.luau` | `docs/guide/rules.md` |

- Also update any `docs/examples/` page and the README section that uses the changed API.
- Every usage example in `docs/` goes in a `::: code-group` with a file-name label that says which script or module it
  belongs to, such as ```` ```luau [ReplicatedStorage/ButtonRule.luau] ````. Use a `StarterPlayerScripts/<Name>.client.luau` label
  for a script that runs, and `ReplicatedStorage/<Name>.luau` for a module. Examples that continue the same script use the
  same label. Signatures and type definitions have no label.
- Every usage example in `docs/` must define the names it uses. Start it with the `require` lines for `VideState` and
  `Vide` (`const VideState = require("@VideState")`, `const Vide = require("@packages/Vide")`), and create or explain
  every handler, rule, or value it uses, either in the block or in a setup block at the top of the page. API signature
  blocks and type definitions are exempt.
- Public type changes in `libs/engine/src/Types.luau` and `libs/core/src/Types.luau` go in the doc of the class they belong to.
- Removed features must be removed from the docs too, not left as stale references.
- Every API entry has a version badge at the end of its heading line, such as `<Badge type="tip" text="Added in 0.1.0" />`. When you change an API, add a `Changed in <version>` warning badge with a one-line note. A heading keeps only the latest `Changed in` badge, so replace an older one with the new version, and keep the older one-line notes in the body, and a `Removed in` or `Deprecated in` danger badge when it goes away. Use the version in `libs/videstate/ember.toml` that the change will ship in, and add the matching entry to `libs/videstate/CHANGELOG.md`. A change inside one package also goes in that package's own `CHANGELOG.md`, under its own version.
- Commit the docs together with the code they describe.
- Every release gets a section at the top of the one migration page, `docs/migration/index.md`, headed `## Migrating to <version>`, newest first and oldest at the bottom, so the sidebar keeps one link. When the release changes the API in a way that needs the user's code to change, give it a before and after. A release with no breaking change still gets a short section that says so. Link to a version as `/migration/#migrating-to-<version with dashes>`. The user asked for one page instead of a page per version.
