const Types = require("@self/Types")
const ReducedMotion = require("@self/ReducedMotion")
const Clock = require("@self/Clock")

export type Infer<S> = Types.Infer<S>
export type InferRule<R> = Types.InferRule<R>
export type Source<T> = Types.Source<T>
export type Sources<T> = Types.Sources<T>
export type DefaultSources<T> = Types.DefaultSources<T>
export type DynamicStates<R, Names = string> = Types.DynamicStates<R, Names>
export type StaticStates<R, Names = string> = Types.StaticStates<R, Names>
export type HandlerStates<T, Names = string> = Types.HandlerStates<T, Names>
export type ValuesOfStates<States> = Types.ValuesOfStates<States>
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
export type Follow = Types.Follow
export type Handler<T> = Types.Handler<T>
export type TweenName = Types.TweenName
export type CustomEasing = Types.CustomEasing
export type Easing = Types.Easing
export type TransitionOptions = Types.TransitionOptions
export type DebugSnapshot = Types.DebugSnapshot

return table.freeze({
    -- RULES --
    rules = table.freeze({
        dynamic = require("@self/Rule"),
        static = require("@self/Rule/Static"),
        extendDynamic = require("@self/Rule/Extend"),
        extendStatic = require("@self/Rule/ExtendStatic"),
    }),

    -- HANDLER WITHOUT A RULE --
    handler = require("@self/Unchecked"),

    -- REDUCED MOTION --
    setReducedMotion = ReducedMotion.set,
    isReducedMotion = ReducedMotion.get,

    -- TESTING --
    setManualClock = Clock.setManualClock,
    isManualClock = Clock.isManualClock,
    advanceClock = Clock.advanceClock,
    advanceClockUntilIdle = Clock.advanceClockUntilIdle,

    -- EVERY HANDLER --
    everyHandler = require("@self/Every"),

    -- INFO --
    info = require("@self/Info"),

    -- DEBUG --
    debug = require("@self/Debug"),
})
