# Changelog

All notable changes to this package are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the package follows
[Semantic Versioning](https://semver.org/spec/v2.0.0.html). While the version is below 1.0.0, a minor
version can contain breaking changes.

This package has its own version, separate from `videstate`. The changelog of `videstate` is in the repository root.

## [0.3.0] - 2026-12-02

### Changed

- `schemas.extend(base, fields)` also takes another schema made with `schemas.new` as `fields`, and merges the two. Each field keeps its default, and a field that both schemas have raises the same error as before. A schema there raised an error before.

## [0.2.0] - 2026-12-01

### Added

- `withDefault(schema, defaultValue)` gives a field a default value. The default is checked against the schema when it
  is set, and `optional` schemas cannot have one. A table default is copied and frozen.
- `schemas.new(fields)`, `schemas.extend(base, fields)`, and `schemas.withDefaults(schema, defaults)` make rule schemas: the
  named fields of a rule, checked once and frozen. Only schemas made by them are accepted. The type `RuleSchema<Fields>`.
- `internal.isSchema`, which `videstate/engine` uses to tell a rule schema from a plain table.
- `internal.hasDefault` and `internal.getDefault`, which `videstate/engine` uses to fill in a field that a state leaves
  out. They are not part of the public API.
- `new`, `extend`, and `withDefaults` sit beside the builders, so the package is the whole schemas namespace.
  `videstate` returns it as `VideState.schemas`.

### Changed

- The package ships its `LICENSE` file.
- The schemas are built on their own schema core instead of `typed/core` and `typed/engine`, which are no longer
  dependencies. A schema keeps the same fields (`type`, `shape`, `metadata`, `parse`, `unwrapParse`, and `cast`) and the
  same types, and every error message is the same, word for word. A check that passes allocates nothing but the table
  of values it returns, so a state change of a dynamic rule is about 3 to 5 times as fast.
- The types `Schema<T, S, M>`, `SchemaFromGeneric<S>`, `ParseResult<T>`, and `ParseIssue` are exported, for the engine.
- A schema checks a Vide source by reading its current value once, untracked, instead of creating a Vide effect. A check
  no longer needs a reactive scope, does not subscribe the effect it runs in, and no longer checks later writes inside
  a root. It is several times cheaper, which makes a state change of a dynamic rule about 30% faster.
- The errors of `record` start with `record`, such as `record expects a schema for field "alpha"`.
- `withDefault` and `schemas.withDefaults` mark the default in the schema's type (`metadata` of `{ hasDefault: true
  }`), so a rule's states type makes the field optional.

### Fixed

- An error for a wrong option or a value that is not a schema points at the line that called the builder, instead of a
  line inside the package. The messages are the same.

## [0.1.0] - 2026-11-29

### Added

- The data type schemas of VideState, split out of `videstate` 0.7.0: `boolean`, `integer`, `float`, `string`, `enum`,
  `optional`, `union`, `table`, `record`, `color3`, `numberRange`, `numberSequence`, `colorSequence`, `udim`, `udim2`, and
  `vector2`.
