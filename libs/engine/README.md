# videstate/engine

The state engine of VideState for Vide: `rule`, `extend`, handlers and their transitions, `everyHandler`, `info`,
`debug`, `setReducedMotion`, and the testing clock (`setManualClock`, `advanceClock`).

It builds on `videstate/core` (easings and tween settings) and `videstate/schemas` (data type schemas). This package is
being split out of `videstate`. See the VideState documentation for the API.

## Development

`ember.toml` depends on the registry versions of `videstate/core` and `videstate/schemas`. To test unpublished changes in either one, run `embr publish --local` in it, then change that dependency to `index = "local"` here and run `embr install`. Change it back before publishing.
