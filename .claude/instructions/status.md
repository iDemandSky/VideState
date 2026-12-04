# Current status

Update this file when a release ships, a limit is found or fixed, or an idea is accepted or dropped.

## Package

VideState is one package, `idemandsky/videstate`, in `libs/videstate/`. 0.9.1 (2026-12-04) merged `videstate/core` (last 0.2.0), `videstate/schemas` (last 0.3.0), and `videstate/engine` (last 0.3.0) into it as `src/Core/`, `src/Schemas/`, and `src/Engine/`, with no change to the API, and is the first version mirrored to Wally and pesde. 0.9.0 was published on 2026-12-02. It is tagged `v0.9.1`, with a GitHub release. The three inner packages were deprecated on Ember on 2026-12-04, each pointing at `idemandsky/videstate`. They stay installable and must never be yanked.

## Released

The latest release of `videstate` is 0.9.0 (2026-12-02). It added `VideState.handler` and `VideState.staticHandler` (handlers without a rule), `handler.follow`, `advanceClockUntilIdle`, and merging two schemas with `schemas.extend`, destroys a handler with the Vide scope that made it (a behavior change, with a migration section), fixed a delay that lost the rest of a frame and `setState` subscribing the effect that called it, and made creating handlers and `animate` frames cheaper. 0.8.0 (2026-12-01) It is breaking: the schema builders moved to `VideState.schemas`, the rule functions moved to `VideState.rules` (`rule` and `extend` are removed), and rules take a rule schema. It added static rules, default values, the states types with state names, and its own schema core in place of Typed, and the rework in [rework.md](rework.md) made handlers far lighter. It fixed transitions running slow under load and errors that blamed a line inside VideState. 0.7.0 (2026-11-29) split the package, renamed `tweenSettings` to `tween`, removed `mergeTweenSettings` (breaking), and added `bounce` and `lerp`. 0.6.0 (2026-11-28) added `VideState.tweenSettings` and `mergeTweenSettings` for checked tween presets and `debug.setFallbackWarnings`, an opt-in warning for a setting source that returns a bad value, and the tools went back to Rojo. Nothing breaks. 0.5.1 (2026-11-28) was a patch that only changed the README and the frame loop's builtin reads. 0.5.0 (2026-11-28) is described under "0.5.0" below. 0.4.0 (2026-11-26) removed the handler options (breaking): `rule.new(states, initialState)`
takes no third argument, and the tween settings go in `tweenDefault` in the options of `onTransition` and `animate`. It
added `tweenOverrides` (tween settings per state change), `handler.animate` (Vide sources for a transition), the schemas
`numberRange`, `numberSequence`, and `colorSequence`, and `rule.getTags`, `hasTag`, `addTags`, and `removeTags`. It
replaced Ripple with a built-in tween, which is 20 to 30% faster per connection, and the tooling moved from Rojo to
Argon, and went back to Rojo after 0.5.1. 0.3.0 (2026-11-25) renamed `fastForward` to `scaleSpeed` (breaking), added the `once` option
(default `false`, so the scale stays), and added `VideState.everyHandler` with its filters, exclusions, conflict checks,
`setState`, `destroy`, and the `count`, `isAnyRunning`, and `isAnyPaused` reads. 0.2.1 only changed the README. Versions
0.1.0 to 0.1.2, 0.2.0, 0.2.1, and 0.3.0 are deprecated on Ember. Deprecate a version when a later release changes the API in a way that needs the user's code to change. 0.2.0 added per-connection `onTransition` options, pause and resume, `finish`,
`onFinish`, `setState(name, { instant = true })`, `onEnter` and `onExit`, `waitForFinish`, `destroy`, the `delay` option,
the shared frame loop with its benchmark (`lest bench`), and `VideState.debug` with its UI Labs story in `stories/`. See
`CHANGELOG.md`.

## 0.5.0

0.5.0 added the `union` schema, `setReducedMotion`, custom easing (`bezier`, `easing`), `handler.progress`,
`allowedTransitions` in the rule metadata, a `delay` option on `setState` with `stagger` on `everyHandler.setState`,
`VideState.extend` for rule inheritance, `handler.playSequence` for state sequences, and the manual clock for tests (`setManualClock`, `advanceClock`). See
`CHANGELOG.md`.

`main` is synced by the user, never by Claude. The docs site deploys from `main`, so it shows 0.5.0 only once the user
has pushed it there.

## Known limits

- Luau's new solver does not check a table of states written straight into `new`. Annotating it with `VideState.DynamicStates` or `StaticStates` is checked. A Luau issue could be filed with the minimal repro; the user decides.
- VideState costs more than hand-written transitions. `Compare.spec.luau` (2026-11-29, Studio) found a frame of the shared loop at about 3 to 20 times a hand-written shared loop, and creating handlers at about 20 to 100 times. After the frame-loop work for 0.8.0 (also 2026-11-29) a frame is 3 to 4 times at 1,000 components and 11 to 16 times at 5,000 and 10,000, and about 35 to 40% cheaper than before. On 2026-11-30 handlers became lazy (features made on first use): a handler holds 5.7 to 6.5 KB instead of 21.4 KB, `setState` with nothing connected takes about 2.3 µs instead of 18 to 26 µs, and `PlainSources.spec.luau` measured a static handler changing state in about 0.9 µs against 0.7 µs for plain Vide sources, with creation still about 10 µs against 1.4 µs. The docs say so. See `docs/introduction/performance.md`, whose numbers were all measured again on 2026-12-01, in two runs of `lest bench` and `lest memory` in one session.
- Benchmarked only in Roblox Studio, and not tested in production. The README and the docs say so. The memory and running numbers on the Performance page were measured again for 0.8.0 on 2026-11-29. `setState` read higher than for 0.7.0, unconfirmed whether that is the machine.
- Strings, booleans, enums, and other non-animatable fields cannot be transitioned. They switch at the start.
- `onTransition` callbacks must not yield, because one shared loop steps every transition.
- A paused transition stays on the shared loop and is stepped without moving.
- The `ember.toml` ships raw `src/`. That works because `src/` requires Vide with relative paths. A local
  install of 0.2.0 resolved every require on disk and was tested by the user. The 0.8.0 build was installed from the local registry into an empty project on 2026-11-30: all 285 requires resolved, and a smoke test loaded the raw package in Studio through its link file and ran a transition. The merged 0.9.1 build was installed from the local registry into an empty project on 2026-12-04: it brought only Vide with it, and all 293 requires resolved. It was not loaded in Studio from that install.
- Dropped handlers are collected. `Leak.spec.luau` and `LeakTransitions.spec.luau` (`lest memory -t collected`) check seven cases of 500 handlers each. A handler dropped while a transition runs stays alive until the transition ends, because the shared loop holds its run.

- A `playSequence` hold that ends partway through a frame still loses the rest of that frame, because the next step starts from a resumed thread with a fresh `setState`. Found on 2026-12-02 while fixing the same problem for delays.

The 0.8.0 rework in [rework.md](rework.md) is done: an own schema core instead of Typed, shared checks of frozen static states, lighter transition starts, and a cheaper frame.

## Before 1.0.0

The user decides when to release 1.0.0. The first three conditions come from the user's 0.8.0 review on 2026-12-02. The last two were suggested by Claude and are not yet confirmed. Tick a line when it is met, with the date and how it was checked.

- [ ] One or two releases after 0.8.0 with no breaking change, so every change since then is additive or a fix.
- [ ] Used in a real game, not only in the tests and the stories, and the problems it found are fixed.
- [ ] Every known limit above is either fixed or documented in the guides, with what to do instead.
- [ ] The benchmarks measured on more than one machine, or the docs still say they were measured on one.
- [ ] The migration page has a `1.0.0` section, even if it only says nothing breaks.

The user plans to rename the package at 1.0.0 (said on 2026-12-02), and said on 2026-12-04 that 1.0.0 will no longer rely on Vide; the plan has not been described yet, so ask before designing for it. Ember cannot rename a published package: publish 1.0.0 under the new name, then `embr deprecate idemandsky/videstate "<reason>" --use <new name>`, which points installs of the old name at the new one. The three inner packages were merged into it in 0.9.1, so only one name moves. Ember 1.1.0 can mirror a publish to Wally and pesde with a `[mirrors]` table in `ember.toml`, which 0.9.1 uses. The old name's versions stay installable, and the migration page needs the new name and the new `require`.

## Ideas not started

- More 2D schemas. Not `Vector3`; see [decisions.md](decisions.md).
