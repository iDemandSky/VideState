@echo off
rem Records the engine benchmarks in benchmarks/<version>.json, or compares two recordings. See benchmarks/README.md.
rem bench record, bench compare 0.8.0, bench list
cd /d "%~dp0"
node benchmarks/bench.mjs %*
