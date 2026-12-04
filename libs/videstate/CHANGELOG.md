# Changelog

All notable changes to VideState are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project follows
[Semantic Versioning](https://semver.org/spec/v2.0.0.html). While the version is below 1.0.0, a minor
version can contain breaking changes.

## [0.9.1] - 2026-12-04

### Added

- VideState is also published on Wally and pesde, as `idemandsky/videstate` on both.

### Changed

- VideState is one package again. `videstate/core`, `videstate/schemas`, and `videstate/engine` are now part of `idemandsky/videstate`, which depends only on Vide. The API and the `require` are the same. The three packages get no more releases, so install `idemandsky/videstate` in place of one of them. Their changelogs up to this release are in [`changelogs/`](https://github.com/iDemandSky/VideState/tree/main/libs/videstate/changelogs).

## [0.9.0] - 2026-12-02

### Added

- `VideState.advanceClockUntilIdle(frameSeconds, maxSeconds)` steps the manual clock in frames until every handler is idle, so a test can run every transition, delay, and sequence to its end without counting the time. It returns the time it advanced, and raises an error after `maxSeconds` (60 by default), because a paused handler or a looping sequence never becomes idle.
- `VideState.handler(states, initialState)` makes a handler without a rule, for a component whose values do not need a schema. It takes the same states as a dynamic rule, a table of Vide sources per state, and has every handler function. Nothing checks the values, but when the handler is created, one warning lists every field that cannot tween, that holds another type in another state, or that a state leaves out or adds. A state that leaves a field out uses the initial state's source.
- The analyzer infers the type of each field of a handler without a rule from its sources, and `VideState.HandlerStates<T, Names>` types the table of states from a record of values, such as `{ transparency: number }`, so a source of the wrong type or a missing state is reported.
- `handler.follow(source, toState)` makes the state follow a Vide source. `toState` maps each value to a state name, and
  `nil` keeps the current state. The first value is applied at once, and later ones as transitions. It stops when the
  returned function is called, when the handler is destroyed, or when the Vide scope it was called in is cleaned up.
- `VideState.staticHandler(states, initialState)` makes a handler without a rule whose states hold plain values, for a component whose looks never change while it exists. It is to `VideState.handler` what a static rule is to a dynamic one: the values are frozen once, `handler.sources` raise an error when written to, and one warning lists the fields that do not match. `VideState.StaticHandlerStates<T, Names>` types the table from a record of values.

### Changed

- A handler made inside a Vide scope, such as a component, a `Vide.root`, or an effect, is destroyed when that scope is
  cleaned up, so forgetting `destroy` no longer leaves its listeners and transitions running. A handler that must outlive
  the scope it was made in has to be made outside any scope.
- After the first frame of a transition, `animate` writes only the fields that move, and a single moving field without a `Vide.batch`. A frame of 1,000 handlers where one of four fields moves went from about 0.7 ms to 0.48 ms.
- `VideState.schemas.extend(base, fields)` also takes another schema made with `schemas.new` as `fields`, and merges the two schemas. Each field keeps its default, and a field that both have raises an error.

### Fixed

- `setState` called inside a Vide effect no longer subscribes the effect to the handler's state. Before, every later
  change of state, from anywhere, ran the effect again, and its own write ran it a second time. `everyHandler.setState`
  inside an effect no longer subscribes it to every handler.
- A delay that ended partway through a frame dropped the rest of that frame, so the first frame after a `delay` or a `stagger` always started at the beginning of the tween, and staggered handlers drifted apart by up to a frame each. The first frame now plays the time past the delay.
- `setState` to the active state no longer checks the values of that state, so the call costs nothing for a dynamic rule.

## [0.8.0] - 2026-12-01

### Added

- `VideState.schemas.withDefault(schema, defaultValue)` gives a field a default value. A state that leaves the field out gets a
  new Vide source that holds the default, so the field is never `nil`. The default is checked against the schema when
  `withDefault` is called. A table default is copied and frozen.
- `handler.defaults` has the one Vide source that holds the default of each defaulted field that a state leaves out. Every
  such state uses it, so a write changes the default for all of them. Each handler has its own.
- The type `VideState.DefaultSources<T>`.
- `VideState.schemas.new(fields)` makes a rule schema: the named fields of a rule, checked once and frozen. One schema can
  make several rules, dynamic and static.
- `VideState.schemas.extend(base, fields)` makes a new schema with the fields of `base` and new ones. A field defined twice
  raises an error.
- `VideState.schemas.withDefaults(schema, defaults)` makes a new schema where several fields have a default, by field name.
- The type `VideState.RuleSchema<Fields>`.
- `VideState.rules.static(schema, metadata)` makes a rule whose handlers take plain values in their states instead of
  Vide sources. `new(states, initialState)` checks them once and they never change, so creating a handler is about twice
  as fast and changing its state about 2.5 times as fast as with a dynamic rule. The handler's sources cannot be written
  to. `rule.isStatic()` tells the two kinds apart.
- `VideState.rules.extendStatic(base, extraSchema, metadata)` extends a static rule, as `rules.extendDynamic` does a
  dynamic one.
- The type `VideState.DefaultSources<T>`.
- `VideState.rules`, one namespace with every function that makes or extends a rule: `dynamic`, `static`,
  `extendDynamic`, and `extendStatic`.
- `VideState.rules.dynamic(schema, metadata)`, the new name of `VideState.rule`, so it can be told apart from
  `rules.static`. It takes a rule schema made with `schemas.new` instead of a plain table of fields.
- `VideState.rules.extendDynamic(base, extraSchema, metadata)`, the new name of `VideState.extend`.
- The types `VideState.DynamicStates<R, Names>` and `VideState.StaticStates<R, Names>`, to annotate a table of states so
  the analyzer checks it. A field with a default is optional in them. `Names` takes the state names, such as
  `"Idle" | "Hover"`, and makes each of those states required, so a missing or misspelt state is reported. It defaults
  to `string`, which accepts any names.
- `VideState.schemas`, one namespace with every schema builder and the functions that make a rule schema (`new`,
  `extend`, `withDefaults`).

### Changed

- `VideState.rules.extendDynamic` (formerly `VideState.extend`) takes its extra fields as a rule schema made with `schemas.new`, and merges them with
  `schemas.extend`.
- The errors of `record` start with `record`, such as `record expects a schema for field "alpha"`.
- `rule.new` fills in a field that a state leaves out when its schema has a default, with the handler's shared source.
  A field with no default is still required in every state.
- `animate` and `progress` no longer build a table on every frame, so a frame of many `animate` connections costs
  about 20 to 30% less.
- Handlers that transition together with the same easing work out that easing once per frame instead of once per
  handler.
- A connection whose tween settings are plain values, not Vide sources, reads them once per transition instead of on
  every frame.
- `VideState.advanceClock` raises an error when it is called from inside a transition callback.
- Starting a transition makes far less garbage, and a running transition holds about 2.6 KB instead of 4.3 KB.
- A frame of 1,000 handlers with one `animate` each costs about 10% less.
- `setState` checks only the state it changes to. The state it leaves was checked when it was entered, and is not
  checked again.
- A static rule checks a states table that is frozen all the way down once, and the handlers made from it share that
  check, so creating each one takes about half as long.
- VideState checks values with its own schema core instead of Typed, which is no longer a dependency. Every error
  message is the same, and changing the state of a handler of a dynamic rule is about 3 to 5 times as fast.
- Handlers are faster and lighter. A handler makes its features the first time one is used, so one with 4 states of 2
  fields holds 5.7 to 6.5 KB instead of about 21.4 KB. `setState` with nothing connected takes about 2.3 µs instead of 18
  to 26 µs, and `rule.new` about 15 µs instead of 35 to 45 µs. The first connection of a kind on a handler costs a little
  more, because it makes that feature.
- `setState` reads the values of the state it leaves only when an `onChange` listener or a transition connection
  receives them, so a bad value there raises no error when nothing listens.
- A schema checks a Vide source by reading its current value once, without a Vide effect, and no longer checks later
  writes when `parse` is called inside a root.

### Removed

- **Breaking:** the schema builders at the top level of `VideState`: `boolean`, `enum`, `float`, `integer`,
  `optional`, `union`, `string`, `table`, `record`, `color3`, `numberRange`, `numberSequence`, `colorSequence`,
  `udim`, `udim2`, and `vector2`. They are in `VideState.schemas` now, with the same arguments, so `VideState.float()`
  becomes `VideState.schemas.float()`. See "Migrating to 0.8.0" on the migration page.
- **Breaking:** `VideState.rule`. Use `VideState.rules.dynamic(VideState.schemas.new(fields), metadata)`, which takes a
  rule schema instead of a plain table of fields. See "Migrating to 0.8.0" on the migration page.
- **Breaking:** `VideState.extend`. Use `VideState.rules.extendDynamic`, with the same arguments.
- **Breaking:** a plain table of extra fields in `VideState.extend`. Wrap the fields with `VideState.schemas.new`.
  `rules.extendDynamic` and `rules.extendStatic` raise an error for a plain table.

### Fixed

- An error for a mistake in a call points at the line that made the call, so the output shows where to fix it. Errors
  from `new` of a dynamic rule, from `setState` with a bad or unknown state name, from a duplicate rule name, and from
  the schema builders pointed at a line inside VideState. The messages are the same.
- A transition takes its own duration when the frames are slow. With thousands of transitions running, or with slow
  `onTransition` callbacks, every transition ran slower than real time: a 0.4 second transition whose callback took 25 ms
  a frame lasted over 2 seconds. It now lasts 0.4 seconds.

## [0.7.0] - 2026-11-29

### Added

- `VideState.bounce(options)` makes a bouncing-ball easing with settings. `height` is how far the first bounce rises back
  toward the start, `bounces` is how many there are, and `loss` is how much height each bounce loses. It moves like a
  falling ball, so lower bounces are also shorter, it never passes the target, and it ends on the duration. Unlike the
  built-in `bounceOut`, you choose the look.
- `easing.lerp(from, to, alpha)` on every custom easing (`bezier`, `spring`, `bounce`, `easing`) returns the value between
  two values for an alpha, shaped by the curve. `from`, `to`, and `alpha` can be Vide sources, so the result follows them
  inside a `derive`. It works with every value a transition can tween.

### Changed

- VideState is now made of three packages, `videstate/core`, `videstate/schemas`, and `videstate/engine`, each with its own
  version and changelog. `videstate` returns the API of all three, so `require("@VideState")` works as before.
- `VideState.tweenSettings` is now `VideState.tween`. It works the same way.

### Removed

- `VideState.mergeTweenSettings`. Write the merged settings as a new `tween` call. See the migration page `to-0-7-0`.

## [0.6.0] - 2026-11-28

### Added

- `VideState.tweenSettings(settings)` checks a table of tween settings and returns a frozen copy, so a game can keep its
  presets as data and have a bad one fail where it is written. It runs the same checks as `tweenDefault`, and the result
  works anywhere `tweenDefault` does.
- `VideState.mergeTweenSettings(base, changes)` builds a variant of a preset: the settings of `base` with those of
  `changes` on top, checked and frozen.
- `VideState.debug.setFallbackWarnings(enabled)` and `isFallbackWarnings()` turn on a warning, off by default, for a
  tween setting source that returns an invalid value. Each stretch of invalid values warns once per source.
- `serve.sh` and `sourcemap.sh` for macOS and Linux, and `sourcemap.cmd` for Windows. These are development scripts and
  are not part of the package.

### Changed

- The tools are Rojo 7.7.0 again instead of Argon. This only affects development.

## [0.5.1] - 2026-11-28

### Changed

- The README says that a `union` field tweens only between two values of the same animatable type, and switches at the
  start when the types differ, such as a number and the string `"Auto"`. The behavior is the same as in 0.5.0.
- The frame loop reads `math.lerp`, `math.sin`, `math.cos`, and `table.insert` once, instead of on every call. The
  difference is too small to measure.

## [0.5.0] - 2026-11-28

### Added

- `handler.playSequence(steps, options)` changes the state step by step, waiting for each transition and an optional
  `hold`. `loop` is `true` or a number of rounds, `onLoop(round)` runs at the end of every round, and the call returns a
  source for the round being played and a function to stop it. `onTransition` callbacks receive the round as a fifth
  argument, which is `0` outside a sequence. Anything else that changes the state stops the sequence.
- `VideState.setManualClock(enabled)`, `VideState.isManualClock()`, and `VideState.advanceClock(seconds)` step every
  transition by hand, so a test checks the values at exact times.
- `VideState.extend(base, extraFields, metadata)` makes a new rule from a base rule, with its fields, state names,
  transitions, and tags, and the ones you add. The base rule does not change.
- `setState(name, { delay = seconds })` delays the first frame of one state change, and `everyHandler.setState(name,
  { stagger = seconds })` starts the handlers one after another, in the order they were created, for list items that
  appear in turn.
- `allowedTransitions` in the rule metadata limits which states a state can change to, so `setState` raises one clear
  error for a change that is not allowed. `everyHandler.setState` checks it for every handler first.
- `handler.progress(options)` returns a Vide source for the alpha of a transition, so a progress bar or a ring can bind
  to it directly. It takes the same options as `onTransition`.
- `VideState.bezier(x1, y1, x2, y2)` and `VideState.easing(fn)` make an easing of your own for `easing`, such as a curve
  copied from a design tool. `VideState.spring(options)` makes a spring-shaped curve. `height`, `bounces`, and `loss` set the bounces, `anticipation`
  adds a dip backwards before it moves, and `arrive`, `settle`, and `tightening` set when the bounces happen. It is a
  curve over the duration, not a physics spring: it takes no speed from an earlier transition. The `Easing` and
  `CustomEasing` types are exported.
- `VideState.setReducedMotion(enabled)` and `VideState.isReducedMotion()`. While it is on, every `setState` is instant,
  for players who turn animations off.
- `VideState.union(first, second)` accepts a value that either schema accepts, such as a number or the string `"Auto"`.
  More than two schemas are written by nesting. A union field tweens only between two values of the same type, and
  otherwise switches at the start like a string.

## [0.4.0] - 2026-11-26

### Changed

- VideState tweens values itself, and Ripple is no longer a dependency, so installing the package pulls one package
  fewer. The values are the same as before, and each connection costs about 20 to 30% less time every frame. The tween
  settings and the options did not change.
- A handler takes no options. `rule.new(states, initialState)` is all it needs, and `HandlerOptions` is removed. The tween settings are passed to `onTransition` and `animate` instead, inside `tweenDefault`: `handler.onTransition(callback, { tweenDefault = { duration = 0.2 } })`. A setting that is left out takes the built-in default. Breaking: a third argument to `new` raises an error, and a setting at the top level of the options raises an error that points to `tweenDefault`.

### Added

- `tweenOverrides` in the options of `onTransition` and `animate`, which sets other tween settings for particular state changes. An entry has `from` and `to`, arrays of state names where a side that is left out means every state, and a `tween` with the settings to use. A state change that no entry matches uses `tweenDefault`. At most one entry may match a state change, so the order does not matter, and any problem raises one error that lists them all when the connection is made. The `TweenOverride` type.
- The schemas `numberRange`, `numberSequence`, and `colorSequence`. A transition tweens a `NumberRange` by its minimum and maximum, and keeps the minimum at or below the maximum. It tweens a `NumberSequence` or a `ColorSequence` keypoint by keypoint when both values have the same number of keypoints, and switches at the start when they differ.
- `handler.animate`, which returns a Vide source for every field that follows a transition, so a property can be bound to the animated value directly. It is `onTransition` in the form Vide expects, with the same options, and returns the sources and a disconnect function.
- `rule.getTags`, `rule.hasTag`, `rule.addTags`, and `rule.removeTags`, which read a rule's tags, check one, and add or remove tags after it was created. `addTags` and `removeTags` take any number of tags and return whether the rule's tags changed. `info` and the `everyHandler` filters see the change at once.

## [0.3.0] - 2026-11-25

### Changed

- `handler.fastForward` is now `handler.scaleSpeed`, and `FastForwardOptions` is now `ScaleSpeedOptions`. The name is neutral because a `speed` below `1` slows the running transition down. Breaking: rename the calls.

### Added

- `VideState.everyHandler` with `scaleSpeed`, `pause`, `resume`, `finish`, `setState`, and `destroy`, which act on every handler at once, and `count`, `isAnyRunning`, and `isAnyPaused`, which read them. The filters `withTags`, `withRule`, and `withStates`, and their exclusions `withoutTags`, `withoutRule`, and `withoutStates`, narrow the scope and can be chained. A filter that cannot match any handler together with the earlier ones raises one error that lists every conflict. `setState` raises one error that lists every handler without the state, and changes none. The `EveryHandlerGroup` type. `scaleSpeed` takes the same options as the handler's, so `once = true` scales only the transitions that are running now. Without `once` the scale also applies to later transitions and to handlers created later.
- A `once` option for `handler.scaleSpeed`. It defaults to `false`, so the scale stays for every following transition. With `once = true` the scale applies only to the running transition. Breaking: `fastForward` applied only to the running transition, so pass `once = true` to keep that.

## [0.2.1] - 2026-11-24

### Changed

- The README lists the features and has a quick start, so the Ember page is detailed.

## [0.2.0] - 2026-11-24

### Added

- `handler.pause()` and `handler.resume()` pause and continue every transition of a handler.
- `handler.onPause(callback)` and `handler.onResume(callback)` report those events and pass the `os.clock()` time at which the most recent transition started.
- The `OnPauseCallback` and `OnResumeCallback` types.
- `handler.fastForward({ speed })` plays the running transition faster, and `handler.finish()` ends every running transition at once with its last frame.
- `handler.onFinish(callback)` runs once when a transition has finished, and passes the `os.clock()` time at which it started.
- The `OnFinishCallback` and `FastForwardOptions` types.
- `handler.setState(name, { instant = true })` changes the state without an animation. The `SetStateOptions` type.
- `handler.onEnter(state, callback)` and `handler.onExit(state, callback)` run when the handler enters or leaves one state. The `OnEnterCallback` and `OnExitCallback` types.
- `handler.waitForFinish()` yields until the handler has no running transition.
- `handler.destroy()` stops every transition and removes every listener. `setState` raises an error afterwards.
- A `delay` transition option makes a connection wait before its tween starts, for staggered animations.
- `VideState.debug` with `track`, `snapshot`, `list`, and `view`: an opt-in list of handlers with their state and transitions, and a Vide component that shows it. The `DebugSnapshot` type.

### Fixed

- A transition that is interrupted by another `setState` now continues from the value it had reached. Before, the new transition started from the previous state's values, so `current` jumped.

### Changed

- `handler.onTransition(callback, options)` takes optional `TransitionOptions`, so each connection can have its own easing, duration, and speed. Settings it leaves out are inherited from the handler's `onTransition` option. Every connection now tweens on its own instead of sharing one tween per handler.
- Every running transition is stepped by one shared loop instead of one loop per connection. In a Studio benchmark with 10,000 handlers, the average frame went from about 64 ms to about 55 ms. A callback that raises an error now stops only its own connection, and `onTransition` callbacks must not yield.
- The README and the docs now say VideState has only been benchmarked in Roblox Studio.

## [0.1.2] - 2026-11-24

### Changed

- Added a warning to the README that VideState has not been benchmarked or tested in production.

## [0.1.1] - 2026-11-24

### Changed

- Rewrote the README as an introduction for users, with the documentation link, install command, and a quick start. Development notes moved to `CONTRIBUTING.md`, which is not published.

## [0.1.0] - 2026-11-24

### Added

- Initial release.
- Rules with `VideState.rule`, which describe the properties and states of a UI component.
- Handlers created with `new`, which are the instances of a component. They provide `sources`, `currentState`, `setState`, `onChange`, and `onTransition`.
- `onTransition` tweens animatable fields with Ripple and passes the eased `current` value and `alpha` to listeners. Easing, duration, and speed are set per handler and can be Vide sources.
- Schema builders: `boolean`, `integer`, `float`, `string`, `enum`, `optional`, `table`, `record`, `color3`, `udim`, `udim2`, and `vector2`.
- `VideState.Infer` and `VideState.InferRule` to read the Luau type of a schema or a rule.
- `VideState.info` for debugging: `get`, `getAllRulesWithTags`, `getAllTags`, and `ruleHasTag`.

### Known limitations

- `onTransition` cannot transition strings. A `string` field switches to its next value at the start of the transition, as do booleans, enums, and any other value that is not animatable. Support for transitioning strings is planned for a later release.
