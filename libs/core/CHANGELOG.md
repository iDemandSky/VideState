# Changelog

All notable changes to this package are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the package follows
[Semantic Versioning](https://semver.org/spec/v2.0.0.html). While the version is below 1.0.0, a minor
version can contain breaking changes.

This package has its own version, separate from `videstate`. The changelog of `videstate` is in the repository root.

## [0.2.0] - 2026-12-01

### Changed

- The package ships its `LICENSE` file.
- A tween group keeps which fields move, and their blends, in one flat plan. `makePlan` makes one, and a group can take
  a plan made earlier for the same two tables, so the engine can keep the plans of states that never change.
- A number field blends inline on every frame instead of through a blend function.
- The tween group has `advance`, `valueOf`, and `snapshot`, so the engine can step a group without building a table on
  every frame. `step` still returns both. These are part of `internal`, not the public API.
- A tween group reuses the eased progress of the group stepped before it when both have the same easing and progress,
  as when many handlers start together with a shared easing. With a shared `spring`, a frame of 1,000 handlers costs
  about 19% less.
- Parsed tween settings have `isDynamic`, which is true when the easing, the duration, or the speed comes from a Vide
  source. It is part of `internal`.
- The eased progress is only reused between groups for the built-in easings, `bezier`, `spring`, and `bounce`. An
  easing from `easing` runs for every group, in case its function depends on more than the progress.

## [0.1.0] - 2026-11-29

### Added

- The easings and tween settings of VideState, split out of `videstate` 0.7.0. It has no dependencies.
- `bezier`, `spring`, `bounce`, and `easing` make a custom easing. `bezier` and `easing` were in `videstate` already, and
  `spring` and `bounce` are described in its changelog.
- `lerp(from, to, alpha)` on every custom easing returns the value between two values or sources for an alpha.
- `tween(settings)` checks tween settings and returns a frozen copy. It is `tweenSettings` of `videstate` under a new
  name. There is no `mergeTween`.
