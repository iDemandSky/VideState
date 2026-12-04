-- The package as the specs require it, through the `@VideState` alias.
-- An instance require, so the place loads the processed package. Lest's bundler cannot read `src/`, because it does not resolve the relative requires of an `init.luau`.
const ReplicatedStorage = game:GetService("ReplicatedStorage")

const VideState = require(ReplicatedStorage:WaitForChild("VideState"))

export type Easing = VideState.Easing
export type DebugSnapshot = VideState.DebugSnapshot
export type TweenOverride = VideState.TweenOverride
export type TransitionOptions = VideState.TransitionOptions

return VideState
