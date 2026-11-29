const Types = require("@self/Types")
const ReducedMotion = require("@self/ReducedMotion")
const Clock = require("@self/Clock")

export type Infer<S> = Types.Infer<S>
export type InferRule<R> = Types.InferRule<R>
export type Source<T> = Types.Source<T>
export type Sources<T> = Types.Sources<T>
export type DefaultSources<T> = Types.DefaultSources<T>
export type DynamicStates<R> = Types.DynamicStates<R>
export type StaticStates<R> = Types.StaticStates<R>
export type Disconnect = Types.Disconnect
export type OnChangeCallback<T> = Types.OnChangeCallback<T>
export type OnTransitionCallback<T> = Types.OnTransitionCallback<T>
export type OnPauseCallback = Types.OnPauseCallback
export type OnResumeCallback = Types.OnResumeCallback
export type OnFinishCallback = Types.OnFinishCallback
export type ScaleSpeedOptions = Types.ScaleSpeedOptions
export type EveryHandlerGroup = Types.EveryHandlerGroup
export type SetStateOptions = Types.SetStateOptions
export type EverySetStateOptions = Types.EverySetStateOptions
export type OnEnterCallback = Types.OnEnterCallback
export type OnExitCallback = Types.OnExitCallback
export type TweenSettings = Types.TweenSettings
export type TweenOverride = Types.TweenOverride
export type Progress<T> = Types.Progress<T>
export type SequenceStep = Types.SequenceStep
export type SequenceOptions = Types.SequenceOptions
export type PlaySequence = Types.PlaySequence
export type Handler<T> = Types.Handler<T>
export type TweenName = Types.TweenName
export type CustomEasing = Types.CustomEasing
export type Easing = Types.Easing
export type TransitionOptions = Types.TransitionOptions
export type DebugSnapshot = Types.DebugSnapshot

return table.freeze({
    -- METHODS --
    dynamicRule = require("@self/Rule"),
    -- Deprecated in 0.8.0: the old name of `dynamicRule`. It warns once.
    rule = require("@self/Rule/Deprecated"),
    extend = require("@self/Rule/Extend"),
    staticRule = require("@self/Rule/Static"),
    extendStatic = require("@self/Rule/ExtendStatic"),

    -- REDUCED MOTION --
    setReducedMotion = ReducedMotion.set,
    isReducedMotion = ReducedMotion.get,

    -- TESTING --
    setManualClock = Clock.setManualClock,
    isManualClock = Clock.isManualClock,
    advanceClock = Clock.advanceClock,

    -- EVERY HANDLER --
    everyHandler = require("@self/Every"),

    -- INFO --
    info = require("@self/Info"),

    -- DEBUG --
    debug = require("@self/Debug"),
})
