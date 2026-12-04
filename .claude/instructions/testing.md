# Testing

- `lest` does not rebuild its test place, so it can silently run stale code. Always rebuild first, then run, in `libs/videstate`:
  ```sh
  larvae process
  rojo build .larvae/build.project.json -o .lest/videstate-tests.rbxlx
  lest
  ```
  Use `lest -t "<text>"` to run only tests whose name contains the text.
- `check.sh` (macOS and Linux) and `check.cmd` (Windows) at the root do every step: install, check, lint, build the place, and run the tests. Run it before saying a change works.
- Building the place from `default.project.json` fails, because the `@VideState` aliases are only rewritten by `larvae process`.
- The suites need the `studio` backend because Vide and the Roblox datatypes only load inside Roblox. The `native` backend fails at `require` of Vide, and has no `UDim2` or `Color3`.
- A spec that needs the whole API requires `@VideState`, which is `tests/support/VideState.luau`: it loads the processed package through an instance require. A spec that also requires `@Core/...` or `@Schemas/...` gets a second copy of those modules from `src/`, so use them only in the specs of the core and the schemas, which do not load `@VideState`. The files in `tests/types/` require `../../src`, because the support module does not carry every type.
- If Studio fails to launch, report the change as unverified.
- Lest stops a spec file after 15 seconds of tests in total and reports `spec exceeded its deadline`. That is not a hang. Keep each file well under it, and split a file by topic when it grows (`Rule`, `Transition`, `TransitionControls`).
- Studio's first frame can take over a second. A test that runs first can see a short transition finish early, so use durations of a few seconds where a test needs the transition to still be running, and `scaleSpeed` to end it quickly.
- `lest bench` and `lest memory` run in `libs/videstate`. See `CONTRIBUTING.md`.
- `benchmarks/<version>.json` holds both suites' results for each release. `bench.sh` and `bench.cmd` at the root record and compare them (`record`, `compare <old> [<new>]`, `list`), through `benchmarks/bench.mjs`. See `benchmarks/README.md`.
