#!/usr/bin/env sh
# Records the engine benchmarks in benchmarks/<version>.json, or compares two recordings. See benchmarks/README.md.
# ./bench.sh record, ./bench.sh compare 0.8.0, ./bench.sh list
cd "$(dirname "$0")" || exit 1
node benchmarks/bench.mjs "$@"
