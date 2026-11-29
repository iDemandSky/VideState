--- The easing applied to tweened fields during a transition. Back and Elastic easings overshoot, so a tweened value can go past its start or end.
export type TweenName =
    "linear"
    | "quadIn" | "quadOut" | "quadInOut"
    | "cubicIn" | "cubicOut" | "cubicInOut"
    | "sineIn" | "sineOut" | "sineInOut"
    | "expoIn" | "expoOut" | "expoInOut"
    | "backIn" | "backOut" | "backInOut"
    | "elasticIn" | "elasticOut" | "elasticInOut"
--- An easing made with `bezier`, `spring`, `bounce`, or `easing`.
export type CustomEasing = {
    --- Takes the progress from 0 to 1 and returns the eased progress.
    read fn: (number) -> number,
    --- Returns the value between `from` and `to` for an alpha, eased by this curve. `from`, `to`, and `alpha` can be sources, which are functions that return the value.
    read lerp: <T>(from: T | (() -> T), to: T | (() -> T), alpha: number | (() -> number)) -> T,
}
--- An easing: the name of a built-in one, or one the game made.
export type Easing = TweenName | CustomEasing
--- The tween settings of one connection. A setting left out takes the built-in default. Each setting accepts a plain value or a source, except `speed`, which is a function that returns it. A source is read every frame, so changing it affects the running transition and later ones.
export type TweenSettings = {
    --- The easing curve applied to animatable fields and to `alpha`. Defaults to linear.
    easing: (Easing | (() -> Easing))?,
    --- The duration in seconds. Must be finite and non-negative. Defaults to 0.25.
    duration: (number | (() -> number))?,
    --- How fast the transition advances. Must never be negative, so a transition never moves backwards. Defaults to 1, and 0 pauses.
    speed: (() -> number)?,
    --- How long a connection waits before its tween starts, in seconds. Read when a transition starts. The wait is scaled by the speed, so pausing holds it. Defaults to 0.
    delay: (number | (() -> number))?,
}

return {}
