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

The numbers come from the benchmark in `tests/bench/`, run in Roblox Studio on one machine. How they changed from one
version to the next is on the [Performance changes](/versions/performance) page. A single call takes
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
| `rule.new` with 4 states of 2 fields | 12–18 µs |
| `rule.new` with 4 states of 20 fields | 63–87 µs |
| `rule.new` and `destroy` | 7–19 µs |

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
| `setState` with nothing connected | 1.9–2.6 µs |
| `setState` with one `onChange` | 2.5–6.6 µs |
| `setState` with one `onEnter` and one `onExit` | 1.9–3.5 µs |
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

With 1,000 handlers that are all in a transition, one step of the shared loop took 0.76–0.80 ms with one `animate`
connection on each handler, and 2.2–3.4 ms with three, which varies more between runs. That is about 0.8 µs for each
connection, for a frame. At 60 frames per second a frame has
16.7 ms, so 1,000 connections use ≈5% of it. The benchmark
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
| 1,000 | VideState, dynamic rule | 16–17 ms | ≈10.5 ms | ≈0.83 ms |
| | VideState, [static rule](/guide/rules#static-rules) | 13–16 ms | ≈9.4 ms | ≈0.79 ms |
| | By hand | ≈0.2 ms | ≈0.1 ms | ≈0.18 ms |
| 5,000 | VideState, dynamic rule | ≈128 ms | ≈67 ms | ≈12.9 ms |
| | VideState, static rule | ≈104 ms | ≈50 ms | ≈12.6 ms |
| | By hand | ≈1.8 ms | ≈1.5 ms | ≈1.1 ms |
| 10,000 | VideState, dynamic rule | 203–214 ms | 118–127 ms | 27–31 ms |
| | VideState, static rule | 147–185 ms | ≈95 ms | 26–31 ms |
| | By hand | ≈11 ms | ≈3.9 ms | ≈2.8 ms |

The test waits for the collector to finish before each round. Without that wait, the garbage of one round was
collected during the next, and whichever side ran second at 10,000 components looked several times slower.

A [static rule](/guide/rules#static-rules) takes plain values, checks them once in `new`, and never checks them again.
It created handlers up to twice as fast as a dynamic rule and started transitions about twice as fast. A frame costs
about the same, because a running transition does not read the states.

In this test a VideState frame costs about 5 times a hand-written one at 1,000 components, and about 11 to 12 times at 5,000 and 10,000. Creating the components costs far more, because each handler validates its states and sets up its events. At 1,000 components, a frame costs about 0.9 ms, which is roughly 5% of a 60 fps frame, and the cost grows with the number of components that are animating at the same moment, not with the number that exist. Most interfaces animate far fewer than that at once.

## Compared with plain Vide sources

Many components only switch between looks, with no animation. `PlainSources.spec.luau` compares that case: a component with a number and a `UDim2` field, either as two plain Vide sources written from a table of values when the state changes, or as a handler whose `sources` are bound instead. Each field is bound to a Vide effect, as a property would be, so a change also pays for the update.

| Per component | Plain Vide sources | Static rule | Static rule, shared frozen states | Dynamic rule |
| --- | --- | --- | --- | --- |
| Create | 0.5–1.5 µs | 5–8 µs | 3.4–4.8 µs | 5–11 µs |
| Change the state, with the fields bound | 0.7–1.1 µs | 0.9–1.1 µs | 1.0–1.1 µs | 1.9–3.4 µs |
| Read a field | ≈0.07 µs | 0.13–0.21 µs | ≈0.11 µs | 0.22–0.25 µs |

- Changing the state of a handler of a static rule costs about the same as writing the sources by hand, and reading a field costs a fraction of a microsecond more.
- A dynamic rule checks the values of its sources on every change, which is the difference in its row.
- Creating a handler costs about 5 to 10 µs more than two sources, because it checks its states. 1,000 components take about 5 to 10 ms to create.
- Handlers of a static rule that share one frozen states table share one check, so each costs about 3 to 4 µs more than two sources. See [Sharing states between handlers](/guide/rules#sharing-states-between-handlers).

So a handler can stand in for a set of plain sources where the states are known, and it adds the checks, the events, and the transitions when you want them. Measure your own use, because a single run varies by about a quarter.

## When to use something else

So VideState is not a cheap way to animate. You trade that cost for the features above, and for not writing the code. If you animate thousands of values at once, or a value changes on every frame, use a plain Vide source or your own loop for those.

## Memory

The memory is read from Luau's heap after the collector has freed what was waiting, with `lest memory`. Roblox cannot
force a collection, so a reading can be off by a few percent, and the numbers below are the ones that repeated in
every run. They are what each thing keeps alive.

| What | Memory |
| --- | --- |
| A rule with 2 fields | ≈4.6 KB |
| A rule with 20 fields | ≈21.3 KB |
| A handler with 4 states of 2 fields, without the Vide sources of its states | ≈3.7 KB |
| The first `onChange` of a handler | ≈1.1 KB |
| The first `onEnter` of a handler | ≈0.9 KB |
| The first `onTransition` of a handler | ≈3.3 KB |
| The first `progress` of a handler | ≈3.6 KB |
| The first `animate` of a handler, with two sources | ≈4.0 KB |
| The first `onTransition` of a handler, with six `tweenOverrides` | ≈13.4 KB |
| A running transition with one `animate` connection, while it runs | ≈2.6 KB |

- A rule is shared by all of its handlers, so make one rule for many components. A handler is the expensive part.
- The first connection of a kind includes the feature it needs, such as the events or the transitions of the handler. A
  later connection of the same kind costs less, about 0.2 KB for an event and 1 to 2 KB for a transition.
- 1,000 handlers with one `animate` connection each hold ≈8 MB, and a transition running on all of them holds ≈2.6 MB
  more.
- A connection with six `tweenOverrides` holds eleven times what one without them does. That only matters with thousands of
  connections. The reading includes the tables that you pass in.

Measure your own use. The numbers depend on the device, the number of fields, and the work your callbacks do.
