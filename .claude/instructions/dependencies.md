# Dependencies

Kept in step with `libs/videstate/ember.toml` and `ember.lock`. Update it in the same commit that changes either.

## Tools

The root `ember.toml` and the package's `ember.toml` pin the same tools:

- `larvae-luau/larvae@0.11.0`
- `lest-luau/lest@0.6.0`
- `rojo-rbx/rojo@7.7.0`, used by `serve.cmd` to sync to Studio.

Rojo builds the test place and the sourcemap. The project used Argon from 0.4.0 and went back to Rojo on the user's request.

## Package

`idemandsky/videstate` (0.9.1) has one dependency, `centau/vide` 0.4.1 (Wally), and one dev dependency, `pepeeltoro41/ui-labs` 2.4.2 (Wally), for the stories. The schema core is its own, in `src/Schemas/Core/`, and Typed is not a dependency. `[mirrors]` in `ember.toml` sends each publish to Wally and pesde too, where Vide must exist as well: it is a Wally package, which both accept.

Until 0.9.0 it depended on `videstate/core` (last 0.2.0), `videstate/schemas` (last 0.3.0), and `videstate/engine` (last 0.3.0), which are now folders in its `src/` and get no more releases.
