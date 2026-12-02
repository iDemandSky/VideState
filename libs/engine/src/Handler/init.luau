const Vide = require("../packages/roblox/Vide")
const Schemas = require("../packages/roblox/Schemas")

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
const Follow = require("@self/Follow")
const Transition = require("@self/Transition")
const TransitionState = require("@self/Transition/State")
const Pause = require("@self/Pause")
const ScaleSpeed = require("@self/ScaleSpeed")
const Finish = require("@self/Finish")
const SetState = require("@self/SetState")
const StateSet = require("@self/StateSet")
const Scope = require("./Utils/Scope")

-- The transition features of a handler, made together the first time one of them is used.
-- The value type is `any`, because the sources type cannot be worked out from it. The public type of the handler carries the real one.
type Transitions = {
    finish: Finish.Finish,
    transition: Transition.Transition<any>,
    scaleSpeed: ScaleSpeed.ScaleSpeed,
    animate: any,
    progress: any,
}

-- The record of one handler. The handler table holds it under a private key, and every feature reads it. A feature is made the first time it is used, so a handler that only binds its sources and calls `setState` makes none of them. The record never holds the handler, because the registries key it by the handler with weak keys.
type Core = {
    ruleName: string,
    stateSet: any,
    currentState: Vide.Source<string>,
    transitionRules: Transitions.Rules?,
    sources: any,
    -- What the transitions share. It is small, and `setState` counts its changes in it even before a transition feature exists.
    state: TransitionState.State<any>,
    destroyed: boolean,
    -- The public functions made so far, by name.
    bound: { [string]: unknown },
    change: Change.Change<any>?,
    stateEvents: StateEvents.StateEvents?,
    pause: Pause.Pause?,
    transitions: Transitions?,
    sequence: Sequence.Sequence?,
    follow: Follow.Follow?,
}

-- The key of the record in a handler table. Only this module has it.
const CORE = newproxy(false)

-- The handler of each record, so `destroy` can leave the registry. Both sides are weak, so it keeps nothing alive.
const handlerOf: { [any]: any } = setmetatable({}, { __mode = "kv" }) :: any

const function ensureChange(core: Core): Change.Change<any>
    local change = core.change

    if change == nil then
        change = Change<<any>>()
        core.change = change

        if core.destroyed then
            (change :: Change.Change<any>).clear()
        end
    end

    return change :: Change.Change<any>
end

const function ensureStateEvents(core: Core): StateEvents.StateEvents
    local stateEvents = core.stateEvents

    if stateEvents == nil then
        stateEvents = StateEvents(core.stateSet.has)
        core.stateEvents = stateEvents

        if core.destroyed then
            (stateEvents :: StateEvents.StateEvents).clear()
        end
    end

    return stateEvents :: StateEvents.StateEvents
end

const function ensurePause(core: Core): Pause.Pause
    local pause = core.pause

    if pause == nil then
        pause = Pause(function(): number
            return TransitionState.getStartedAt(core.state)
        end)
        core.pause = pause

        if core.destroyed then
            (pause :: Pause.Pause).clear()
        end
    end

    return pause :: Pause.Pause
end

-- 0 holds every transition while the handler is paused.
const function getRate(core: Core): number
    const pause = core.pause

    if pause ~= nil and pause.isPaused() then
        return 0
    end

    const state = core.state

    return state.scale * state.baseScale * EveryScale.get()
end

const function ensureTransitions(core: Core): Transitions
    local transitions = core.transitions

    if transitions == nil then
        const state = core.state
        const finish = Finish<<any>>(state)
        -- The constructors are generic over the value type, which is `any` here, so they are called untyped.
        const transition: Transition.Transition<any> = (Transition :: any)(state, core.stateSet.names, function(): number
            return getRate(core)
        end, finish.settle)

        transitions = {
            finish = finish,
            transition = transition,
            scaleSpeed = ScaleSpeed<<any>>(state),
            animate = (Animate :: any)(transition.connectReader, core.sources),
            progress = (Progress :: any)(transition.connectReader),
        }
        core.transitions = transitions

        if core.destroyed then
            transition.stop()
            finish.clear()
        end
    end

    return transitions :: Transitions
end

-- How each public function is made from the record. Filled in below, because some of them call the functions above.
local METHODS: { [string]: (core: Core) -> any }

-- The public function with this name, made the first time it is read and kept in the record.
const function bound(core: Core, name: string): any
    const cache = core.bound :: { [string]: unknown }
    const existing = cache[name]

    if existing ~= nil then
        return existing
    end

    const make: ((core: Core) -> any)? = (METHODS :: any)[name]

    if make == nil then
        return nil
    end

    const made = make(core :: any)

    cache[name] = made

    return made
end

-- The reason the rule does not let the state change from `from` to `to`, or nil when it does.
const function checkChange(transitionRules: Transitions.Rules?, from: string, to: string): string?
    local isFree = from == to or Transitions.canChange(transitionRules, from, to)

    if isFree then
        return nil
    end

    return `cannot change state from "{from}" to "{to}". Allowed: {Transitions.describeAllowed(transitionRules :: Transitions.Rules, from)}`
end

const function ensureFollow(core: Core): Follow.Follow
    local follow = core.follow

    if follow == nil then
        const transitionRules = core.transitionRules

        follow = Follow({
            getState = function(): string
                return core.currentState()
            end,
            hasState = core.stateSet.has,
            checkChange = function(from: string, to: string): string?
                return checkChange(transitionRules, from, to)
            end,
            isDestroyed = function(): boolean
                return core.destroyed
            end,
            setState = function(stateName: string, options: Types.SetStateOptions?)
                bound(core, "setState")(stateName, options)
            end,
        })
        core.follow = follow
    end

    return follow :: Follow.Follow
end

const function ensureSequence(core: Core): Sequence.Sequence
    local sequence = core.sequence

    if sequence == nil then
        const transitionRules = core.transitionRules

        sequence = Sequence({
            getState = function(): string
                return core.currentState()
            end,
            hasState = core.stateSet.has,
            checkChange = function(from: string, to: string): string?
                return checkChange(transitionRules, from, to)
            end,
            isDestroyed = function(): boolean
                return core.destroyed
            end,
            setState = function(stateName: string, options: Types.SetStateOptions?)
                bound(core, "setState")(stateName, options)
            end,
            waitForFinish = ensureTransitions(core).finish.waitForFinish,
            getGeneration = function(): number
                return core.state.generation
            end,
            getRate = function(): number
                return getRate(core)
            end,
            setRound = function(round: number)
                core.state.round = round
            end,
        })
        core.sequence = sequence

        if core.destroyed then
            (sequence :: Sequence.Sequence).clear()
        end
    end

    return sequence :: Sequence.Sequence
end

-- Stops every transition and removes every listener. `setState` raises an error afterwards.
const function destroy(core: Core)
    if core.destroyed then
        return
    end

    core.destroyed = true

    const handler = handlerOf[core]

    if handler ~= nil then
        EveryRegistry.remove(handler)
    end

    const transitions = core.transitions

    if transitions ~= nil then
        transitions.transition.stop()
        transitions.finish.clear()
    else
        const state = core.state

        state.generation += 1
        state.currentTransition = nil
    end

    if core.follow ~= nil then
        core.follow.clear()
    end

    if core.sequence ~= nil then
        core.sequence.clear()
    end

    if core.change ~= nil then
        core.change.clear()
    end

    if core.stateEvents ~= nil then
        core.stateEvents.clear()
    end

    if core.pause ~= nil then
        core.pause.clear()
    end
end

-- What the debug tools and `everyHandler` show about a handler. The label is filled in by `debug.track`.
const function inspect(core: Core): Types.DebugSnapshot
    const state = core.state
    const running = state.currentTransition
    const isRunning = running ~= nil and running.pending > 0
    const pause = core.pause
    local connections = 0

    for _ in state.connections do
        connections += 1
    end

    return table.freeze({
        label = core.ruleName,
        rule = core.ruleName,
        state = core.currentState(),
        connections = connections,
        isRunning = isRunning,
        isPaused = pause ~= nil and pause.isPaused(),
        isDestroyed = core.destroyed,
        startedAt = state.startedAt,
    })
end

-- What `setState` asks the handler. Shared by every handler.
const HOOKS = table.freeze({
    isDestroyed = function(core: Core): boolean
        return core.destroyed
    end,
    needsValues = function(core: Core): boolean
        const change = core.change
        const hasChangeListeners = change ~= nil and change.hasListeners()
        const hasConnections = next(core.state.connections) ~= nil

        return hasChangeListeners or hasConnections
    end,
    emitStateEvents = function(core: Core, previousState: string, nextState: string)
        const stateEvents = core.stateEvents

        if stateEvents ~= nil then
            stateEvents.emit(previousState, nextState)
        end
    end,
    emitChange = function(core: Core, from: any, to: any)
        const change = core.change

        if change ~= nil then
            change.emit(from, to)
        end
    end,
    emitTransition = function(core: Core, from: any, to: any, instant: boolean, fromState: string, toState: string, delay: number)
        const transitions = core.transitions

        -- Without a connection the values are not read, so `to` stands in for `from`.
        if transitions ~= nil then
            transitions.transition.emit(if from == nil then to else from, to, instant, fromState, toState, delay)

            return
        end

        -- No transition feature exists yet, so no connection can receive it. This is what a transition with no connection does: it counts the change and ends at once.
        const state = core.state

        state.generation += 1
        state.startedAt = os.clock()
        state.scale = 1
        state.currentTransition = nil
    end,
})

METHODS = table.freeze({
    currentState = function(core: Core)
        return function(): string
            return core.currentState()
        end
    end,
    setState = function(core: Core)
        return (SetState :: any)(HOOKS, core)
    end,
    onChange = function(core: Core)
        return ensureChange(core).onChange
    end,
    onEnter = function(core: Core)
        return ensureStateEvents(core).onEnter
    end,
    onExit = function(core: Core)
        return ensureStateEvents(core).onExit
    end,
    onTransition = function(core: Core)
        return ensureTransitions(core).transition.onTransition
    end,
    animate = function(core: Core)
        return ensureTransitions(core).animate
    end,
    progress = function(core: Core)
        return ensureTransitions(core).progress
    end,
    playSequence = function(core: Core)
        return ensureSequence(core).playSequence
    end,
    follow = function(core: Core)
        return ensureFollow(core).follow
    end,
    pause = function(core: Core)
        return ensurePause(core).pause
    end,
    resume = function(core: Core)
        return ensurePause(core).resume
    end,
    onPause = function(core: Core)
        return ensurePause(core).onPause
    end,
    onResume = function(core: Core)
        return ensurePause(core).onResume
    end,
    scaleSpeed = function(core: Core)
        return ensureTransitions(core).scaleSpeed.scaleSpeed
    end,
    finish = function(core: Core)
        return ensureTransitions(core).finish.finish
    end,
    onFinish = function(core: Core)
        return ensureTransitions(core).finish.onFinish
    end,
    waitForFinish = function(core: Core)
        return ensureTransitions(core).finish.waitForFinish
    end,
    destroy = function(core: Core)
        return function()
            destroy(core)
        end
    end,
}) :: any

-- Every handler shares this metatable. A public function is made on its first read and kept in the record.
const HANDLER_METATABLE = table.freeze({
    __index = function(handler: any, key: unknown): any
        if type(key) ~= "string" then
            return nil
        end

        return bound(rawget(handler, CORE) :: Core, key)
    end,
})

DebugRegistry.setInspector(inspect :: any)
EveryRegistry.setReaders({
    inspect = inspect :: any,
    hasState = function(entry: any, stateName: string): boolean
        return (entry :: Core).stateSet.has(stateName)
    end,
    canChangeTo = function(entry: any, stateName: string): boolean
        const core = entry :: Core

        -- Untracked, so `everyHandler.setState` inside an effect does not subscribe it to every handler's state.
        return Transitions.canChange(core.transitionRules, Vide.untrack(core.currentState), stateName)
    end,
})

-- Creates a handler. Each feature lives in its own module and provides the functions listed here:
--   Change      onChange
--   StateEvents onEnter, onExit
--   Transition  onTransition
--   Animate     animate
--   Progress    progress
--   Sequence    playSequence
--   Follow      follow
--   Pause       pause, resume, onPause, onResume
--   ScaleSpeed scaleSpeed
--   Finish      finish, onFinish, waitForFinish
--   SetState    setState
-- `destroy` and the inspect function for the debug tools are defined here, because they read every feature.
return function <S>(
    _schema: S,
    stateSet: StateSet.StateSet<Schemas.Infer<S>>,
    initialState: string,
    ruleName: string
): Types.Handler<Schemas.Infer<S>>
    type Values = Schemas.Infer<S>

    if not stateSet.has(initialState) then
        error(`unknown initial state "{initialState}"`, 3)
    end

    const currentState = Vide.source(initialState)

    const core: Core = {
        ruleName = ruleName,
        stateSet = stateSet,
        currentState = currentState,
        transitionRules = stateSet.transitionRules,
        sources = stateSet.makeSources(currentState),
        state = TransitionState.create<<any>>(),
        destroyed = false,
        bound = {},
        change = nil,
        stateEvents = nil,
        pause = nil,
        transitions = nil,
        sequence = nil,
        follow = nil,
    }

    core.state.planOf = stateSet.planOf

    const handler = table.freeze(setmetatable({
        sources = core.sources,
        defaults = stateSet.defaults,
        [CORE] = core,
    }, HANDLER_METATABLE :: any))

    handlerOf[core] = handler
    DebugRegistry.register(handler, core)
    EveryRegistry.add(handler :: any, core)
    -- A handler made inside a Vide scope, such as a component, is destroyed with it. The cleanup holds the record, not the handler, so it adds no reference to the handler. Outside a scope, no cleanup function is made.
    if Scope.isInScope() then
        Scope.onCleanup(function()
            destroy(core)
        end)
    end

    return handler :: any
end
