# Changelog

All notable changes to this package are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the package follows
[Semantic Versioning](https://semver.org/spec/v2.0.0.html). While the version is below 1.0.0, a minor
version can contain breaking changes.

This package has its own version, separate from `videstate`. The changelog of `videstate` is in the repository root.

## [0.2.0] - Unreleased

### Changed

- `dynamicRule` and `staticRule` take a rule schema made with `videstate/schemas`' `schemas.new` instead of a plain table
  of fields. `extend` and `extendStatic` take one for the extra fields and merge with `schemas.extend`. A plain table of
  extra fields still works and warns once per session, and the deprecated `rule` still takes a plain table. It needs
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
- `advanceClock` raises an error when it is called from inside a transition callback, because the loop compacts its
  list in place and a nested step would corrupt the running frame. A cleanup that raises an error after a failing
  callback is now reported instead of ending the frame.

### Added

- `staticRule(schema, metadata)` makes a rule whose handlers take plain values in their states. `new(states,
  initialState)` checks them once and freezes them, a state change does not check them again, and the handler's sources
  cannot be written to. Creating a handler is about twice as fast as with a dynamic rule. Both kinds of rule have
  `isStatic()`.
- `extendStatic(base, extraSchema, metadata)` extends a static rule. `extend` raises an error for a static base, and
  `extendStatic` for a dynamic one.
- `dynamicRule`, the new name of `rule`.
- The types `DynamicStates<R>` and `StaticStates<R>`: the states that `new` of a rule takes, with a field that has a
  default optional. Annotate a table of states with one to have the analyzer check it, because Luau's new solver does
  not check a table written straight into `new`. `new` of both rules takes the same type.

### Deprecated

- `rule`. Use `dynamicRule(schemas.new(fields), metadata)`. `rule` still takes a plain table, warns once per session, and will be removed in a later
  release.

## [0.1.0] - 2026-11-29

### Added

- The state engine of VideState, split out of `videstate` 0.7.0: `rule`, `extend`, handlers and their transitions,
  `everyHandler`, `info`, `debug`, `setReducedMotion`, and the testing clock.
- It builds on `videstate/core` and `videstate/schemas`, and does not return their builders.
