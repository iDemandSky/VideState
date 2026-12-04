# Handlers

A handler is one instance of a rule's component. `libs/videstate/src/Engine/Handler/init.luau` creates it and only wires the features
together. Each feature has its own module under `libs/videstate/src/Engine/Handler/`, so look up a function by the feature name:

| Module | Functions |
| --- | --- |
| `Change.luau` | `onChange` |
| `StateEvents.luau` | `onEnter`, `onExit` |
| `Transition/` | `onTransition`, and the `emit` that `setState` calls. `Config/Options.luau` checks the options of a connection and calls the settings check of the core, and `Config/Overrides.luau` checks `tweenOverrides` and finds the entry for a state change. The tween group, the easings, and the blending are in `libs/videstate/src/Core/` |
| `Animate.luau` | `animate`, built on `onTransition` |
| `Progress.luau` | `progress`, built on `onTransition` |
| `Sequence.luau` | `playSequence`, built on `setState` and `waitForFinish` |
| `Follow.luau` | `follow`, a Vide effect in its own root that calls `setState` |
| `Pause.luau` | `pause`, `resume`, `onPause`, `onResume` |
| `ScaleSpeed.luau` | `scaleSpeed` |
| `Finish.luau` | `finish`, `onFinish`, `waitForFinish` |
| `SetState.luau` | `setState` |

`libs/videstate/src/Engine/Every/` holds `VideState.everyHandler`, which acts on all handlers. Each handler adds itself to `Every/Registry.luau`
when it is created and leaves it on `destroy`, and `Every/Scale.luau` is the global speed scale that `getRate` in `init.luau` multiplies in.

The handler also has `sources` and `currentState`, which `init.luau` builds itself.

`libs/videstate/src/Engine/Unchecked.luau` holds the handlers without a rule: `VideState.handler` (`dynamic`) and `VideState.staticHandler` (`static`). Each compares the states, warns once, and builds a state set, `StateSet.fromUnchecked` for sources and `StateSet.fromFrozenValues` for plain values, then calls the same `Handler/init.luau`.

## Rules for the handler code

- A folder is used only when a feature has children. A single-file feature is a plain module, not a folder with only an
  `init.luau`.
- Each feature module returns a frozen table of its functions, such as `{ onChange, emit }`.
- Types that several modules share go in `libs/videstate/src/Engine/Types.luau`. The easing and tween types come from `src/Core/`. A type that depends on `Group` or `Options` stays in
  `Transition/State.luau`, because those modules require `Types` and moving it would create a require cycle.
- The analyzer cannot infer a generic over `Schemas.Infer<S>`. Pass the type explicitly in `Handler/init.luau`, such as
  `ScaleSpeed<<Values>>(state)`.
- `onTransition` and `animate` take optional options with a `tweenDefault`. Each connection has its own tween, and a
  setting it leaves out takes the built-in default. A handler takes no options.
- A new transition that starts before the running one ends continues from the value the earlier one reached.
- `pause`, `scaleSpeed` and `finish` act on the handler as a whole: every connection of the running transition.
