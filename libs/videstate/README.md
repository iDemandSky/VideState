# videstate

The package that users install. It returns the API of `videstate/engine`, `videstate/schemas`, and `videstate/core` in one table, so existing code that requires `videstate` keeps working. Each of the three has its own version and changelog.

This is the replacement for `src/`. The root `README.md` and `CHANGELOG.md` move here when `src/` is retired. `tweenSettings` is now `tween`, and `mergeTweenSettings` is gone.

## Development

`ember.toml` points the three packages at the local registry (`index = "local"`). After changing one, run `embr publish --local` in it and `embr install` here. Switch them to the registry versions before publishing.
