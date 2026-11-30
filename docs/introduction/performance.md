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
| `rule.new` with 4 states of 2 fields | ≈15 µs |
| `rule.new` with 4 states of 20 fields | 65–81 µs |
| `rule.new` and `destroy` | 7–16 µs |

Connecting to a handler, where the connection is the first of its kind on that handler:

| Operation | Time |
| --- | --- |
| `onChange` | 0.20–0.25 µs |
| `onEnter` | 0.22–0.27 µs |
| `progress` | ≈0.7 µs |
| `animate` | ≈1.5 µs |
| `onTransition` | 0.6–0.7 µs |
| `onTransition` with six `tweenOverrides`, where the matching one is last | 19–23 µs |

A handler makes each of its features, such as its events or its transitions, the first time one of them is used, so a handler that only binds its sources and calls `setState` never makes them.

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
| `setState` with nothing connected | 2.2–2.4 µs |
| `setState` with one `onChange` | ≈6 µs |
| `setState` with one `onEnter` and one `onExit` | ≈4 µs |
| `setState` with one `onTransition`, `animate`, or `progress` connection | 14–20 µs |
| `setState` with three `animate` connections | ≈24 µs |
| `setState` with a `spring` easing, a `delay`, or `instant = true` | about the same as one connection |
| `pause` and `resume` | 0.4–0.5 µs |
| `scaleSpeed` and `finish` | 0.26–0.42 µs |
| `playSequence` of three instant steps, started and stopped | 49–52 µs |
| `everyHandler.setState` on 1,000 handlers, with or without `stagger` | 12–19 ms, under 20 µs per handler |
| `everyHandler.count` with a filter, on 1,000 handlers | 0.49–0.64 ms |

With nothing that receives the values, such as an `onChange` listener or a transition connection, `setState` checks only
the state it changes to. With one, it also reads the values of the state it leaves, so the callbacks get both. The
transition connections take about the same, and what they change is the cost of the frames that follow.

## Cost of a frame

With 1,000 handlers that are all in a transition, one step of the shared loop took ≈0.8 ms with one `animate`
connection on each handler, and ≈2.4 ms with three. That is ≈0.8 µs for each connection, for a frame. At 60 frames per second a frame has
16.7 ms, so 1,000 connections use ≈5% of it. Before 0.8.0 the same frame took 1.4–1.5 ms and 4.1–5.7 ms. The benchmark
waits for the collector before it measures the frames.

## Many handlers at once

A transition on many handlers at once, each with one connection and two tweened fields:

| Handlers | Connecting all of them | `setState` on all of them |
| --- | --- | --- |
| 1,000 | 19–23 ms | 14–16 ms |
| 5,000 | 88–180 ms | 70–80 ms |
| 10,000 | 180–430 ms | 160–205 ms |

`animate` and `onTransition` cost about the same. `tweenOverrides` with six entries, where the matching entry was the
last one, added ≈15 µs to connecting each handler, and a connection with no overrides pays nothing.

## Compared with hand-written code

`Compare.spec.luau` runs the same job twice: many components that each move a number and a `UDim2` source from one state to another over the same duration with a linear easing. One side uses VideState (`rule.new` and `animate`), and the other is a hand-written shared loop. Both sides are stepped with the same delta using the [manual clock](/guide/testing), and both write the same sources.

The hand-written side is the best case for hand-written code, so the gap is the most you would see. It has no easing choice, delay, pause, speed scale, or validation, and it does not continue an interrupted transition. VideState does all of those.

| Components | | Create | Start (`setState`) | One frame |
| --- | --- | --- | --- | --- |
| 1,000 | VideState, dynamic rule | ≈22 ms | ≈18 ms | ≈0.91 ms |
| | VideState, [static rule](/guide/rules#static-rules) | ≈11 ms | ≈10 ms | ≈0.85 ms |
| | By hand | ≈0.2 ms | ≈0.1 ms | ≈0.18 ms |
| 5,000 | VideState, dynamic rule | ≈128 ms | ≈67 ms | ≈12.9 ms |
| | VideState, static rule | ≈104 ms | ≈50 ms | ≈12.6 ms |
| | By hand | ≈1.8 ms | ≈1.5 ms | ≈1.1 ms |
| 10,000 | VideState, dynamic rule | ≈255 ms | ≈171 ms | ≈32.6 ms |
| | VideState, static rule | ≈233 ms | ≈95 ms | ≈31.8 ms |
| | By hand | ≈11 ms | ≈3.9 ms | ≈2.8 ms |

The test waits for the collector to finish before each round. Without that wait, the garbage of one round was
collected during the next, and whichever side ran second at 10,000 components looked several times slower.

A [static rule](/guide/rules#static-rules) takes plain values, checks them once in `new`, and never checks them again.
It created handlers up to twice as fast as a dynamic rule and started transitions about twice as fast. A frame costs
about the same, because a running transition does not read the states.

In this test a VideState frame costs about 5 times a hand-written one at 1,000 components, and about 11 to 12 times at 5,000 and 10,000. Creating the components costs far more, because each handler validates its states and sets up its events. At 1,000 components, a frame costs about 0.9 ms, which is roughly 5% of a 60 fps frame, and the cost grows with the number of components that are animating at the same moment, not with the number that exist. Most interfaces animate far fewer than that at once.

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

## Compared with plain Vide sources

Many components only switch between looks, with no animation. `PlainSources.spec.luau` compares that case: a component with a number and a `UDim2` field, either as two plain Vide sources written from a table of values when the state changes, or as a handler whose `sources` are bound instead. Each field is bound to a Vide effect, as a property would be, so a change also pays for the update.

| Per component | Plain Vide sources | Static rule | Dynamic rule |
| --- | --- | --- | --- |
| Create | ≈1.4 µs | ≈10 µs | ≈11 µs |
| Change the state, with the fields bound | ≈0.7 µs | ≈0.9 µs | ≈3 µs |
| Read a field | ≈0.07 µs | ≈0.16 µs | ≈0.25 µs |

- Changing the state of a handler of a static rule costs about the same as writing the sources by hand, and reading a field costs a fraction of a microsecond more.
- A dynamic rule checks the values of its sources on every change, which is the difference in its row.
- Creating a handler costs about 10 µs more than two sources, because it checks its states. 1,000 components take about 10 ms to create.

So a handler can stand in for a set of plain sources where the states are known, and it adds the checks, the events, and the transitions when you want them. Measure your own use, because a single run varies by about a quarter.

## Speed and memory in 0.8.0

0.8.0 made a handler much lighter. These are the numbers of the same benchmarks before and after the changes:

| What | Before | After |
| --- | --- | --- |
| `setState` with nothing connected | 18–26 µs | 2.2–2.4 µs |
| `setState` with one `animate` | 24–35 µs | 14–20 µs |
| `rule.new` with 4 states of 2 fields | 35–45 µs | ≈15 µs |
| A handler with 4 states of 2 fields, in memory | ≈21.4 KB | 5.7–6.5 KB |
| A handler with one `animate` connection, in memory | ≈23 KB | ≈10 KB |
| Changing the state of a static handler with bound fields | ≈7.7 µs | ≈0.9 µs |
| Changing the state of a dynamic handler with bound fields | ≈29 µs | ≈3 µs |

- A handler makes its features, such as its events, pause, transitions, and sequences, the first time one is used, and its functions the first time they are read.
- Checking a Vide source reads it once, without a reactive scope. Before, every check built and destroyed a Vide effect.
- `setState` reads the values of the state it leaves only when something receives them.

## When to use something else

So VideState is not a cheap way to animate. You trade that cost for the features above, and for not writing the code. If you animate thousands of values at once, or a value changes on every frame, use a plain Vide source or your own loop for those.

## Memory

The memory is read from Luau's heap after the collector has freed what was waiting, with `lest memory`. Roblox cannot
force a collection, so a reading can be off by a few percent, and the numbers below are the ones that repeated in
every run. They are what each thing keeps alive, measured for 0.8.0.

| What | Memory |
| --- | --- |
| A rule with 2 fields | ≈4.0 KB |
| A rule with 20 fields | ≈19.9 KB |
| A handler with 4 states of 2 fields, without the Vide sources of its states | 5.7–6.5 KB |
| The first `onChange` of a handler | ≈1.1 KB |
| The first `onEnter` of a handler | ≈0.9 KB |
| The first `onTransition` of a handler | ≈3.3 KB |
| The first `progress` of a handler | ≈3.6 KB |
| The first `animate` of a handler, with two sources | ≈4.0 KB |
| The first `onTransition` of a handler, with six `tweenOverrides` | ≈13.4 KB |
| A running transition with one `animate` connection, while it runs | ≈5.3 KB |

- A rule is shared by all of its handlers, so make one rule for many components. A handler is the expensive part.
- The first connection of a kind includes the feature it needs, such as the events or the transitions of the handler. A
  later connection of the same kind costs what it did before, about 0.2 KB for an event and 1 to 2 KB for a transition.
- 1,000 handlers with one `animate` connection each hold ≈10 MB, and a transition running on all of them holds ≈5 MB
  more.
- A connection with six `tweenOverrides` holds eleven times what one without them does. That only matters with thousands of
  connections. The reading includes the tables that you pass in.

Measure your own use. The numbers depend on the device, the number of fields, and the work your callbacks do.
