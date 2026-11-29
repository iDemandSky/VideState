# videstate/engine

The state engine of VideState for Vide: `rule`, `extend`, handlers and their transitions, `everyHandler`, `info`,
`debug`, `setReducedMotion`, and the testing clock (`setManualClock`, `advanceClock`).

It builds on `videstate/core` (easings and tween settings) and `videstate/schemas` (data type schemas). This package is
being split out of `videstate`. See the VideState documentation for the API.

## Development

`ember.toml` points `Core` and `Schemas` at the local registry (`index = "local"`), so they resolve to the packages in
`libs/core` and `libs/schemas`. After changing either one, run `embr publish --local` in it and `embr install` here.
Switch both to the registry version before publishing.
