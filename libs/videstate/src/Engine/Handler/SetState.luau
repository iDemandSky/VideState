const Vide = require("../../../packages/roblox/Vide")

const Types = require("../Types")
const Validation = require("../Validation")
const ReducedMotion = require("../ReducedMotion")
const Transitions = require("../Transitions")
const StateSet = require("./StateSet")

-- Keys allowed in the options of `setState`.
const OPTION_KEYS: { [string]: boolean } = {
    instant = true,
    delay = true,
}

-- Validates the options of one `setState` call and returns whether it is instant and how long it waits. The error
-- level of 3 points at the user's call to `setState`.
const function parseOptions(options: unknown): (boolean, number)
    if options == nil then
        return false, 0
    end

    if typeof(options) ~= "table" then
        error("setState options must be a table", 3)
    end

    local fields = options :: { [any]: unknown }

    for key in fields do
        local isKnownKey = OPTION_KEYS[key :: any] == true

        if not isKnownKey then
            error("setState options has an unknown key " .. tostring(key), 3)
        end
    end

    local instant = fields.instant
    local delay = fields.delay

    if instant ~= nil and type(instant) ~= "boolean" then
        error("setState instant must be a boolean", 3)
    end

    if delay == nil then
        return instant == true, 0
    end

    if type(delay) ~= "number" then
        error("setState delay must be a finite non-negative number", 3)
    end

    local isNotNaN = delay == delay
    local isNotNegative = delay >= 0
    local isNotInfinite = delay ~= math.huge
    local isValid = isNotNaN and isNotNegative and isNotInfinite

    if not isValid then
        error("setState delay must be a finite non-negative number", 3)
    end

    return instant == true, delay
end

-- A frozen table of the values. A table that is frozen already is returned as it is.
const function freezeCopy<T>(values: T): T
    if table.isfrozen(values :: any) then
        return values
    end

    return table.freeze(table.clone(values :: { [string]: unknown })) :: T
end

-- What `setState` needs from the handler it belongs to. The handler passes one record, so `setState` is one closure.
export type Target<T> = {
    read stateSet: StateSet.StateSet<T>,
    read currentState: Vide.Source<string>,
    read transitionRules: Transitions.Rules?,
}

-- What `setState` asks the handler, shared by every handler. Each takes the handler's record.
export type Hooks<T, C> = {
    read isDestroyed: (target: C) -> boolean,
    -- Whether anything listens for the values of a change: an `onChange` listener or a transition connection.
    read needsValues: (target: C) -> boolean,
    read emitStateEvents: (target: C, previousState: string, nextState: string) -> (),
    read emitChange: (target: C, from: T, to: T) -> (),
    read emitTransition: (target: C, from: T?, to: T, instant: boolean, fromState: string, toState: string, delay: number) -> (),
}

-- Makes the `setState` of one handler. The hooks are shared, and `target` is the handler's record.
return function <T, C>(hooks: Hooks<T, C>, target: C & Target<T>)
    const stateSet = target.stateSet
    const currentState = target.currentState
    const transitionRules = target.transitionRules

    return function(stateName: string, options: Types.SetStateOptions?)
        if hooks.isDestroyed(target) then
            error("setState cannot be called after destroy", 2)
        end

        Validation.stateName(stateName, "state name", 3)

        -- With reduced motion on, every state change is instant, whatever the options say.
        local requestedInstant, delay = parseOptions(options)
        local instant = requestedInstant or ReducedMotion.get()
        -- Read untracked: a `setState` inside a Vide effect must not subscribe the effect to the state, or every later change would run the effect again.
        local currentStateName = Vide.untrack(currentState)

        -- A change to the active state does nothing, so its values are not read. For a dynamic rule a read checks every source.
        if currentStateName == stateName then
            return
        end

        local nextValues = stateSet.read(stateName)

        if not Transitions.canChange(transitionRules, currentStateName, stateName) then
            const rules = transitionRules :: Transitions.Rules

            error(
                `cannot change state from "{currentStateName}" to "{stateName}". Allowed: {Transitions.describeAllowed(rules, currentStateName)}`,
                2
            )
        end

        -- The values of the state being left are read only when something receives them. For a dynamic rule a read parses every source, so a handler that only binds its sources skips it.
        const needsValues = hooks.needsValues(target)
        local from: T? = nil

        if needsValues then
            from = stateSet.current(currentStateName)
        end

        currentState(stateName)

        -- The values of a static rule are already frozen and shared, so they are passed without a copy. Nothing reads them when nothing listens.
        local to = if needsValues then freezeCopy(nextValues) else nextValues

        -- The order is exit, enter, change, then the transition.
        hooks.emitStateEvents(target, currentStateName, stateName)

        -- An `onExit` or `onEnter` listener can connect a listener that receives this change, so the values are read now if they were skipped.
        if from == nil and hooks.needsValues(target) then
            from = stateSet.current(currentStateName)
            to = freezeCopy(nextValues)
        end

        if from ~= nil then
            hooks.emitChange(target, from :: T, to)
        end

        hooks.emitTransition(target, from, to, instant, currentStateName, stateName, delay)
    end
end
