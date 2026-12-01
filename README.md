<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/public/wordmark-dark.svg">
  <img src="docs/public/wordmark-light.svg" alt="VideState" height="96">
</picture>

**State handling for Vide.**

Change a component's state, and let its properties follow. Validated rules, per-connection transitions, and nothing more.

[![release](https://img.shields.io/github/v/release/iDemandSky/VideState?style=flat-square&label=release)](https://github.com/iDemandSky/VideState/releases)
[![ember](https://img.shields.io/badge/ember-idemandsky%2Fvidestate-blue?style=flat-square)](https://github.com/iDemandSky/VideState/blob/main/libs/videstate/ember.toml)
[![docs](https://img.shields.io/badge/docs-online-brightgreen?style=flat-square)](https://idemandsky.github.io/VideState/)
[![license](https://img.shields.io/github/license/iDemandSky/VideState?style=flat-square)](LICENSE)
[![last commit](https://img.shields.io/github/last-commit/iDemandSky/VideState/dev?style=flat-square)](https://github.com/iDemandSky/VideState/commits/dev)

[Documentation](https://idemandsky.github.io/VideState/) · [Getting started](https://idemandsky.github.io/VideState/guide/getting-started) · [Changelog](libs/videstate/CHANGELOG.md) · [Contributing](CONTRIBUTING.md)

</div>

---

> **⚠️ Warning**
>
> VideState has only been benchmarked in Roblox Studio, and it has not been tested in production. Measure it in your own project, especially with many handlers or transitions running at once, before you depend on it.

## What is it?

VideState is a UI state handler made for [Vide](https://github.com/centau/vide). Vide creates the Instances. VideState changes the values you bind to them when a component's state changes.

1. **Create a rule** with `VideState.rules.dynamic(VideState.schemas.new(fields), metadata)`. It describes the properties of a component and validates every state.
2. **Create a handler** with `rule.new(states, initialState)`. Each component gets its own handler.
3. **Bind** `handler.sources.<field>` to Vide properties. They follow the active state.
4. **Change the state** with `handler.setState(name)`, and react with events and transitions.

## Features

- **Rules and schemas** for every property: `boolean`, `integer`, `float`, `string`, `enum`, `optional`, `union`, `color3`, `udim2`, `vector2`, and more. Rules can limit transitions, give fields defaults, and inherit from each other.
- **Checked twice.** A rule checks every state and names the state and the field in the error, and the Luau analyzer checks an annotated table of states, down to a missing or misspelt state.
- **Transitions** with per-connection easing, duration, speed, and delay. Custom curves with `bezier`, `spring`, and `bounce`. An interrupted transition continues from where it was.
- **Controls**: `pause`, `resume`, `scaleSpeed`, `finish`, `waitForFinish`, `playSequence`.
- **Every handler at once** with `VideState.everyHandler`, filtered by tag, rule, or state.
- **Light.** With a static rule, changing state costs about the same as writing plain Vide sources by hand, and a handler builds only the features it uses.
- **Debug tools**, a **manual clock** for tests, and **reduced motion** support.
- **One dependency**: Vide.

## Install

VideState is published on Ember:

```sh
embr add idemandsky/videstate
```

## Quick start

```luau
const VideState = require("@VideState")
const Vide = require("@packages/Vide")

const schemas = VideState.schemas
const rules = VideState.rules

local PanelRule = rules.dynamic(schemas.new({
    visible = schemas.boolean(),
    order = schemas.integer({ min = 0 }),
}), { name = "Panel" })

local panel = PanelRule.new({
    Idle = { visible = Vide.source(false), order = Vide.source(0) },
    Active = { visible = Vide.source(true), order = Vide.source(1) },
}, "Idle")

panel.setState("Active")
```

Bind `panel.sources.visible` to any Vide property, and it follows the active state.

## Packages

| Package | Folder | What it has |
| --- | --- | --- |
| `idemandsky/videstate` | [`libs/videstate`](libs/videstate) | The package you install. It returns the API of the three below. |
| `videstate/core` | [`libs/core`](libs/core) | The easings and `tween`. |
| `videstate/schemas` | [`libs/schemas`](libs/schemas) | The data type schemas. |
| `videstate/engine` | [`libs/engine`](libs/engine) | Rules, handlers, transitions, `everyHandler`, `debug`, and the clock. |

## Contributing

Setup, checks, tests, and the layout of the code are in [CONTRIBUTING.md](CONTRIBUTING.md).

## License

MIT. See [LICENSE](LICENSE).
