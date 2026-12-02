const Engine = require("../packages/roblox/Engine")
const Schemas = require("../packages/roblox/Schemas")

export type Infer<S> = Engine.Infer<S>
export type InferRule<R> = Engine.InferRule<R>
export type RuleSchema<Fields> = Schemas.RuleSchema<Fields>
export type Source<T> = Engine.Source<T>
export type Sources<T> = Engine.Sources<T>
export type DefaultSources<T> = Engine.DefaultSources<T>
export type DynamicStates<R, Names = string> = Engine.DynamicStates<R, Names>
export type StaticStates<R, Names = string> = Engine.StaticStates<R, Names>
export type HandlerStates<T, Names = string> = Engine.HandlerStates<T, Names>
export type ValuesOfStates<States> = Engine.ValuesOfStates<States>
export type StaticHandlerStates<T, Names = string> = Engine.StaticHandlerStates<T, Names>
export type StaticValuesOfStates<States> = Engine.StaticValuesOfStates<States>
export type Disconnect = Engine.Disconnect
export type OnChangeCallback<T> = Engine.OnChangeCallback<T>
export type OnTransitionCallback<T> = Engine.OnTransitionCallback<T>
export type OnPauseCallback = Engine.OnPauseCallback
export type OnResumeCallback = Engine.OnResumeCallback
export type OnFinishCallback = Engine.OnFinishCallback
export type ScaleSpeedOptions = Engine.ScaleSpeedOptions
export type EveryHandlerGroup = Engine.EveryHandlerGroup
export type SetStateOptions = Engine.SetStateOptions
export type EverySetStateOptions = Engine.EverySetStateOptions
export type OnEnterCallback = Engine.OnEnterCallback
export type OnExitCallback = Engine.OnExitCallback
export type TweenSettings = Engine.TweenSettings
export type TweenOverride = Engine.TweenOverride
export type Progress<T> = Engine.Progress<T>
export type SequenceStep = Engine.SequenceStep
export type SequenceOptions = Engine.SequenceOptions
export type PlaySequence = Engine.PlaySequence
export type Follow = Engine.Follow
export type Handler<T> = Engine.Handler<T>
export type TweenName = Engine.TweenName
export type CustomEasing = Engine.CustomEasing
export type Easing = Engine.Easing
export type TransitionOptions = Engine.TransitionOptions
export type DebugSnapshot = Engine.DebugSnapshot

return table.freeze({})
