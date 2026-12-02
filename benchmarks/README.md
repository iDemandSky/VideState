# Benchmark recordings

Each `<version>.json` here holds the `[bench]` lines of `lest bench` and `lest memory` in `libs/engine`, recorded for one
release of `videstate`. Comparing two of them shows what a version made faster or slower, without measuring the old
version again by hand.

Lest needs Roblox Studio, so a recording can only be made on a machine that has it, not in CI.

## Record

At the root, with Studio installed and the packages installed (`check.cmd` or `check.sh` does both):

```sh
./bench.sh record        # bench record on Windows
```

It rebuilds the engine's test place, runs `lest bench` and `lest memory` twice each, and writes
`benchmarks/<version>.json`, where the version is the one in `libs/videstate/ember.toml`. Every measurement keeps the
value of each run, so the file shows how much the runs differed. Recording again for the same version replaces the file.

- `--runs 3` runs each suite three times.
- `--only bench` or `--only memory` runs one suite and keeps the other's numbers in the file.
- `--name <name>` writes `benchmarks/<name>.json` instead, for a recording that is not a release, such as one made before
  a change.
- `--skip-build` uses the test place as it is.

Run it with nothing else busy on the machine. A recording made on another machine is not comparable, so record every
version on the same one, and record the older version again when the machine changes.

## Compare

```sh
./bench.sh compare 0.8.0           # 0.8.0 against the current version's recording
./bench.sh compare 0.8.0 0.9.0     # two recordings
./bench.sh compare 0.8.0 --all     # every measurement, not only the flagged ones
./bench.sh list                    # the recordings, with their dates and commits
```

It prints a Markdown table. Every measurement is a cost (time, bytes, or a ratio to the hand-written loop), so higher is
worse. A measurement is flagged `worse` or `better` when its median moved by more than 25% (`--threshold` changes it)
and the runs of the two recordings do not overlap, because one run varies by about a quarter. The real-frame times of
`Bench.luau` (`average frame`, `worst frame`) follow Studio's frame cap, so read them as a rough guide.

A measurement that is only in one recording, such as a new benchmark, is listed under the table.

## When to record

- Before a release, on the commit being released, so the file matches the tag.
- Before and after a change that should move the speed or the memory, with `--name`, to put numbers in the commit
  message and on the Performance pages of the docs. Delete those extra files once the release has its own recording.
