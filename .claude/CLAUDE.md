# VideState

Project rules and design notes live in `.claude/instructions/`, not here. Keep them there; this file only loads them. When a rule changes, edit the file in `.claude/instructions/`. Do not copy it into this file.

## Always loaded

@instructions/overview.md
@instructions/status.md
@instructions/decisions.md
@instructions/dependencies.md
@instructions/handlers.md
@instructions/schemas.md
@instructions/git.md
@instructions/documentation.md
@instructions/readme-and-docs-site.md
@instructions/release.md
@instructions/testing.md
@instructions/larvae-checks.md
@instructions/cross-platform-paths.md
@instructions/requires.md
@instructions/rework.md

## Layout

- `libs/videstate/`: the one package, `idemandsky/videstate`, with its `ember.toml`, `CHANGELOG.md`, `src/`, `tests/`, and `stories/`. In `src/`, `Core/` is the easings and `tween`, `Schemas/` is the data type schemas, `Engine/` is `rules`, handlers, transitions, `everyHandler`, `info`, `debug`, and the clock, and `init.luau` returns all three in one table. `src/Engine/Handler/` has one module per handler feature. `changelogs/` keeps the changelogs of the three packages that were merged in 0.10.0.
- `libs/videstate/tests/types/` has the files the type analyzer checks, and `tests/` has the `lest` specs.
- `docs/`: the VitePress site (`guide/` and `examples/`).
- `benchmarks/`: the benchmark results of each release, with `bench.mjs`, which `bench.cmd`/`bench.sh` run.
- The root holds the workspace: `check.cmd`/`check.sh`, `bench.cmd`/`bench.sh`, `serve.cmd`/`serve.sh`, the project files for the editor and Studio, and `CONTRIBUTING.md`.
- `.claude/instructions/`: the rules above.
