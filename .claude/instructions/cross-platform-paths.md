# Cross-platform paths

- Write every path in docs, scripts, and config with forward slashes, such as `.larvae/build.project.json`. Backslashes only work on Windows.
- Match the exact case of file and folder names. Linux and macOS are case-sensitive, so `tests/types` and `Tests/types` are different paths.
- Do not hard-code a user folder such as `C:/Users/...` or `~/AppData/...`. Describe the location per OS, or use `~`.
- The dev launchers are `serve.cmd` (Windows) and `serve.sh` (macOS and Linux), `sourcemap.cmd` and `sourcemap.sh` refresh only the sourcemap, `check.cmd` and `check.sh` check all four packages, and `bench.cmd` and `bench.sh` record and compare the benchmarks. They use Rojo and the pinned tools. The user first removed `serve.sh`, then asked for it back. Keep each pair in step, and keep `.sh` files LF and `.cmd` files CRLF (see `.gitattributes`).
