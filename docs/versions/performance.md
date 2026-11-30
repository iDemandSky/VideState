---
title: Performance changes
description: How the speed and memory of VideState changed in each version, the latest first.
---

# Performance changes

Each section lists how a version changed the speed or the memory of VideState, measured with the benchmark in
`tests/bench/` in Roblox Studio, on one machine, before and after the change. A single run varies by about a quarter, so
compare the size of a change, not the exact numbers. The numbers of the current version, and what they mean for your
game, are on the [Performance](/introduction/performance) page.

## 0.8.0 {#in-0-8-0}

### Handlers

A handler became much lighter, and a handler that only binds its sources and changes state now costs close to plain Vide
sources.

| What | Before | After |
| --- | --- | --- |
| `setState` with nothing connected | 18–26 µs | 2.2–2.4 µs |
| `setState` with one `animate` | 24–35 µs | 14–20 µs |
| `rule.new` with 4 states of 2 fields | 35–45 µs | ≈15 µs |
| A handler with 4 states of 2 fields, in memory | ≈21.4 KB | 5.7–6.5 KB |
| A handler with one `animate` connection, in memory | ≈23 KB | ≈10 KB |
| A running transition with one `animate` connection, in memory | 8.6–9.0 KB | ≈5.3 KB |
| Changing the state of a static handler with bound fields | ≈7.7 µs | ≈0.9 µs |
| Changing the state of a dynamic handler with bound fields | ≈29 µs | ≈3 µs |

- A handler makes its features, such as its events, pause, transitions, and sequences, the first time one is used, and
  its functions the first time they are read. The first connection of a kind on a handler now includes the feature it
  needs, so it costs a little more than a later one.
- Checking a Vide source reads it once, without a reactive scope. Before, every check built and destroyed a Vide effect.
- `setState` reads the values of the state it leaves only when an `onChange` listener or a transition connection
  receives them.

### Frames

A frame of the shared loop became about 35 to 40% cheaper. With 1,000 handlers in a transition, one step took 1.4–1.5 ms
with one `animate` connection on each handler and 4.1–5.7 ms with three, and takes ≈0.8 ms and ≈2.4 ms now.

The comparison with hand-written code measured each change on its own:

| Change | Frame at 1,000 | Frame at 5,000 | Frame at 10,000 |
| --- | --- | --- | --- |
| Before | ≈1.5 ms | ≈27 ms | ≈57 ms |
| `animate` and `progress` read each frame without building a table | ≈1.03 ms | ≈22 ms | ≈46 ms |
| One protected call per frame instead of one per transition | ≈1.00 ms | ≈21.4 ms | ≈46 ms |
| The list of transitions is compacted in place | ≈0.98 ms | 16.5–19 ms | ≈42 ms |
| The eased progress is reused between transitions with the same easing | no change with a linear easing, ≈19% less at 1,000 with a shared `spring` | within noise | within noise |
| Settings that are plain values are read once per transition | ≈0.89 ms | ≈16.7 ms | ≈38 ms |

Each row includes the ones above it, and each was measured in two runs on the same machine, so differences of a few
percent are noise. Before these changes the hand-written side also looked slower at 10,000 components (≈14–16 ms),
because the collector was freeing the tables that VideState built on every frame while the hand-written side ran.

## 0.4.0 {#in-0-4-0}

VideState tweens values itself instead of using Ripple. The shared frame step blends every field and the alpha with one
eased progress and builds no signals, which made each connection 20 to 30% faster, with the same values.

## 0.2.0 {#in-0-2-0}

Every running transition is stepped by one shared loop, which runs only while a transition is running, instead of a
loop for each transition.
