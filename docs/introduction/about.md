---
title: VideState
description: What VideState is, how it fits with Vide, and what it gives you.
---

# VideState

VideState is a state handler for [Vide](https://github.com/centau/vide) sources. You describe a component's states, and
VideState changes its properties whenever the state changes. Vide creates the UI Instances. VideState only manages the
values those Instances bind to, and it never creates Instances itself.

## How it works

1. **Create a rule.** A [rule](/guide/rules) is the blueprint of a component: the properties it has and the states it
   can be in. It validates the values of every state.
2. **Create a handler.** A [handler](/guide/handlers) is one instance of that component, made from the rule with its
   states and an initial state. Each handler keeps its own state.
3. **Bind its sources.** The sources of a handler follow its active state, so you bind them to Vide properties.
4. **Change the state.** Call `setState` and react with the handler's events and transitions.

## What you get

- **Checked values.** Describe properties with VideState's own [schemas](/guide/schemas), so you don't need a separate
  validation library. An invalid value is reported with the state and the field that caused it, instead of failing
  later in the UI.
- **Types in your editor.** The analyzer knows the type of every source of a handler. Annotate a table of states and it
  also reports a wrong value, a missing field, and a [missing or misspelt state](/guide/rules#checking-states-with-the-analyzer).
- **Reusable components.** One [rule](/guide/rules) makes as many handlers as you need. Rules share schemas, give fields
  [default values](/guide/rules#default-values), [extend each other](/guide/rules#extending-a-rule), and carry tags.
- **A guarded set of states.** A rule can name the states a component may have and
  [which state may follow which](/guide/rules#allowed-state-changes), and a handler tells you when it changes, enters, or
  leaves a state.
- **Transitions.** Fade the properties between states with an easing, a duration, a speed, and a delay for each
  connection, and different settings for particular state changes. A transition that is interrupted continues from where
  it was, so nothing jumps. Read the values in a callback, as [Vide sources](/guide/handlers#animate), or as
  [one progress source](/guide/handlers#progress).
- **Curves, sequences, and stagger.** Use the built-in easings or make your own
  [bezier, spring, or bounce](/guide/transitions) curve. [Play several states in turn](/guide/handlers#playsequence), or
  start a list of handlers one after another.
- **Controls.** Pause, resume, scale the speed of, or finish a transition, wait for it to finish, or change state
  instantly.
- **Every handler.** Act on [all handlers at once](/guide/every-handler), filtered by tags, rule, or state.
- **A low cost.** With a [static rule](/guide/rules#static-rules), changing state costs about the same as writing plain
  Vide sources by hand, and a dynamic rule adds about a microsecond to check its sources. A handler builds only the
  features it uses, keeps about 4 KB, and is collected when you let go of it. A transition takes its own
  duration even when the frames are slow. The numbers are on the [Performance](/introduction/performance) page.
- **Tools for real projects.** A [manual clock](/guide/testing) to test transitions at exact times, opt-in
  [debug tools](/guide/debug) with a Vide debug view, and [reduced motion](/guide/transitions) for accessibility.
- **One dependency.** VideState needs only Vide. Its easings, schemas, and engine are also separate packages, if you
  want one part.

Continue with the [Getting started](/guide/getting-started) guide, or read [Why VideState](/introduction/why) for the
reasons behind it.
