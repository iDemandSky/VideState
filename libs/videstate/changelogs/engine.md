# Changelog

All notable changes to this package are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the package follows
[Semantic Versioning](https://semver.org/spec/v2.0.0.html). While the version is below 1.0.0, a minor
version can contain breaking changes.

This package has its own version, separate from `videstate`. The changelog of `videstate` is in the repository root.

## [0.3.0] - 2026-12-02

### Added

- `advanceClockUntilIdle(frameSeconds, maxSeconds)` steps the manual clock in frames until no transition, delay, or sequence hold is left, and returns the time it advanced. It raises an error after `maxSeconds` (60 by default), because a paused handler or a looping sequence never becomes idle.
- `handler(states, initialState)` makes a handler without a rule. Its states are tables of Vide sources, its fields come from the initial state, and the other states are compared with it once: a field that cannot tween, a field of another type, a missing field, or an extra field is listed in one warning, and the handler still works. A missing field uses the initial state's source. A state change does not check the values.
- The `HandlerStates<T, Names>` type, for annotating the states of a handler without a rule from its values, and `ValuesOfStates<States>`, the values it infers.
- `handler.follow(source, toState)` makes the state follow a Vide source. `toState` maps each value to a state name, and
  `nil` keeps the current state. The first value is applied at once, and later ones as transitions. It stops when the
  returned function is called, when the handler is destroyed, or when the Vide scope it was called in is cleaned up.
- `staticHandler(states, initialState)` makes a handler without a rule whose states hold plain values. The values are copied and frozen once, its `sources` raise an error when written to, and the states are compared with the initial state once, with one warning, as for `handler`. Handlers made from one states table that is frozen all the way down share the check, the warning, and the values. The `StaticHandlerStates<T, Names>` and `StaticValuesOfStates<States>` types.

### Changed

- A handler made inside a Vide scope, such as a component, a `Vide.root`, or an effect, is destroyed when that scope is
  cleaned up, so forgetting `destroy` no longer leaves its listeners and transitions running. A handler that must outlive
  the scope it was made in has to be made outside any scope.
- After the first frame of a transition, `animate` writes only the fields that move, and a single moving field without a `Vide.batch`. A frame of 1,000 handlers where one of four fields moves went from about 0.7 ms to 0.48 ms.
- Requires `videstate/schemas` 0.3.0, so the schemas that `schemas.extend` merges from two schemas are accepted.

### Fixed

- `setState` called inside a Vide effect no longer subscribes the effect to the handler's state. Before, every later
  change of state, from anywhere, ran the effect again, and its own write ran it a second time. `everyHandler.setState`
  inside an effect no longer subscribes it to every handler.
- A delay that ended partway through a frame dropped the rest of that frame, so the first frame after a `delay` or a `stagger` always started at the beginning of the tween, and staggered handlers drifted apart by up to a frame each. The first frame now plays the time past the delay.
- `setState` to the active state no longer checks the values of that state, so the call costs nothing for a dynamic rule.

## [0.2.0] - 2026-12-01

### Changed

- The package ships its `LICENSE` file.
- `rules.dynamic` and `rules.static` take a rule schema made with `videstate/schemas`' `schemas.new` instead of a plain table
  of fields. `rules.extendDynamic` and `rules.extendStatic` take one for the extra fields and merge with `schemas.extend`. A plain table of
  extra fields raises an error. It needs
  `videstate/schemas` 0.2.0.
- `rule.new` fills in a field that a state leaves out when its schema has a default. The handler has one source for each
  such field, shared by every state that leaves it out, and exposes it as `handler.defaults`. It needs `videstate/schemas`
  0.2.0.
- `animate` and `progress` read each frame from the tween directly and no longer build a table per frame. A frame of
  many `animate` connections costs about 20 to 30% less. `onTransition` callbacks still receive a frozen table. It
  needs `videstate/core` 0.2.0.
- The shared loop steps every transition inside one protected call per frame instead of one per transition. A callback
  that raises an error still stops only its own connection.
- The shared loop keeps its list of transitions in place instead of building a new list every frame, which helps most
  with thousands of transitions running at once.
- A connection whose easing, duration, and speed are plain values reads them once per transition instead of on every
  frame, which makes a frame about 10% cheaper.
- `setState` no longer copies state values that are already frozen.
- A handler makes its features (events, pause, transitions, sequences) the first time one is used, and its functions the
  first time they are read, from one record per handler. A handler with 4 states of 2 fields holds 5.7 to 6.5 KB instead
  of about 21.4 KB, and `rule.new` takes about 15 µs instead of 35 to 45 µs.
- `setState` reads the values of the state it leaves only when an `onChange` listener or a transition connection
  receives them. With nothing connected it takes about 2.3 µs instead of 18 to 26 µs.
- Checking the states no longer runs inside a Vide root, because `videstate/schemas` reads a source without an effect.
  It needs `videstate/schemas` 0.2.0.
- A dynamic rule without defaults no longer copies every state to fill them.
- `animate` writes its sources from the tween's positions directly, and a run reads its speed inline, so a frame of
  1,000 handlers with one `animate` each costs about 10% less.
- Starting a transition makes far less garbage: a run is one record that the shared loop steps with shared functions,
  and what is the same for every run of a connection is kept on the connection. A running transition holds about 2.6 KB
  instead of 4.3 KB.
- A static rule keeps the tween plan of each pair of its states, so building a transition between them takes about a
  quarter of the time. It needs `videstate/core` 0.2.0.
- `setState` reads the state it leaves without checking it again, and a dynamic rule checks the state it enters field
  by field. A state with a source the rule has no field for is still checked as a whole, so every error is the same.
- A static rule checks a states table that is frozen all the way down once, and the handlers made from that table share
  the check and the copy of the values, so creating each one takes about half as long. A table that is not frozen is
  checked for every handler, as before.
- The engine no longer depends on `typed/core` and `typed/engine`. It reads the schema types from `videstate/schemas`
  and calls each schema's check directly, so a state change of a dynamic rule allocates only the table of values. It
  needs `videstate/schemas` 0.2.0.
- `everyHandler` and `debug` read a handler through shared functions instead of keeping three functions per handler.
- `advanceClock` raises an error when it is called from inside a transition callback, because the loop compacts its
  list in place and a nested step would corrupt the running frame. A cleanup that raises an error after a failing
  callback is now reported instead of ending the frame.

### Added

- `rules.static(schema, metadata)` makes a rule whose handlers take plain values in their states. `new(states,
  initialState)` checks them once and freezes them, a state change does not check them again, and the handler's sources
  cannot be written to. Creating a handler is about twice as fast as with a dynamic rule. Both kinds of rule have
  `isStatic()`.
- `rules.extendStatic(base, extraSchema, metadata)` extends a static rule. `rules.extendDynamic` raises an error for a
  static base, and `rules.extendStatic` for a dynamic one.
- `rules`, one namespace with every function that makes or extends a rule: `dynamic` (the new name of `rule`),
  `static`, `extendDynamic` (the new name of `extend`), and `extendStatic`.
- The types `DynamicStates<R>` and `StaticStates<R>`: the states that `new` of a rule takes, with a field that has a
  default optional. Annotate a table of states with one to have the analyzer check it, because Luau's new solver does
  not check a table written straight into `new`. `new` of both rules takes the same type. A second type argument,
  `Names`, takes the state names as a string literal or a union of them, and makes each of those states required, so a
  missing or misspelt state is reported. It defaults to `string`, which accepts any names.

### Removed

- `rule`, the old name of `rules.dynamic`. Use `rules.dynamic(schemas.new(fields), metadata)`.
- `extend`, the old name of `rules.extendDynamic`.

### Fixed

- The three type errors that the analyzer reported in `Handler/StateSet.luau`.
- An error for a mistake in a call points at the line that made the call. Errors from `new` of a dynamic rule, from
  `setState` with a bad or unknown state name, from a duplicate rule name, and from `everyHandler.setState` pointed at a
  line inside VideState. The messages are the same.
- A transition takes its own duration when the frames are slow. The shared loop read the time of a frame from
  `task.wait`, which leaves out the time the loop spent stepping, so with thousands of transitions, or with slow
  callbacks, every transition ran slower than real time. It now reads the clock from one step to the next.

## [0.1.0] - 2026-11-29

### Added

- The state engine of VideState, split out of `videstate` 0.7.0: `rule`, `extend`, handlers and their transitions,
  `everyHandler`, `info`, `debug`, `setReducedMotion`, and the testing clock.
- It builds on `videstate/core` and `videstate/schemas`, and does not return their builders.
