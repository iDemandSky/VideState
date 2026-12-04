# Design decisions

Settled decisions and why they were made. Do not reopen one unless the user brings it up. Add a line here when the
user settles a new one.

## Packages

- **VideState is one package again from 0.10.0: `core`, `schemas`, and `engine` are folders in `libs/videstate/src/`.** The user decided on 2026-12-04, because nobody needs the parts on their own, and one package has one version to release, no version of `schemas` to keep in step, and no `videstate/*` scope, which Wally does not accept from this account. The three changelogs stay in `libs/videstate/changelogs/`, and the changelog groups entries by part where it helps. The published inner packages stay installable, because `videstate` 0.7.0 to 0.9.0 depend on them: deprecate them, never yank them. This replaces the split below.
- **(Replaced in 0.10.0.) `videstate` was split into `videstate/core`, `videstate/schemas`, and `videstate/engine`, each in `libs/`, with
  its own version and its own `CHANGELOG.md`.** The user wants to tell the changelogs apart. The three start at 0.1.0.
  Core has the easings and tween settings (`tween`, no merge), schemas has the data type schemas, and the engine has
  `rule`, handlers, transitions, `everyHandler`, `info`, `debug`, the clock, and reduced motion. The engine requires the
  other two, and the umbrella `videstate` keeps its own version and the changelog in the root. `src/` stays until the
  umbrella replaces it.

## Transitions

- **Each `onTransition` connection has its own tween.** The settings go in the connection's `tweenDefault`, and a handler
  takes no options. 0.2.0 had handler options as the defaults, and 0.4.0 removed them. The user wanted different settings
  per animated component, and found defaults on the handler confusing and extra lines to write.
- **An interrupted transition continues from its current value.** When `setState` runs before a transition ends, the new
  tween starts from the last value that connection sent, not from the previous state's values. It builds a new tween
  from that value instead of retargeting the old tweens, because the animatable fields can differ between
  transitions. The callback's `from` is still the previous state's values.
- **`pause` acts on the whole handler.** `setState` while paused sends the first frame and holds it until `resume`. A
  connection's own `speed` source of `0` pauses only that connection and does not fire `onPause`.
- **`resume` and `onResume` exist** because a `pause` with no way back would leave transitions stuck.
- **The events pass `startedAt`,** the `os.clock()` time the most recent transition started. Before any transition, it
  is the time of the call.
- **Tween settings are chosen per state pair, and a handler takes no options (built in 0.4.0).** `rule.new(states,
  initialState)` has no third argument. The tween options go to `onTransition` and `animate`: `tweenDefault = {
  duration, easing, speed, delay }`, and `tweenOverrides`, an array of entries `{ from = { names }, to = { names },
  tween = { ... } }`. A side that is left out means every state. Any overlap between entries raises one batched error
  when the call is made, so the array order never matters. The order for a setting is the matching entry, then
  `tweenDefault`, then the built-in default (0.25 s, linear). The speed is `(duration / localSpeed) / globalSpeed`, as
  now. A third argument to `new` raises an error that says where the settings moved. The user chose it over handler
  defaults because it is simpler to read and cheaper. A sketch is in the artifact the user was shown.
- **No per-field tween settings.** A source cannot be tweened on its own, and one `alpha` would have no meaning with
  several durations. A different tween for one field is another `animate` call.
- **`scaleSpeed` keeps its scale for every following transition by default.** `once = true` limits it to the running transition, and the next `setState` resets it. The kept scale is a separate base scale that multiplies with the once scale. The user chose `once` as the option name and `false` as its default. It multiplies each
  connection's own speed. It was called `fastForward` in 0.2.0 and renamed because a scale below 1 slows it down. It is not called `snapTransition`, because "snap" suggests an instant jump.
- **`finish` is the instant jump.** It sends the last frame before it returns, and works while paused.
- **`onFinish` fires once per transition,** when the last connection ends and at least one reached its end. A
  transition that a newer `setState` replaces never finishes.
- **`handler.animate` returns the animatable sources of a transition.** An earlier decision dropped derived sources because `onTransition` already covers it. The user reopened it: `animate` is `onTransition` in the form Vide expects, a source for every field instead of a callback, so a property binds to it directly. It is a thin layer over one `onTransition` connection, so it takes the same options and has no tween code of its own. It returns `(sources, disconnect)`, and the sources are independent of `handler.sources`.
- **`setState` takes `{ instant = true }`,** which runs the transition with a duration of 0: one frame with the next
  values and an alpha of 1, and `onFinish` still runs.
- **`onExit` runs first, then `onEnter`, `onChange`, and the transition.** The callbacks receive the other state's name.
  They do not run for the initial state or for a `setState` to the active state.
- **`waitForFinish` waits until the handler is idle,** not for one transition: a replaced transition keeps the wait
  going until the newer one ends.
- **`destroy` stops transitions silently** (no last frame, no `onFinish`), removes every listener, releases waiting
  threads, and makes `setState` raise an error. The other functions do nothing afterwards.
- **VideState tweens values itself, and Ripple is no longer a dependency.** The user asked for it after a measurement
  showed that Ripple's tween was about 45% of the time of one connection's step. The shared frame step blends every
  field and the alpha with one eased progress, picks each field's blend once when the tween is made, and has no
  signals. It is 20 to 30% faster per connection, with the same values: parity tests against Ripple passed for all
  19 easings and the value types before Ripple was removed. The easing curves and the Oklab conversion in
  `Transition/Tween/` carry the notices of Ripple (MIT) and Oklab (MIT). The user dropped the spring option, which
  would have used Ripple's springs.
- **The shared loop reads the time of a frame from the clock, from one step to the next (0.8.0).** It used `task.wait`'s return value, which leaves out the time the step itself took, so under load every transition ran slower than real time. The many-handlers benchmark had been failing its own check because of it, and `RealTime.spec.luau` now guards it.
- **One shared loop steps every transition,** measured with `lest bench` before and after. Each step runs in a
  `pcall`, so a failing callback stops only its own connection. Callbacks must not yield.

- **`handler.progress` returns one source for the alpha.** It is `onTransition` in the form Vide expects, like `animate`, so
  it takes the same options and has its own tween. The source starts at 1 (no transition running) and the alpha is not
  clamped, because an overshooting easing is part of the transition.
- **A custom easing is a table made by `VideState.bezier` or `VideState.easing`, never a bare function.** `easing`
  already accepts a Vide source, which is a function, so a function there would be ambiguous. The tables are frozen and
  kept in a weak set, so only checked ones are accepted. `bezier` follows CSS `cubic-bezier`, with `x1` and `x2` in 0 to
  1.
- **`VideState.spring(options)` is a spring-shaped easing, and the docs say it is not a real spring.** The user
  wanted a spring after hearing the limits, and then wanted the bounce height, the bounce count, the height lost per
  bounce, and later `arrive`, `settle`, `tightening`, and `anticipation`, all set separately while the curve still ends
  on the duration. The user ruled out stiffness, damping, and mass, because they would make the spring unpredictable. A damped oscillator cannot do that, because its decay ties the first peak to
  the later ones. So the curve is `1 - size(t) * (cos + k sin)`, where the cosine fits `bounces` bounces in the
  duration, and `size` is `exp(-L(t))` with `L` a monotone cubic through the decay at each peak. The first peak is
  solved by bisection to be exactly `height`, and each later bounce adds the decay of `-ln(1 - loss)`, so each keeps
  about `1 - loss` of the one before (within a few percent, and less exact at the last bounce). After the last bounce the
  decay rises by `END_TAPER` (6), so `size` reaches 0 at the end without cutting that bounce short, and the start slope
  is 0. The timing is a smooth monotone cubic for the phase of the cosine through the end of every quarter of a wobble:
  `arrive` is the first quarter, `settle` is the last two, the rest share the time with each bounce `1 - tightening`
  as long as the one before, and the phase at the end of the first quarter is solved so the curve crosses the target
  exactly at `arrive`. `anticipation` subtracts a `sin^2` bump over the first quarter, solved so the lowest point is
  exactly the depth, which leaves the first bounce untouched. Results are
  cached by height, bounces, and loss. Heights above 0.5 and more than 10 bounces are rejected. A real spring needs speed
  carried over an interrupted transition, which does not fit the shared alpha of a tween group, so it was not built.
  The docs keep a warning box.
- **`VideState.bounce(options)` is a ball-drop easing with `height`, `bounces`, and `loss`.** The user asked for bounce
  settings beside the spring's. It is built from parabolas (a drop of one time unit, and a bounce that rises `h` lasts
  `2 * sqrt(h)`), scaled to the duration, so it never passes 1 and lower bounces are shorter. It has no `arrive`,
  `settle`, `tightening`, or `anticipation`, because the physics already sets the timing. Use `spring` to pass the target.

- **A custom easing has `lerp(from, to, alpha)`, and there are no preset or merge functions for the easings.** The user
  first asked for `tweenSettings`-style presets for `bezier`, `spring`, and `bounce`, then dropped them, and asked for
  a way to get the value between two sources for an alpha, as a method on each easing. It reads a function argument
  as a Vide source, so inside a `derive` the result follows it, and it reuses `Interpolate`, so it handles the same
  values as a transition. A value that cannot be tweened takes `to` once the eased alpha leaves 0.

- **`setReducedMotion` makes every `setState` instant.** It is global, affects only state changes that start after it
  is called, and a connection cannot opt out.

- **`allowedTransitions` limits state changes per rule.** It maps a state to the only states it can change to, and a state
  that is not listed is free. A blocked `setState` raises an error and changes nothing. The rule checks the names against
  `allowedStateNames` when it is made, and each handler checks them against its own states. `everyHandler.setState`
  checks every handler first, like a missing state.

- **Stagger is an option of `everyHandler.setState`, built on a `delay` option of `setState`.** `setState(name, { delay })`
  adds to each connection's own delay, is scaled time, and an instant change ignores it. `stagger` gives each handler
  `stagger × its position` in the order the handlers were created, which the registry now keeps. A handler's own
  `setState` rejects `stagger`.

- **Rule inheritance is `VideState.rules.extendDynamic(base, extraFields, metadata)` (`VideState.extend` before 0.8.0), not a method on the rule.** A method would make
  the rule module call itself, and the analyzer then loses the type of every rule. The fields are merged with a type
  function, because Typed's inference does not accept an intersection. A field the base already has raises an error.
  State names and tags are joined, and the extension's transitions replace the base list for the same state. A rule
  keeps `_fields` and `_metadata` for it.

- **Tests step transitions with a manual clock.** `setManualClock(true)` stops the shared loop, and `advanceClock(seconds)`
  steps every job once with that delta, scaled like a real frame. The loop lives in `Transition/Loop.luau` so the clock
  can reach it. The clock is global, and turning it off hands running transitions back to real frames.

- **`playSequence` is built on `setState` and `waitForFinish`, with its own timer on the shared loop.** A step waits until the
  handler is idle, then holds in scaled time, so pause, `scaleSpeed`, and the manual clock apply to the hold. The sequence
  ends when the handler's generation moves past the one it made, so any outside `setState`, `destroy`, or a newer
  sequence stops it. The steps and the rule's `allowedTransitions` are checked before the first change. The option is
  `loop`, because `repeat` is a Luau keyword, and it is `true` or a number of rounds in total. `onLoop(round)` runs at
  the end of every round, the call returns `(Source<number>, Disconnect)` like `animate` and `progress`, and
  `onTransition` callbacks get the round as a fifth argument, read when the transition starts (0 outside a sequence). A looping sequence waits one frame between rounds, so instant steps
  cannot hold up the game.

## Following a source and scope cleanup

- **`handler.follow(source, toState?)` makes the state follow a Vide source (0.9.0).** It came from a review of 0.8.0, as the declarative form of an effect that calls `setState`. It runs a Vide effect in a root of its own, so it works outside a scope too, and stops when the returned function is called, on `destroy`, or with the Vide scope it was called in. `toState` is tracked, and `nil` keeps the current state. The listeners of the change run untracked. The first value is applied instantly, like an initial state, and a problem with it is raised at the call. A handler follows one source at a time, and a newer `follow` replaces the older one. A `setState` or `playSequence` from elsewhere is not blocked.
- **A handler made inside a Vide scope is destroyed with it (0.9.0).** It came from the same review: forgetting `destroy` in a component left its listeners running. Vide has no public way to ask for the current scope. `Utils/Scope.luau` first caught the error of `Vide.cleanup`, but every error costs about 2 µs in Roblox, so it now calls `Vide.untrack` with a probe: Vide calls the probe directly outside a scope and through `xpcall` inside one, and `debug.info(2, "f")` tells them apart in about 0.06 µs. The cleanup is still registered in a `pcall`, so a later Vide that changes `untrack` makes it slower, never an error, and `Follow.spec.luau` fails if the probe stops seeing scopes. The cleanup holds the handler's record, not the handler. It is a behavior change, so 0.9.0 has a migration section. There is no opt-out besides making the handler outside any scope.

## Frames of animate

- **After the first frame of a transition, `animate` writes only the fields that move (0.9.0).** The first frame of each tween group writes every field, so a field that switches or keeps its value is written once. One moving field is written without `Vide.batch`, because a batch only helps a binding that reads several changed fields. A frame of 1,000 handlers with one of four fields moving went from 679–787 µs to 480–484 µs. Both fields moving measured the same.
- **There is no batch for the whole frame.** When an effect raises an error inside `Vide.batch`, Vide clears its whole update queue, and the effects still queued stay unsubscribed from their sources for good. One batch per frame would let one broken binding stop the `animate` bindings of every other handler for good, while one batch per handler limits it to that handler. A batch for the frame would also make `onTransition` callbacks read stale `derive` values. Proposed on 2026-12-02 and dropped for these reasons.

## Lazy handlers

- **A handler makes its features the first time one is used (0.8.0).** People asked whether a handler can replace plain Vide sources, and most of a handler's cost was features it never used. The handler is a frozen table with `sources`, `defaults`, and its record under a private key, and a shared metatable makes each public function on its first read and keeps it in the record, so a function read twice is the same value. The record never holds the handler: `destroy` finds it through a weak map, and `everyHandler` and `debug` read the record through functions the handler module installs once.
- **`setState` reads the values of the state it leaves only when an `onChange` listener or a transition connection receives them,** and reads them late if an `onExit` or `onEnter` listener connects one during the change, so that listener still receives it.
- **A schema checks a Vide source by reading it once, untracked.** The old check made a Vide effect, which kept checking later writes inside a root. The project's schema rules already said future writes are not enforced, and the engine never kept the effect, so the user-facing promise is unchanged.

## Handler without a rule

- **`VideState.handler(states, initialState)` makes a handler without a rule (0.9.0).** The user accepted it on 2026-11-30 and asked for it on 2026-12-02, with a check that the values can tween and with types that tell the user what to pass. It takes the states of a dynamic rule (Vide sources), has every handler function, and has no `allowedTransitions` or tags. Its fields are those of the initial state.
- **It warns, never raises an error, for states that do not match.** When it is made, it reads every source once, untracked, and one warning lists each field that holds a type a transition can neither tween nor switch, holds another type in another state, cannot tween between two states (such as sequences with different keypoint counts), is missing from a state (that state uses the initial state's source), or is extra (ignored). Booleans, strings, enum items, and `nil` switch, as for a rule. A state change reads the sources unchecked. A broken table (not a table, a field that is not a source, fewer than two states, an unknown initial state) still raises an error.
- **The types infer the values from the sources, and `HandlerStates<T, Names>` types the table from the values.** `handler` is generic over the whole states table, and the `valuesOfStates` type function reads the return type of each source. A generic over one state (`{ [string]: S }`) inferred `unknown` for a literal, so it was dropped. The analyzer checks an annotated `HandlerStates` table for a wrong type and, with names, a missing state. The prototype was checked with the analyzer before the runtime was written.
- **Its handlers are labelled `VideState.handler`** in `everyHandler` errors and the debug tools, so `everyHandler.withRule("VideState.handler")` selects them.
- **`VideState.staticHandler(states, initialState)` is the static twin, with plain values (0.9.0).** The user chose the name on 2026-12-02 over a `handlers.dynamic`/`handlers.static` namespace. It is a separate function, like `rules.extendStatic`, so the analyzer keeps both types exact. It shares the warnings of `handler` (a missing field says "value" instead of "source"), copies and freezes the values, raises an error for a field that holds a function, and uses the frozen state set of a static rule (`StateSet.fromFrozenValues`), so its sources raise an error on a write and its tween plans are kept. A states table frozen all the way down shares one check, one warning, and one copy per initial state. `StaticValuesOfStates` widens a literal to `string` or `boolean`. Its handlers are labelled `VideState.staticHandler`.
## Tween settings helpers

- **`tweenSettings` and `mergeTweenSettings` check presets, and the result is a frozen plain table.** They run the same
  checks as `tweenDefault` and add no new state, so a plain table still works everywhere. A source is checked once,
  with its current value. `mergeTweenSettings` is a function, not a field of `tweenSettings`, because a function cannot
  carry fields. Overrides have no builder, because their state names can only be checked against a handler.
- **Fallback warnings are opt-in, in `debug`, and warn once per stretch of invalid values per source.** The fallback
  itself is unchanged, because an error inside the frame loop would stop the transition. `debug.setFallbackWarnings`
  is global.
- **`serve.sh` is back beside `serve.cmd`,** at the user's request, and tooling is Rojo again (Argon was used from 0.4.0).

## Static rules

- **`VideState.rules.static(schema, metadata)` (briefly `VideState.staticRule`) makes a rule whose handlers take plain values, checked once in `new` and
  frozen.** The user first asked for an `optimise` option on `animate` and `onTransition`, then for a rule metadata flag,
  then chose a separate function because the name explains itself. A first version kept the states in the rule's
  metadata, shared by every handler, which made creation about 3 times as fast. The user rejected it: rules exist to
  validate the values of each handler, and to be extended, so states in the rule made them pointless. The states are
  given to `new`, as for a dynamic rule, and creation is about twice as fast.
- **The handler reads its states through a state set** (`Handler/StateSet.luau`): `fromSources` for a dynamic rule and
  `fromValues` for a static rule, both built per handler. The handler code is shared.
- **A static handler's sources follow the active state and raise an error on a write.** `handler.defaults` is empty, and a
  defaulted field takes its plain default. Both kinds of rule have `isStatic()`.
- **A static rule is extended with `VideState.rules.extendStatic`, not `rules.extendDynamic`.** One `extend` that returned either kind made
  the analyzer type every result as `any`, including dynamic ones. The user chose a separate function. Both share
  `Rule/Merge.luau`, and each raises an error that names the other for the wrong kind of base.
- **A static rule shares the check of a states table that is frozen all the way down (0.8.0).** It keeps the state set in a weak table keyed by the states table, so every handler made from the same table shares one check and one copy of the values. A table that is not frozen at every level could change, so it is checked for each handler. No API was added: the docs tell users to freeze a shared table.
- **`setState` no longer copies values that are already frozen,** which is what lets a static rule skip the copy.

- **`VideState.rule` is renamed `dynamicRule` (0.8.0), and `rule` is removed in the same release.** The user wanted the
  name to say what it is next to `staticRule`. It was first kept as a deprecated alias that warned once, then dropped
  once moving the schema builders made 0.8.0 breaking anyway.

- **Every rule function is in `VideState.rules` (0.8.0): `dynamic`, `static`, `extendDynamic`, and `extendStatic`.** The
  user wanted them in one namespace, like `VideState.schemas`. Of the old top-level names, only `extend` was released (`dynamicRule`, `staticRule`, and `extendStatic` were new in
  0.8.0), and all were removed rather than deprecated, because 0.8.0 is breaking anyway. The extend functions stay two, because one `extend` for both kinds types every result as `any`. The engine
  exports the same `rules` table, and `videstate` writes out every field so the analyzer keeps the types.
- **This rework ships as 0.8.0, not 1.0.0.** The user agreed that 1.0.0 should wait until the API has gone a release or
  two without a breaking change and has been used in a real game. Put every breaking change in 0.8.0, so users migrate
  once, and ship additive features later.

## Rule schemas

- **A rule takes a rule schema, made with `VideState.schemas.new(fields)`, not a plain table of fields (0.8.0).** The user
  wanted a schema that is checked once and can be shared, extended, and given defaults. `schemas.new`, `schemas.extend(base,
  fields)`, and `schemas.withDefaults(schema, defaults)` are functions of the `VideState.schema` namespace, not methods,
  because methods lost the field types before. A schema object is `{ _fields }`, frozen, and kept in a weak set in
  `libs/videstate/src/Schemas/Schema/Object.luau`, so only real ones are accepted (`internal.isSchema`). `rules.dynamic` and
  `rules.static` accept only schema objects. `rules.extendDynamic` and `rules.extendStatic` take a schema of extra fields, merge with
  `schemas.extend`, and raise an error for a plain table. A plain table first worked with a one-time warning, then the user
  removed it in the same release to enforce schemas, as was `rule`. `withDefault` stays a single-field builder.
- **The extend types read `_fields` inside one type function.** `schemas.extend` is typed `<Base, Extra>(base: Base,
  fields: Extra): ExtendedSchema<Base, Extra>`, because a base inferred through `RuleSchema<Base>` reached the type
  function as a bare `table`. The engine's `mergedFields(base, extra)` reads `_fields` from a schema of extra fields, and
  `Extend` and `ExtendStatic` pass the merged fields as the explicit generic (`Rule<<...>>`), because wrapping a type
  function result in `{ read _fields: ... }` lost it. Never pass one type function's result into another.
- **`schemas.extend` takes a plain table of new fields or another schema as its second argument (0.9.0).** It first took only a plain table, as in the user's proposal. Merging two finished schemas was asked for on 2026-12-02: a schema there merges its fields, which were checked when it was made, and each keeps its default. A field in both raises the same error. The type function reads `_fields` of the second argument when it holds a table without `parse`, so a plain table with a field named `_fields` is still read as fields.

## The schemas namespace

- **Every schema builder and schema function is in `VideState.schemas` (0.8.0).** The user wanted them in one place for
  consistency: the field builders (`float`, `udim2`, `withDefault`, ...) and `new`, `extend`, `withDefaults`, which were
  briefly `VideState.schema`. The top-level builders were removed in 0.8.0 rather than deprecated, at the user's choice,
  so 0.8.0 is breaking. The `videstate/schemas` package itself is the namespace, with `new`, `extend`, and
  `withDefaults` beside the builders, and `videstate` writes every field of `schemas` out so the analyzer keeps the types.

## Checking states with the analyzer

- **Luau's new solver does not check a table literal passed to a parameter typed `{ [string]: ... }`,** so a wrong value
  or a missing field in the states written straight into `new` is not reported. It does check the same literal assigned
  to an annotated local, and the old solver checks both. Found on 2026-11-29 with a plain function, so it is not
  VideState's types. The two earlier failed attempts to type states probably hit this, not a wrong type function.
- **`VideState.DynamicStates<R>` and `StaticStates<R>` are the states type of a rule, for annotating the table.** A type
  function in `Validation.luau` reads the rule's `_fields` and makes a field optional when its schema's metadata has
  `hasDefault`. `withDefault` returns `Schema<T, nil, { hasDefault: true }>` and `schemas.withDefaults` marks the fields it
  names with a type function, so the marker reaches the rule through `schemas.extend` too. `new` of both rules takes the
  same type, so an annotated table is accepted. The docs suggest the annotation, and the runtime check stays.
- **The states types take the state names as a second argument, `Names`, which defaults to `string` (2026-11-30).** The
  user wanted the hand-written `Look` and `Design` types of the examples to come from the rule. With a literal or a union
  of literals, each named state is a required property. The table keeps a `string` indexer beside them, because the new
  solver accepts a table with named states for `new`'s `{ [string]: ... }` only when it has one. A read-only indexer was
  tried and not accepted. So an extra state name is not an error, but a misspelt one is, because the correct name is
  missing. The names are not read from `allowedStateNames`, because the metadata widens them to `string`.

## Default values

- **A default is `VideState.schemas.withDefault(schema, value)`, a separate wrapper, never an option of `optional`.** `optional`
  means the value may be `nil` and stays `nil`, and a default means it is never `nil`. Putting both in one builder made the
  type and the meaning unclear. The wrapper works on every schema, so no builder needs its own option. It rejects an
  `optional` schema, a schema that already has a default, a Vide source as the default, and a default the schema does not
  accept, all when it is called.
- **The plural form is `VideState.schemas.withDefaults(schema, defaults)`,** for many fields of one rule schema by field
  name. It returns a new schema, and an unknown name raises one batched error. It replaced an unreleased top-level
  `VideState.withDefaults(fields, defaults)` when rule schemas were added. The user chose this over a default that is a source,
  and over defaults per state.
- **The default is applied in `rule.new`,** before the handler checks the states. States are tables of Vide sources, so
  the handler makes one `Vide.source(default)` per defaulted field that some state omits and gives it to every such
  state, and exposes it as `handler.defaults` (read and write, no tween on a write). The user asked for the default to
  follow a source while the setup stays a plain value. A table default is copied and deep frozen when `withDefault` is
  called. The states the caller passed are not changed.
  The schema keeps the default in a private weak table (`Markers.luau`), and the engine asks `Schemas.internal.hasDefault`
  and `getDefault`. A field with no default is still required. The analyzer already accepts a state that leaves out any
  field, so the types needed no change. A type function that made only defaulted fields optional was tried and did not
  produce a strict check, so it was dropped.

## Every handler

- **`VideState.everyHandler` acts on all handlers.** The user first chose a `VideState.every` namespace with `handler`
  as its first scope, then dropped the namespace for the flat `VideState.everyHandler`, because no other scope is
  planned (`withRule` and `withTags` cover rules, and a transition always belongs to a handler). It has `scaleSpeed`, `pause`, `resume`, `finish`, `setState`, and `destroy`, the reads `count`, `isAnyRunning`, and
  `isAnyPaused`, and no `waitForFinish`. The user asked for `destroy` after first leaving it out, and a destroyed
  handler leaves the registry.
- **Its `scaleSpeed` has the same options as a handler's.** Without `once` it sets a global scale that also reaches
  handlers created later. With `once = true` it scales only the transitions running now. The speed is
  `global scale × handler scale × connection speed`.
- **A filter returns a group with the same functions, so filters chain with "and".** They are `withTags(...)`,
  `withRule(name)`, and `withStates(...)`, each with a `without` exclusion. `withTags` matches the rules that
  have all the tags, as `Info.getAllRulesWithTags` does, and `withoutTags` drops a handler whose rule has any of them.
  `withStates` keeps a handler in any of the names. The user chose these names to match each other, and
  `withStates` replaced `inState`. The handlers are looked up on every call, so the states are current.
  The registry holds each handler's rule name, an inspect function, and a `hasState` function, and no entry may hold
  its handler, because the keys are weak.
- **A filter that cannot match anything raises one batched error when the chain is built.** The user asked for
  conflicts between nested filters to be checked. The scope is kept as plain data (sets of tags, rules, and
  states), not as functions, so filters can be compared. Repeating a value is allowed, and the rule's own tags are not
  read, because only what the user wrote is compared.
- **`everyHandler.setState` checks every handler first.** The user asked for the handlers that lack the state to be
  batched into one error instead of one by one. It lists the rules with their handler counts, and changes no handler.
- **No function returns the handlers themselves, and there is no snapshot list.** Handles would keep handlers alive
  and the analyzer cannot type `Handler<any>`. `debug` stays the opt-in way to list handlers.
- **A filtered group's `scaleSpeed` is not the global one.** Without `once` it
  calls each matching handler's own `scaleSpeed`, so it does not reach handlers created later and it replaces the
  scale the handler set itself. Only the unfiltered one sets the global scale.
- **One handler failing does not stop the rest.** The first error is raised after every handler has run.

## Debug tools

- **Tracking is opt-in.** Only handlers passed to `debug.track` are listed. Every handler still adds its inspect
  function to a weak table when created, because that is the only way the debug tools can read its internals.
- **The view ships in the package** as `debug.view()`, a Vide component, so users can mount it in their own stories
  or debug screens. The repository story in `stories/` uses it.

## Schemas

- **No 3D schemas,** such as `Vector3`. VideState is for 2D UI. The 2D types `NumberRange`, `NumberSequence`, and `ColorSequence` were added.
- **Sequences are tweened only when their keypoint counts match.** The user accepted this: with different counts there
  is no pairing, so the value switches at the start like a string. A `NumberRange` tweens its minimum and maximum and is
  clamped so the minimum never passes the maximum, because an overshooting easing could break it. A sequence keeps its
  first time at 0 and its last at 1 and keeps the others in order. Each is blended in
  `Transition/Tween/Composite.luau`.

- **`union` takes two schemas, and more are nested.** `VideState.schemas.union(first, second)` wraps Typed's binary union, so the
  inferred type stays exact (`A | B`). A variadic version could not be typed by the analyzer. The first schema is tried
  first. A union field tweens only between two values of the same animatable type, and otherwise switches at the start,
  like a string.

## Transition runs

- **A run is one record, stepped by shared functions (0.8.0).** The shared loop calls `job.step(job, deltaTime)` and `job.stop(job)`, so a run makes no closures. The id, the handler state, `getRate`, and `settle` live on the connection. A static rule's state set keeps the tween plan of each pair of states in a plain table, and the core's group takes it with `create(from, to, easing, duration, plan)`. A weak-table cache in the core was tried and dropped: a dynamic rule's freshly frozen values made a new weak table on every transition.
- **`setState` checks only the state it changes to.** The state it leaves was checked when it was entered, and the schema rules already say later writes are not enforced. A dynamic rule checks the state field by field, and falls back to the whole table schema for a state with an extra source or on any failure, so every error message stays the same.

## Schema core

- **VideState has its own schema core and no longer uses Typed (0.8.0).** The user asked for it so the checks could be made faster, and because Typed's packages are not on Wally or pesde. It lives in `libs/videstate/src/Schemas/Core/`, not in `videstate/core`, because checking values is what the schemas package is for. The public shape of a schema and its types match Typed's, and `ParseGolden.luau` holds what Typed returned for 108 cases, so `Parity.spec.luau` keeps every message the same. Typed's type functions for `table` are kept with its MIT notice. The engine calls `internal.validatorOf(schema)` instead of `parse`, so a check that passes allocates only its table of values.

## Code and tooling

- **Dependencies are required with relative paths in `src/`,** such as `../packages/roblox/Vide`. The `@packages` aliases
  were tried and broke the installed package, because a package cannot ship its aliases and `embr` does not rewrite them.
  The relative paths resolve to the link files `embr` puts inside the installed package. See [requires.md](requires.md).
- **`.luaurc` stays.** `embr` supports `.config.luau` and writes into its `luau.aliases` table when the file exists. But
  with the aliases at the top level, Lest cannot resolve them, and with them under `luau`, Larvae cannot either. Never
  keep both files, because `embr` then writes no aliases.
- **Each handler feature has its own module** under `src/Handler/`, so a developer can look a function up by feature
  name. A folder is used only when the feature has children.
- **An error for a user's mistake blames the user's line, and `ErrorBlame.spec.luau` checks 58 of them.** A function that raises one takes the level to blame, or raises it itself. Never count levels through a small local function: the compiler inlines those, which moves the level, as `schemas.union` and `info.register` showed. The settings of a tween and the batched error of `everyHandler.setState` have no location on purpose.
- **Every combined condition is named.** See the code style rules in `~/.claude/CLAUDE.md`.
