---
# https://vitepress.dev/reference/default-theme-home-page
layout: home

hero:
  image:
    light: /logo-light.svg
    dark: /logo-dark.svg
    alt: VideState
  name: VideState
  text: A Roblox Vide source state handler.
  tagline: Consistent transitions, seamless state changes, and inheritance-friendly Vide UI.
  actions:
    - theme: brand
      text: Get started
      link: /guide/getting-started

features:
  - title: Checked states
    details: Describe a component's properties with schemas for Luau and Roblox values. A wrong value is reported with its state and field when the handler is made, not later in the UI.
  - title: Types in your editor
    details: The analyzer knows the type of every source of a handler, and checks a table of states for a wrong value, a missing field, or a missing or misspelt state.
  - title: Reusable rules
    details: Define a component once and make as many handlers as you need. Rules extend each other, share schemas and default values, and can limit which state follows which.
  - title: Transitions you set once
    details: Give each connection an easing, duration, speed, and delay, with other settings for particular state changes. An interrupted transition continues from where it was.
  - title: Curves, sequences, and stagger
    details: Use the built-in easings or make a bezier, spring, or bounce curve. Play several states in turn, or start a list of handlers one after another.
  - title: Full control
    details: Pause, resume, scale the speed of, or finish a transition, change state instantly, and act on every handler at once by tag, rule, or state.
  - title: Light on the game
    details: With a static rule, changing state costs about the same as writing plain Vide sources by hand. A handler builds only the features it uses, and is collected when you let go of it.
  - title: Built for real projects
    details: A manual clock for exact tests, a debug view, reduced motion for accessibility, and Vide as the only dependency.
---

