const Vide = require("../packages/roblox/Vide")
const TypedCore = require("../packages/luau/TypedCore")

const Types = require("./Types")
const Transitions = require("./Transitions")
const DebugRegistry = require("./Debug/Registry")
const EveryRegistry = require("./Every/Registry")
const EveryScale = require("./Every/Scale")
const Change = require("@self/Change")
const StateEvents = require("@self/StateEvents")
const Animate = require("@self/Animate")
const Progress = require("@self/Progress")
const Sequence = require("@self/Sequence")
const Transition = require("@self/Transition")
const TransitionState = require("@self/Transition/State")
const Pause = require("@self/Pause")
const ScaleSpeed = require("@self/ScaleSpeed")
const Finish = require("@self/Finish")
const SetState = require("@self/SetState")
const StateSet = require("@self/StateSet")

type Sources<T> = Types.Sources<T>
type Handler<T> = Types.Handler<T>

-- Creates a handler. Each feature lives in its own module and provides the functions listed here:
--   Change      onChange
--   StateEvents onEnter, onExit
--   Transition  onTransition
--   Animate     animate
--   Progress    progress
--   Sequence    playSequence
--   Pause       pause, resume, onPause, onResume
--   ScaleSpeed scaleSpeed
--   Finish      finish, onFinish, waitForFinish
--   SetState    setState
-- `destroy` is defined here, because it stops every feature, and so is the inspect function for the debug tools.
return function <S>(
    _schema: S,
    stateSet: StateSet.StateSet<TypedCore.infer<S>>,
    initialState: string,
    ruleName: string
)
    type Values = TypedCore.infer<S>

    if not stateSet.has(initialState) then
        error(`unknown initial state "{initialState}"`, 3)
    end

    local currentState = Vide.source(initialState)
    local sources = stateSet.makeSources(function(): string
        return currentState()
    end)
    local stateNames = stateSet.names
    const transitionRules = stateSet.transitionRules

    -- The transitions of the handler share this state, and the features below act on it.
    local state = TransitionState.create<<Values>>()

    local change = Change<<Values>>()
    local stateEvents = StateEvents(function(stateName: string): boolean
        return stateSet.has(stateName)
    end)
    local pause = Pause(function(): number
        return TransitionState.getStartedAt<<Values>>(state)
    end)
    local scaleSpeed = ScaleSpeed<<Values>>(state)
    local finish = Finish<<Values>>(state)

    -- 0 holds every transition while the handler is paused.
    const function getRate(): number
        if pause.isPaused() then
            return 0
        end

        return state.scale * state.baseScale * EveryScale.get()
    end

    local transition = Transition<<Values>>(state, stateNames, getRate, finish.settle)
    local animate = Animate<<Values>>(transition.connectReader, sources)
    local progress = Progress<<Values>>(transition.connectReader)
    local destroyed = false
    local registered: EveryRegistry.Controls? = nil

    local sequence: Sequence.Sequence

    -- Stops every transition and removes every listener. `setState` raises an error afterwards.
    const function destroy()
        if destroyed then
            return
        end

        destroyed = true

        if registered ~= nil then
            EveryRegistry.remove(registered)
        end

        transition.stop()
        sequence.clear()
        change.clear()
        stateEvents.clear()
        pause.clear()
        finish.clear()
    end

    local setState = SetState<<Values>>(
        stateSet.read,
        function(): boolean
            return destroyed
        end,
        currentState,
        transitionRules,
        stateEvents.emit,
        change.emit,
        transition.emit
    )

    sequence = Sequence({
        getState = function(): string
            return currentState()
        end,
        hasState = function(stateName: string): boolean
            return stateSet.has(stateName)
        end,
        checkChange = function(from: string, to: string): string?
            local isFree = from == to or Transitions.canChange(transitionRules, from, to)

            if isFree then
                return nil
            end

            return `cannot change state from "{from}" to "{to}". Allowed: {Transitions.describeAllowed(transitionRules :: Transitions.Rules, from)}`
        end,
        isDestroyed = function(): boolean
            return destroyed
        end,
        setState = setState,
        waitForFinish = finish.waitForFinish,
        getGeneration = function(): number
            return state.generation
        end,
        getRate = getRate,
        setRound = function(round: number)
            state.round = round
        end,
    })

    -- What the debug tools show about this handler. The label is filled in by `debug.track`.
    const function inspect(): Types.DebugSnapshot
        local running = state.currentTransition
        local isRunning = running ~= nil and running.pending > 0
        local connections = 0

        for _ in state.connections do
            connections += 1
        end

        return table.freeze({
            label = ruleName,
            rule = ruleName,
            state = currentState(),
            connections = connections,
            isRunning = isRunning,
            isPaused = pause.isPaused(),
            isDestroyed = destroyed,
            startedAt = state.startedAt,
        })
    end

    local handler = table.freeze({
        sources = sources,
        defaults = stateSet.defaults :: Types.DefaultSources<Values>,
        currentState = function()
            return currentState()
        end,
        setState = setState,
        onChange = change.onChange,
        onEnter = stateEvents.onEnter,
        onExit = stateEvents.onExit,
        onTransition = transition.onTransition,
        animate = animate,
        progress = progress,
        playSequence = sequence.playSequence,
        pause = pause.pause,
        resume = pause.resume,
        onPause = pause.onPause,
        onResume = pause.onResume,
        scaleSpeed = scaleSpeed.scaleSpeed,
        finish = finish.finish,
        onFinish = finish.onFinish,
        waitForFinish = finish.waitForFinish,
        destroy = destroy,
    })

    DebugRegistry.register(handler, inspect)
    registered = handler
    EveryRegistry.add(handler, {
        ruleName = ruleName,
        inspect = inspect,
        hasState = function(stateName: string): boolean
            return stateSet.has(stateName)
        end,
        canChangeTo = function(stateName: string): boolean
            return Transitions.canChange(transitionRules, currentState(), stateName)
        end,
    })

    return handler
end
