# Dependencies

Kept in step with each package's `ember.toml` and `ember.lock`. Update it in the same commit that changes either.

## Tools

The root `ember.toml` and every package's `ember.toml` pin the same tools:

- `larvae-luau/larvae@0.11.0`
- `lest-luau/lest@0.6.0`
- `rojo-rbx/rojo@7.7.0`, used by `serve.cmd` to sync to Studio.

Rojo builds the test places and the sourcemap. The project used Argon from 0.4.0 and went back to Rojo on the user's request.

## Packages

| Package | Version | Depends on |
| --- | --- | --- |
| `videstate/core` | 0.2.0 | Nothing |
| `videstate/schemas` | 0.3.0 (in development) | `centau/vide` 0.4.1 (Wally). The schema core is its own, in `src/Core/`, and Typed is no longer a dependency of any package. |
| `videstate/engine` | 0.3.0 (in development) | `videstate/core` ^0.2.0 and `videstate/schemas` ^0.3.0 (from the local registry while 0.3.0 is unpublished), and the same Vide package |
| `idemandsky/videstate` | 0.9.0 (in development) | The three packages above. While 0.9.0 is in development, it installs `videstate/engine` ^0.3.0 and `videstate/schemas` ^0.3.0 from the local registry (`index = "local"`), because neither is published yet. The engine and `videstate` must require the same minor version of `schemas`: under 0.x, `^0.2.0` excludes 0.3.0, and two copies of `schemas` each keep their own set of schema objects, so the engine would reject schemas made by the other copy, and `embr install` reports the conflict. |

The dependencies between the packages use the registry. To test an unpublished change in one, publish it with `embr publish --local` and point the dependency at `index = "local"`, then change it back before publishing. The dev dependencies are `centau/vide` in `videstate`, and `pepeeltoro41/ui-labs` 2.4.2 (Wally) in the engine and `videstate`.
