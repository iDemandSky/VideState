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

- `libs/`: four packages, each with its own `ember.toml`, version, `CHANGELOG.md`, `src/`, and `tests/`. `core/` is the easings and `tween`, `schemas/` is the data type schemas, `engine/` is `rule`, handlers, transitions, `everyHandler`, `info`, `debug`, and the clock, and `videstate/` is the package users install, which returns all three. `engine/src/Handler/` has one module per handler feature.
- `libs/videstate/tests/types/` has the files the type analyzer checks. Each package's `tests/` has its `lest` specs.
- `docs/`: the VitePress site (`guide/` and `examples/`).
- `benchmarks/`: the benchmark results of each release, with `bench.mjs`, which `bench.cmd`/`bench.sh` run.
- The root holds the workspace: `check.cmd`/`check.sh`, `bench.cmd`/`bench.sh`, `serve.cmd`/`serve.sh`, the project files for the editor and Studio, and `CONTRIBUTING.md`.
- `.claude/instructions/`: the rules above.
