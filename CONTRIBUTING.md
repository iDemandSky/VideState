# Contributing

Notes for working on VideState itself. This file is not part of the published package.

## Layout

VideState is four packages in `libs/`, each with its own `ember.toml`, version, `CHANGELOG.md`, `src/`, and `tests/`. The repository root is only the workspace around them: the docs site, the benchmark recordings in `benchmarks/`, the scripts, and the project files for the editor and Studio.

| Package | Folder | Has | Depends on |
| --- | --- | --- | --- |
| `videstate/core` | `libs/core/` | The easings (`bezier`, `spring`, `bounce`, `easing`, `lerp`), `tween`, the tween groups, and the blending of each value type. | Nothing |
| `videstate/schemas` | `libs/schemas/` | The data type schemas, and the schema core they are built on. | Vide |
| `videstate/engine` | `libs/engine/` | `rule`, `extend`, handlers and transitions, `everyHandler`, `info`, `debug`, reduced motion, and the testing clock. | Core, schemas, Vide |
| `idemandsky/videstate` | `libs/videstate/` | The package users install. It returns the API of the other three in one table, and holds the README, the changelog, the story, and the type checks. | The three packages |

The engine reaches the internals of core through `Core.internal`, which is not public API. Everything stateful (the registry, the frame loop, reduced motion, the clock) lives in the engine, so two copies of core cannot split it.

## Setup

Run `embr install` at the root first if the pinned tools (Larvae, Lest, and Rojo) are not installed. Each package installs its own dependencies with `embr install` in its folder.

The packages depend on the registry versions of each other. To test an unpublished change in core, schemas, or the engine, run `embr publish --local` in that package, point the dependency of the package that uses it at `index = "local"`, and run `embr install` there. Change it back before publishing. `check.cmd` (Windows) and `check.sh` (macOS and Linux) check all four in order, and publish each one locally as they go.

Sync to Studio with [Rojo](https://rojo.space/) by running `serve.cmd` from the repository root (Windows only; macOS and Linux run `serve.sh`). It processes every package, writes `sourcemap.json` in the repository root and keeps it current with `rojo sourcemap --watch`, so the Luau LSP in the editor sees new files, starts one `larvae process --watch` for each package in the same window, and runs `rojo serve serve.project.json`. Connect from the Rojo plugin in Studio. If the plugin shows "Failed to connect" while the console prints `invalid Header provided`, turn on **Allow HTTP Requests** for the place (Game Settings, Security). Close the window to stop the watchers. Every command in this file uses forward slashes. Rojo is pinned in `ember.toml`.

To refresh only `sourcemap.json` without serving, run `sourcemap.cmd` (Windows) or `sourcemap.sh` (macOS and Linux), or `rojo sourcemap default.project.json --output sourcemap.json` on any system. The editor reports `Unknown require` for a new file until it is rebuilt.

Preview the docs site with `docs.cmd` from the repository root (Windows only). It runs `npm install` when `node_modules/` is missing, then starts the VitePress dev server with `npm run docs:dev` and opens the browser. Close the window to stop it.

## Stories

`libs/videstate/stories/` has [UI Labs](https://ui-labs.luau.page/) stories, such as `DebugView.story.luau`, which previews the debug view with demo handlers. The `ui-labs` package is a dev dependency, so it is not published. To open the stories, install the UI Labs plugin in Roblox Studio, serve the project, and open the plugin. It runs in Studio's edit mode, so no playtest is needed.

Larvae only processes `src/`, so stories require VideState and the packages with Instance paths, such as `require(ReplicatedStorage.videstate:WaitForChild("VideState"))`. Do not run `larvae init` to add `stories/` as an input: with two inputs, Larvae writes `dist/src/` and `dist/stories/`, but the derived Rojo project still points at `dist/`.

## Checks

After every change, run these in the package you changed, or run `check.cmd` or `check.sh` at the root for all four. GitHub Actions runs the same `larvae check` and `larvae lint` for all four on every push and pull request (`.github/workflows/check.yml`), but not the Lest tests, which need Studio:

```sh
larvae check          # syntax and require errors
larvae lint src tests # lints only the project code, not dist/, packages/, or .lest/. The videstate package also lints stories
```

Warnings in `.lest/`, `dist/`, and `packages/` come from generated or vendored code and can be ignored.

## Tests

`lest` does not rebuild its test place, so rebuild it before every run. In the package folder:

```sh
larvae process
rojo build .larvae/build.project.json -o .lest/<package>-tests.rbxlx
lest
```

Here `<package>` is `core`, `schemas`, `engine`, or `videstate`. Every suite needs Roblox Studio, because Vide and the Roblox datatypes only load there. The engine's specs use `tests/support/VideState.luau`, which merges the API of the three packages the way the `videstate` package does.

Lest stops a spec file once its tests have run for 15 seconds in total, and reports it as a timeout. Keep each spec file well under that, and split a file by topic when it grows.

## Benchmark

`libs/engine/tests/bench/` measures many handlers transitioning at once. It is a separate suite that never runs by default. `Bench.luau` holds the shared rounds, and there is one spec for each way of connecting:

- `OnTransition.spec.luau` connects a callback with `onTransition`.
- `Animate.spec.luau` connects `animate`, which writes a Vide source for every field.
- `Overrides.spec.luau` connects `animate` with six `tweenOverrides` entries, and the matching entry is the last one, so the lookup is as slow as it can be.
- `Compare.luau` runs the same transitions with a normal rule, a static rule, and a hand-written shared loop, and prints the create, start, and frame times of each. It steps them with the manual clock, so Studio's frame cap does not matter, and waits for the heap to settle before each round. `Compare1000.spec.luau`, `Compare5000.spec.luau`, and `Compare10000.spec.luau` run it for one count each, because one file of all three passes Lest's deadline. Run them with `lest bench -t compare`.
- `PlainSources.spec.luau` compares a handler of a static and a dynamic rule with plain Vide sources written by hand, for creating, changing the state with the fields bound to effects, and reading a field. Run it with `lest bench -t plain`.
- `Creation.spec.luau` and `Running.spec.luau` time one operation at a time, such as making a rule, a handler, a connection, or a spring, and `setState`, the controls, `everyHandler`, and one frame of the shared loop. `Operations.luau` holds the helpers. Each prints a `[bench]` line with the median and the fastest time of one call, in microseconds.

`libs/engine/tests/memory/` is its own suite, because the collector of one suite disturbs the readings of another. Run it with `lest memory`. Each `[bench]` line says how many bytes one rule, handler, or connection keeps alive. Roblox cannot force a garbage collection, so `Operations.luau` waits until the heap stops falling, and every measurement is the median of three runs. Run it a few times: a reading that repeats is real, and a negative or far higher one is the collector.

`Leak.spec.luau` and `LeakTransitions.spec.luau` are in the same suite. They check that nothing inside VideState keeps a handler alive: each case makes 500 handlers, keeps them only in a table with weak values, and waits for the collector to free them all. `Survivors.luau` holds the wait, which makes several megabytes of garbage a frame, because the collector only advances as memory is allocated. Run them with `lest memory -t collected`.

```sh
larvae process
rojo build .larvae/build.project.json -o .lest/engine-tests.rbxlx
lest bench
```

It prints one `[bench]` line per round, with the time it took to create and connect the handlers, the time `setState` took on every handler, and the average and worst frame time while they animate. Studio caps the frame rate and changes it between runs, so the frame times are only a rough guide. The connect and `setState` times are the ones to compare, and a single run varies by about a quarter, so run it a few times and compare runs on the same machine.

### Recordings per version

`benchmarks/` keeps the results of `lest bench` and `lest memory` for each release of `videstate`, so a regression shows up as a diff. At the root, `./bench.sh record` (`bench record` on Windows) rebuilds the engine's test place, runs both suites twice, and writes `benchmarks/<version>.json`. `./bench.sh compare 0.8.0` compares that recording with the current version's and flags what moved by more than a quarter. It needs Node, which the docs site already uses. See `benchmarks/README.md`.

## Type checks

In each package, `src` must pass strict Luau analysis with the new type solver and the Roblox definitions. In `libs/videstate/`, `tests/types/RuleInferenceCheck.luau`, `tests/types/SchemaExports.luau`, `tests/types/TweenSettingsCheck.luau`, `tests/types/DefaultsCheck.luau`, `tests/types/StaticRuleCheck.luau`, `tests/types/RuleSchemaCheck.luau`, and `tests/types/StatesCheck.luau`, `tests/types/HandlerCheck.luau`, and `tests/types/StaticHandlerCheck.luau` must pass too, because they check what users get. `tests/types/RuleInferenceInvalidCheck.luau` contains intentionally invalid assignments and uses `--!nocheck` so they do not show up as normal diagnostics, and `tests/types/HandlerInvalidCheck.luau` does the same for handlers without a rule.

The Luau LSP extension ships an analyzer that can run them. In the package folder:

```sh
rojo sourcemap default.project.json --output <scratch>/sourcemap.json
<server> analyze --flag:LuauSolverV2=true \
    --definitions=@roblox=<globalStorage>/johnnymorganz.luau-lsp/globalTypes.PluginSecurity.d.luau \
    --sourcemap <scratch>/sourcemap.json --platform roblox \
    src
```

For `libs/videstate/`, also pass `tests/types/RuleInferenceCheck.luau tests/types/SchemaExports.luau tests/types/TweenSettingsCheck.luau tests/types/DefaultsCheck.luau tests/types/StaticRuleCheck.luau tests/types/RuleSchemaCheck.luau tests/types/StatesCheck.luau tests/types/HandlerCheck.luau tests/types/StaticHandlerCheck.luau`.

- `<server>` is `~/.vscode/extensions/johnnymorganz.luau-lsp-<version>-<platform>/bin/server`, or `server.exe` on Windows.
- `<globalStorage>` is `~/Library/Application Support/Code/User/globalStorage` on macOS, `~/.config/Code/User/globalStorage` on Linux, and `%APPDATA%/Code/User/globalStorage` on Windows.
- `<scratch>` is any folder outside the repository, so the sourcemap stays out of it.

Without `LuauSolverV2` the analyzer reports false errors, and errors inside `packages/` come from vendored Vide and can be ignored.

## Handler layout

Each feature of a handler has its own module under `libs/engine/src/Handler/`, with the functions and events it provides.
`libs/engine/src/Handler/init.luau` only creates them and wires them together.

| Module | Provides | Notes |
| --- | --- | --- |
| `Change.luau` | `onChange` | Runs once when the state changes. |
| `StateEvents.luau` | `onEnter`, `onExit` | Runs when the handler enters or leaves one state. |
| `Transition/` | `onTransition` | Tweens between states. `State` holds what the transition features share, `Connect` makes connections, `Start` starts a transition, `Scheduler` runs the frames, `Config/` validates the options of a connection, and `Group.luau` is the tween group of `videstate/core`. |
| `Pause.luau` | `pause`, `resume`, `onPause`, `onResume` | Pause state for every transition of the handler. |
| `ScaleSpeed.luau` | `scaleSpeed` | Speed scale for the running transition. |
| `Finish.luau` | `finish`, `onFinish`, `waitForFinish` | How a transition ends. |
| `SetState.luau` | `setState` | Changes the state and starts the change and transition events. |

Shared types go in `libs/engine/src/Types.luau`, and `libs/engine/src/Utils/StartTimeEvent.luau` is the event that `Pause` and `Finish` use.
`destroy` and the debug inspect function live in `libs/engine/src/Handler/init.luau`, because they read every feature.

`libs/engine/src/Every/` holds `VideState.everyHandler`. Every handler adds itself to `Every/Registry.luau`, a weak table, when it is
created and leaves it on `destroy`. `Every/Handler.luau` builds a group of filters over a snapshot of it, and `Every/Scale.luau` holds the global speed scale that every
handler multiplies its rate by.

`libs/engine/src/Debug/` holds `VideState.debug`. Every handler adds its inspect function to `Debug/Registry.luau`, a weak table,
when it is created. `Debug/init.luau` tracks the handlers passed to `track`, and `Debug/View.luau` is the Vide
component.

## Conventions

- Modules inside a package require each other relatively, never through an alias. In an `init.luau`, `@self` reaches its children.
- Dependencies are required relatively too, such as `require("../packages/roblox/Vide")`, never through the `@packages` or `@luau-packages` aliases. An installed package gets its own `packages/` link files, so these paths resolve after `embr install`, while an alias would not. The aliases in each `.luaurc` are only for `tests/` and the tools.
- A module that is not an `init.luau` requires the packages. An `init.luau` cannot reach `packages/` with a relative path, so the engine has `Dependencies.luau` and the `videstate` package has `Types.luau` and `Api.luau`.
- The Rojo projects name the packages folder `packages` in lowercase, to match those relative requires. Do not rename it to `Packages`.
- Schema helpers and individual schema modules are internal. Users should use the builders on `VideState`.
- Update the docs and the `CHANGELOG.md` of the package you changed with every API change. The `videstate` package lists changes to what it returns.
