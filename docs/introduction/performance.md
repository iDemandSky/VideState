---
title: Performance
description: How VideState runs transitions, and what a benchmark in Roblox Studio measured.
---

# Performance

Every running transition of every handler is stepped by one shared loop, which runs only while a transition
is running. The first frame of a transition is sent inside `setState`, and later frames are sent by the loop.

- `onTransition` callbacks must not yield. A yield holds up the loop, and with it every running transition.
- A callback that raises an error stops only its own connection. The error is still reported in the output, and
  the other connections keep running.

The numbers come from the benchmark in `tests/bench/`, run in Roblox Studio on one machine. A single call takes
microseconds, so a run varies by about a quarter, and a range shows that. Studio caps its frame rate, so the cost of a
frame is measured with the [manual clock](/guide/testing) instead of real frames.

## One operation at a time

Creating, once per rule, handler, or connection:

| Operation | Time |
| --- | --- |
| A schema such as `float` or `union` | ≈2 µs |
| A `record` schema with 3 fields | ≈9 µs |
| A rule with 2 fields, with or without tags and `allowedTransitions` | ≈3 µs |
| A rule with 20 fields | 30–45 µs |
| `VideState.rules.extendDynamic` | 6–7 µs |
| `rule.new` with 4 states of 2 fields | 35–45 µs |
| `rule.new` with 4 states of 20 fields | 195–270 µs |
| `rule.new` and `destroy` | 35–50 µs |

Connecting to a handler:

| Operation | Time |
| --- | --- |
| `onChange` | ≈0.5 µs |
| `onEnter` | ≈0.7 µs |
| `progress` | ≈0.9 µs |
| `animate` | 2.5–3 µs |
| `onTransition` | ≈4 µs |
| `onTransition` with six `tweenOverrides`, where the matching one is last | 13–19 µs |

Easings:

| Operation | Time |
| --- | --- |
| `VideState.bezier` | ≈1 µs |
| `VideState.spring` with options it has not seen before | ≈1.1 ms |
| `VideState.spring` with options it has seen before | 18–24 µs |
| Evaluating a `spring` at one point | ≈0.3 µs |
| Evaluating a `bezier` at one point | ≈0.2 µs |

Make a spring once, when the module loads, and keep it. The first call with a set of options solves for it, and a later
call with the same options is answered from a cache, but it still builds the key, so it is not free.

Running:

| Operation | Time |
| --- | --- |
| `setState` with nothing connected | 18–26 µs |
| `setState` with one `onTransition`, `animate`, or `progress` connection | 24–35 µs |
| `setState` with three `animate` connections | 43–50 µs |
| `setState` with a `spring` easing, a `delay`, or `instant = true` | about the same as one connection |
| `pause` and `resume` | 0.4–0.5 µs |
| `scaleSpeed` and `finish` | 0.26–0.42 µs |
| `playSequence` of three instant steps, started and stopped | 80–105 µs |
| `everyHandler.setState` on 1,000 handlers, with or without `stagger` | 28–30 ms, ≈29 µs per handler |
| `everyHandler.count` with a filter, on 1,000 handlers | 0.49–0.68 ms |

`setState` takes about the same with any kind of connection, and the differences between rows are inside the noise of
a run. What the connections change is the cost of the frames that follow. These numbers are from 0.8.0 and read higher
than the ones measured for 0.7.0 (11–20 µs with nothing connected). The [comparison](#compared-with-hand-written-code)
below starts transitions as fast as it did before the 0.8.0 changes, so the difference is most likely the machine, not
VideState, but it was not confirmed.

## Cost of a frame

With 1,000 handlers that are all in a transition, one step of the shared loop took 0.87–0.91 ms with one `animate`
connection on each handler. With three it took 4.1–4.4 ms in the median round and 3.0–3.9 ms in the fastest, and it
varies more between runs. That is ≈0.9–1.5 µs for each connection, for a frame. At 60 frames per second a frame has
16.7 ms, so 1,000 connections use ≈5% of it. Before 0.8.0 the same frame took 1.4–1.5 ms and 4.1–5.7 ms. The benchmark
waits for the collector before it measures the frames.

## Many handlers at once

A transition on many handlers at once, each with one connection and two tweened fields:

| Handlers | Connecting all of them | `setState` on all of them |
| --- | --- | --- |
| 1,000 | 33–41 ms | 13–30 ms |
| 5,000 | 160–320 ms | 130–160 ms |
| 10,000 | 480–540 ms | 205–310 ms |

`animate` and `onTransition` cost about the same. `tweenOverrides` with six entries, where the matching entry was the
last one, added ≈15 µs to connecting each handler, and a connection with no overrides pays nothing.

## Compared with hand-written code

`Compare.spec.luau` runs the same job twice: many components that each move a number and a `UDim2` source from one state to another over the same duration with a linear easing. One side uses VideState (`rule.new` and `animate`), and the other is a hand-written shared loop. Both sides are stepped with the same delta using the [manual clock](/guide/testing), and both write the same sources.

The hand-written side is the best case for hand-written code, so the gap is the most you would see. It has no easing choice, delay, pause, speed scale, or validation, and it does not continue an interrupted transition. VideState does all of those.

| Components | | Create | Start (`setState`) | One frame |
| --- | --- | --- | --- | --- |
| 1,000 | VideState, dynamic rule | 41–47 ms | 22–25 ms | 0.88–0.94 ms |
| | VideState, [static rule](/guide/rules#static-rules) | 18–24 ms | 9–11 ms | 0.85–0.87 ms |
| | By hand | ≈0.3 ms | ≈0.1 ms | 0.18–0.19 ms |
| 5,000 | VideState, dynamic rule | 207–223 ms | 127–129 ms | 12.3–14.1 ms |
| | VideState, static rule | ≈122 ms | 49–57 ms | 10.9–12.3 ms |
| | By hand | 1.7–2.0 ms | 1.3–1.7 ms | ≈1.05 ms |
| 10,000 | VideState, dynamic rule | 546–569 ms | 253–279 ms | 37.5–38.8 ms |
| | VideState, static rule | ≈300 ms | 90–93 ms | ≈34.9 ms |
| | By hand | 7–10 ms | 3–4 ms | 2.5–2.8 ms |

The test waits for the collector to finish before each round. Without that wait, the garbage of one round was
collected during the next, and whichever side ran second at 10,000 components looked several times slower.

A [static rule](/guide/rules#static-rules) takes plain values, checks them once in `new`, and never checks them again.
It created handlers about twice as fast as a dynamic rule and started transitions about 2.5 times as fast. A frame costs
about the same, because a running transition does not read the states.

In this test a VideState frame costs about 5 times a hand-written one at 1,000 components, and about 12 to 15 times at 5,000 and 10,000. Creating the components costs far more, because each handler validates its states and sets up its events. At 1,000 components, a frame costs about 0.9 ms, which is roughly 5% of a 60 fps frame, and the cost grows with the number of components that are animating at the same moment, not with the number that exist. Most interfaces animate far fewer than that at once.

0.8.0 made a frame cheaper. A frame of the same test took ≈1.5 ms at 1,000 components, ≈27 ms at 5,000, and ≈57 ms at 10,000 before it, so it is about 40% faster at 1,000 and about 35% faster at the larger counts:

| Change in 0.8.0 | Frame at 1,000 | Frame at 5,000 | Frame at 10,000 |
| --- | --- | --- | --- |
| Before | ≈1.5 ms | ≈27 ms | ≈57 ms |
| `animate` and `progress` read each frame without building a table | ≈1.03 ms | ≈22 ms | ≈46 ms |
| One protected call per frame instead of one per transition | ≈1.00 ms | ≈21.4 ms | ≈46 ms |
| The list of transitions is compacted in place | ≈0.98 ms | 16.5–19 ms | ≈42 ms |
| The eased progress is reused between transitions with the same easing | no change with a linear easing, ≈19% less at 1,000 with a shared `spring` | within noise | within noise |
| Settings that are plain values are read once per transition | ≈0.89 ms | ≈16.7 ms | ≈38 ms |

Each row includes the ones above it, and each was measured in two runs on the same machine, so differences of a few percent are noise. Before 0.8.0 the hand-written side also looked slower at 10,000 components (≈14–16 ms), because the collector was freeing the tables that VideState built on every frame while the hand-written side ran.

So VideState is not a cheap way to animate. You trade that cost for the features above, and for not writing the code. If you animate thousands of values at once, or a value changes on every frame, use a plain Vide source or your own loop for those.

## Memory

The memory is read from Luau's heap after the collector has freed what was waiting, with `lest memory`. Roblox cannot
force a collection, so a reading can be off by a few percent, and the numbers below are the ones that repeated in
every run. They are what each thing keeps alive, measured for 0.8.0.

| What | Memory |
| --- | --- |
| A rule with 2 fields | ≈4.0 KB |
| A rule with 20 fields | ≈19.9 KB |
| A handler with 4 states of 2 fields, without the Vide sources of its states | ≈21.4 KB |
| `onChange` | ≈0.2 KB |
| `onEnter` | 0.25–0.29 KB |
| `onTransition` | ≈1.0 KB |
| `progress` | ≈1.36 KB |
| `animate`, with two sources | ≈1.8 KB |
| `onTransition` with six `tweenOverrides` | ≈11.1 KB |
| A running transition with one `animate` connection, while it runs | 8.6–9.0 KB |

- A rule is shared by all of its handlers, so make one rule for many components. A handler is the expensive part.
- 1,000 handlers with one `animate` connection each hold ≈23 MB, and a transition running on all of them holds ≈9 MB
  more.
- 0.8.0 made a running transition smaller (≈12 KB before) and a rule, a handler, and `animate` a little larger, because
  of the tag functions, `isStatic`, and the reader that lets `animate` skip a table on every frame.
- A connection with six `tweenOverrides` holds eleven times what one without them does. That only matters with thousands of
  connections. The reading includes the tables that you pass in.

Measure your own use. The numbers depend on the device, the number of fields, and the work your callbacks do.
