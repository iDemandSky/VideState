# Rework plan (0.8.0)

The user asked on 2026-11-30 to rework every part of VideState that the benchmarks show is costly, starting with the schemas, so a handler can stand in for plain Vide sources. Work through the stages in order. Update the status line of a stage when it changes, and tell the user when a stage is done.

## Rules for every stage

- No change to the public API or to the types the analyzer infers. The type tests in `libs/videstate/tests/types/` pass unchanged, and every error message stays the same, word for word, unless the user agrees to change it.
- Measure before and after with the benchmarks in `libs/videstate/tests/bench/` (`lest bench`, `lest bench -t plain`) and `lest memory`, on the same machine in the same session. A run varies by about a quarter, so run twice when a change is small.
- One change per commit, with its numbers in the commit message. Add the before and after to the 0.8.0 section of `docs/versions/performance.md`, and update the current numbers on `docs/introduction/performance.md`.
- Run `check.cmd` and the analyzer (see [larvae-checks.md](larvae-checks.md)) before each commit.
- Leave alone what costs nothing measurable: `everyHandler`, `debug`, `info`, tags, and the registries.

## Stage 1: own schema core, replacing Typed

Status: done on 2026-11-30. A dynamic state change went from 7.8–15 µs to 1.9–3.4 µs, `setState` with nothing connected from 4.9–7.1 µs to 1.9–2.6 µs, and a handler from 5.7–6.5 KB to ≈3.5 KB. See `docs/versions/performance.md`.

- `libs/videstate/src/Schemas/Core/` holds the schema type, the parse results and issues, and the `table`, `union`, and `optional` builders, in place of `typed/core` and `typed/engine`. Typed's type functions for `table` are kept with Typed's MIT notice.
- Each schema has a private `_validate(value) -> (ok, valueOrIssues)` that allocates nothing on success. `parse`, `unwrapParse`, and `cast` stay, built on it, so a schema looks the same from outside. `table` calls `_validate` of its fields directly, and falls back to `parse` for a field schema without one.
- Issues are made only on failure, with the same types, messages, contexts, and order as Typed, so `formatIssues` gives the same text.
- Parity first: before Typed is removed, `libs/videstate/tests/fixtures/ParseGolden.luau` records the result of every builder on a corpus of valid and invalid values, made with the Typed version. `Parity.spec.luau` checks the new core against it, and stays as a regression test.
- The engine reads `Infer`, `Schema`, and the issue formatter from the schemas instead of `TypedCore`. `typed/core` and `typed/engine` leave every `ember.toml`.
- Done when the parity test, every suite, and the type tests pass, and the benchmarks show the cost of `new` and of a dynamic `setState`.

## Stage 2: checked states shared between handlers

Status: done on 2026-11-30. Creating a static handler from a shared frozen table went from 6.4–9.8 µs to 3.4–4.8 µs. The rest is the handler itself (its source, its record, and the registries).

- A static rule keeps the result of checking a frozen states table, keyed weakly by the table, so handlers that pass the same table share one check and one frozen copy. A table that is not frozen is checked every time, because it can change.

## Stage 3: starting a transition

Status: done on 2026-11-30. A running transition went from ≈4.3 KB to ≈2.6 KB, and starting one on 1,000 dynamic handlers from ≈12 ms to ≈10.5 ms. Timing one `setState` with a connection is swamped by the collector in `Running.spec.luau`, so the start is measured with `Compare1000.spec.luau` and the memory with `lest memory`. A plan cache in the core keyed by weak tables made dynamic rules twice as slow, because every transition made a new weak table: plans are kept only in a static rule's state set.

- Cut the tables that `setState` allocates per connection when a transition starts (the list of ids, the transition, the run, the tween group), reusing them where a connection's previous run has ended.

## Stage 4: the frame step

Status: done on 2026-11-30. Number fields blend inline (their plan slot holds `false` instead of a blend), `animate` writes from the group's positions, and a run reads its speed inline. One `animate` on 1,000 handlers went from ≈883 µs to ≈797 µs a frame in two alternating runs of each. Three connections varied from 2.9 to 4.5 ms with either version, so that case could not be told apart.

## After the rework

Every stage is done. The user plans to make 0.8.0 the big release, and to call it 1.0.0 if it proves stable enough. That is the user's call.

- Try a fast path for plain number fields in the tween blend. Keep it only if the frame benchmark shows a gain beyond the noise.
