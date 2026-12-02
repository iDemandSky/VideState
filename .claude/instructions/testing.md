# Testing

- `lest` does not rebuild its test place, so it can silently run stale code. Always rebuild first, then run, in the package folder (`libs/core`, `libs/schemas`, `libs/engine`, or `libs/videstate`):
  ```sh
  larvae process
  rojo build .larvae/build.project.json -o .lest/<package>-tests.rbxlx
  lest
  ```
  Use `lest -t "<text>"` to run only tests whose name contains the text.
- `check.sh` (macOS and Linux) and `check.cmd` (Windows) at the root do every step for all four packages in dependency order, and publish each one to the local registry so the next installs it. Run it before saying a change works across packages.
- Building the place from `default.project.json` fails, because the `@VideState` aliases are only rewritten by `larvae process`.
- The suites need the `studio` backend because Vide and the Roblox datatypes only load inside Roblox. The `native` backend fails at `require` of Vide, and has no `UDim2` or `Color3`.
- A spec that needs the whole API requires `@VideState`. In the engine that is `tests/support/VideState.luau`, which merges the three packages, and it loads the engine through instance requires. A spec must not require engine internals through `@VideStateEngine/...`, because the bundler would load a second copy of a module that holds state.
- If Studio fails to launch, report the change as unverified.
- Lest stops a spec file after 15 seconds of tests in total and reports `spec exceeded its deadline`. That is not a hang. Keep each file well under it, and split a file by topic when it grows (`Rule`, `Transition`, `TransitionControls`).
- Studio's first frame can take over a second. A test that runs first can see a short transition finish early, so use durations of a few seconds where a test needs the transition to still be running, and `scaleSpeed` to end it quickly.
- `lest bench` and `lest memory` run in `libs/engine`. See `CONTRIBUTING.md`.
- `benchmarks/<version>.json` holds both suites' results for each release. `bench.sh` and `bench.cmd` at the root record and compare them (`record`, `compare <old> [<new>]`, `list`), through `benchmarks/bench.mjs`. See `benchmarks/README.md`.
