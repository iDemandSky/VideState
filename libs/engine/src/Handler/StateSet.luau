const SchemaTypes = require("../../packages/roblox/Schemas")

const Types = require("../Types")
const Validation = require("../Validation")
const Transitions = require("../Transitions")
const Constants = require("../Constants")
const Dependencies = require("../Dependencies")

const Schemas = Dependencies.Schemas.internal
const untrack = require("../../packages/roblox/Vide").untrack
const makePlan = Dependencies.Core.internal.group.makePlan

type Sources<T> = Types.Sources<T>

-- The fields of a rule and the check of each, in the same order. A rule makes it once, and all of its handlers read their states with it.
export type FieldChecks = {
    read names: { string },
    read validators: { (value: any) -> (boolean, any) },
    read fields: { [string]: unknown },
}

-- Lists the fields of a rule with their checks.
const function fieldChecks(fields: { [string]: unknown }): FieldChecks
    const names: { string } = {}
    const validators: { (value: any) -> (boolean, any) } = {}

    for fieldName, fieldSchema in fields do
        table.insert(names, fieldName)
        table.insert(validators, Dependencies.Schemas.internal.validatorOf(fieldSchema))
    end

    return table.freeze({
        names = table.freeze(names),
        validators = table.freeze(validators),
        fields = fields,
    })
end

-- Where a handler gets the values of its states. A rule made with `rules.dynamic` builds one from the Vide sources it is
-- given, and reads them on every state change. A rule made with `rules.static` builds one from plain values, which are
-- checked once and frozen, so a state change reads them without checking them again.
export type StateSet<T> = {
    -- The state names, sorted.
    read names: { string },
    read has: (stateName: string) -> boolean,
    -- The checked values of a state, frozen. Raises an error for an unknown state.
    read read: (stateName: string) -> T,
    -- The values of a state without checking them, frozen. `setState` reads the state it leaves with it, because that state was checked when it was entered.
    read current: (stateName: string) -> T,
    -- The `sources` of one handler, which follow its active state.
    read makeSources: (currentState: () -> string) -> Sources<T>,
    read transitionRules: Transitions.Rules?,
    -- The plan of the tween between two states, made once and kept, or nil when the values of a state can change. A static rule's values never change, so its plans are kept.
    read planOf: ((fromState: string, toState: string) -> any)?,
    -- The shared sources of the defaults, by field name. Empty for a static rule.
    read defaults: { [string]: unknown },
}

const function sortedNames(states: { [string]: any }): { string }
    local names: { string } = {}

    for stateName in states do
        table.insert(names, stateName)
    end

    table.sort(names)

    return names
end

-- Checks every field of a state with the rule's checks. Returns nil when one fails, so the caller can read it again through the whole schema for the error.
const function readFields(checks: FieldChecks, stateSources: { [string]: () -> unknown }): { [string]: unknown }?
    const fieldNames = checks.names
    const validators = checks.validators
    const values: { [string]: unknown } = {}

    for index = 1, #fieldNames do
        const fieldName = fieldNames[index]
        const ok, value = validators[index](stateSources[fieldName])

        if not ok then
            return nil
        end

        values[fieldName] = value
    end

    return values
end

-- The current values of a state's sources, unchecked and frozen. Read untracked, so a `setState` inside an effect does not subscribe it.
const function readCurrent(checks: FieldChecks, stateSources: { [string]: () -> unknown }): { [string]: unknown }
    const values: { [string]: unknown } = {}

    for _, fieldName in checks.names do
        const source = stateSources[fieldName]

        if source ~= nil then
            values[fieldName] = untrack(source)
        end
    end

    return table.freeze(values)
end

-- The states of one handler of a rule made with `rules.dynamic`. Each field of a state is a Vide source.
const function fromSources<S>(
    schema: S,
    checks: FieldChecks,
    states: { [string]: Sources<SchemaTypes.Infer<S>> },
    initialState: string,
    allowedStateNames: { string }?,
    allowedTransitions: { [string]: { string } }?,
    defaultSources: { [string]: unknown }
): StateSet<SchemaTypes.Infer<S>>
    type Values = SchemaTypes.Infer<S>

    const validatedStates = Validation.states(schema, states, initialState, allowedStateNames)
    const initialSources = Validation.state(validatedStates, initialState, "initial") :: { [string]: unknown }
    const names = sortedNames(validatedStates)
    const sourcesOf = validatedStates :: { [string]: { [string]: () -> unknown } }

    -- A state is read field by field with the rule's checks. The schema of the whole table also rejects a source the rule has no field for, so a state with one is always read through it, and its error is the same. The table of such states is made only when there is one.
    local hasExtraSource: { [string]: boolean }? = nil

    for stateName, stateSources in sourcesOf do
        for fieldName in stateSources do
            if checks.fields[fieldName] == nil then
                if hasExtraSource == nil then
                    hasExtraSource = {}
                end

                (hasExtraSource :: { [string]: boolean })[stateName] = true
            end
        end
    end

    return table.freeze({
        names = table.freeze(names),
        has = function(stateName: string): boolean
            return validatedStates[stateName] ~= nil
        end,
        read = function(stateName: string): Values
            -- `setState` calls this, so the user's call is four levels up from a validation function.
            local stateSources = Validation.state(validatedStates, stateName, "selected", 4)

            const isPlain = hasExtraSource == nil or not hasExtraSource[stateName]

            if isPlain then
                -- A source that fails raises an error inside its check, so the whole read is protected, and a failure is read again below for the full message.
                const called, values = pcall(readFields, checks, stateSources :: any)

                if called and values ~= nil then
                    return table.freeze(values) :: any
                end
            end

            return table.freeze(Validation.parseState(schema, stateName, stateSources :: Sources<Values>, 4) :: any) :: any
        end,
        current = function(stateName: string): Values
            return readCurrent(checks, (validatedStates :: any)[stateName]) :: any
        end,
        makeSources = function(currentState: () -> string): Sources<Values>
            local derivedSources: { [string]: unknown } = {}
            -- Every state was checked to have every field, and `setState` only moves to a state that exists, so a read looks the source up directly.
            const lookup = validatedStates :: { [string]: { [string]: (...unknown) -> unknown } }

            for fieldName in initialSources do
                derivedSources[fieldName] = function(...)
                    -- A Vide source reads with no arguments and writes with one, so the call is forwarded as is.
                    return lookup[currentState()][fieldName](...)
                end
            end

            return table.freeze(derivedSources) :: Sources<Values>
        end,
        transitionRules = Transitions.parse(allowedTransitions, names, "the handler"),
        planOf = nil,
        defaults = if table.isfrozen(defaultSources) then defaultSources else table.freeze(table.clone(defaultSources)),
    })
end

-- A frozen copy of a value, with every nested table frozen too, so the values cannot change after they are checked.
const function freezeDeep(value: unknown): unknown
    if type(value) ~= "table" then
        return value
    end

    const copy = table.clone(value :: { [unknown]: unknown })

    for key, inner in copy do
        copy[key] = freezeDeep(inner)
    end

    return table.freeze(copy)
end

-- Freezes a table that nothing else holds, with every nested table frozen as a copy.
const function freezeOwned(value: { [unknown]: unknown }): { [unknown]: unknown }
    for key, inner in value do
        value[key] = freezeDeep(inner)
    end

    return table.freeze(value)
end

-- The states of a handler whose values are plain and frozen, so they never change: a rule made with `rules.static`, or `VideState.staticHandler`. Every state has every field in `fieldNames`. `kind` names the maker in the error for a write, such as "a static rule".
const function fromFrozenValues<Values>(
    values: { [string]: Values },
    fieldNames: { string },
    transitionRules: Transitions.Rules?,
    kind: string
): StateSet<Values>
    const names = sortedNames(values)
    -- The tween plans between the states, by target and then by start. Every handler that shares this state set shares them.
    const plans: { [string]: { [string]: any } } = {}

    return table.freeze({
        names = table.freeze(names),
        has = function(stateName: string): boolean
            return values[stateName] ~= nil
        end,
        read = function(stateName: string): Values
            const stateValues = values[stateName]

            -- `setState` calls this, so the user's call is three levels up.
            if stateValues == nil then
                error(`unknown state "{stateName}"`, 3)
            end

            return stateValues
        end,
        current = function(stateName: string): Values
            return values[stateName]
        end,
        makeSources = function(currentState: () -> string): Sources<Values>
            local readers: { [string]: unknown } = {}

            for _, fieldName in fieldNames do
                -- Reading `currentState` makes a binding follow the active state, as with a normal rule.
                readers[fieldName] = function(...)
                    if select("#", ...) > 0 then
                        error(`cannot write to "{fieldName}": the states of {kind} are fixed`, 2)
                    end

                    return (values[currentState()] :: any)[fieldName]
                end
            end

            return table.freeze(readers) :: Sources<Values>
        end,
        transitionRules = transitionRules,
        planOf = function(fromState: string, toState: string): any
            local byTarget = plans[toState]

            if byTarget == nil then
                byTarget = {}
                plans[toState] = byTarget
            end

            local plan = byTarget[fromState]

            if plan == nil then
                plan = makePlan(values[fromState], values[toState])
                byTarget[fromState] = plan
            end

            return plan
        end,
        defaults = table.freeze({}) :: { [string]: unknown },
    })
end

-- The states of one handler of a rule made with `rules.static`. Each field of a state is a plain value. They are checked
-- once, here, and frozen, so they never change. A field with a default that a state leaves out takes the default.
const function fromValues<S>(
    schema: S,
    fields: { [string]: unknown },
    states: unknown,
    allowedStateNames: { string }?,
    allowedTransitions: { [string]: { string } }?
): StateSet<SchemaTypes.Infer<S>>
    type Values = SchemaTypes.Infer<S>

    if type(states) ~= "table" then
        error("rule states must be a table", 3)
    end

    const validate = Schemas.validatorOf(Validation.schema(schema))
    local values: { [string]: Values } = {}
    local stateCount = 0

    for stateName, stateValues in states :: { [unknown]: unknown } do
        const name = Validation.stateName(stateName, "state name", 4)
        const isNotAllowed = allowedStateNames ~= nil and table.find(allowedStateNames, name) == nil

        if isNotAllowed then
            error(`state "{name}" is not in allowedStateNames`, 3)
        end

        if type(stateValues) ~= "table" then
            error(`state "{name}" must be a table of values`, 3)
        end

        const filled = table.clone(stateValues :: { [string]: unknown })

        for fieldName, value in filled do
            if type(value) == "function" then
                error(`state "{name}" field "{fieldName}" is a function. A static rule takes plain values, not Vide sources`, 3)
            end
        end

        for fieldName, fieldSchema in fields do
            if filled[fieldName] == nil and Schemas.hasDefault(fieldSchema) then
                filled[fieldName] = Schemas.getDefault(fieldSchema)
            end
        end

        const ok, result = validate(filled)

        if not ok then
            const issues = if #result > 0
                then Schemas.formatIssues(result)
                else "the schema rejected the state without a parse issue"

            error(`Invalid state "{name}":\n{issues}`, 3)
        end

        -- The parsed table is new, made by the check, so it is frozen in place and only its nested values are copied.
        values[name] = freezeOwned(result) :: Values
        stateCount += 1
    end

    if stateCount < Constants.MIN_STATES then
        error(`rule requires at least {Constants.MIN_STATES} states`, 3)
    end

    const fieldNames: { string } = {}

    for fieldName in fields do
        table.insert(fieldNames, fieldName)
    end

    return fromFrozenValues<<Values>>(values, fieldNames, Transitions.parse(allowedTransitions, sortedNames(values), "the handler"), "a static rule")
end

-- The states of a handler made with `VideState.handler`, without a rule. Each state has a Vide source for every field in `fieldNames`, and the caller has already filled in or dropped the fields that did not match. Nothing is checked: a state change reads the sources as they are.
const function fromUnchecked(states: { [string]: { [string]: () -> unknown } }, fieldNames: { string }): StateSet<{ [string]: unknown }>
    const names = sortedNames(states)
    const checks: FieldChecks = table.freeze({
        names = fieldNames,
        validators = table.freeze({}) :: { (value: any) -> (boolean, any) },
        fields = table.freeze({}) :: { [string]: unknown },
    })

    return table.freeze({
        names = table.freeze(names),
        has = function(stateName: string): boolean
            return states[stateName] ~= nil
        end,
        read = function(stateName: string): any
            const stateSources = states[stateName]

            -- `setState` calls this, so the user's call is three levels up.
            if stateSources == nil then
                error(`unknown state "{stateName}"`, 3)
            end

            return readCurrent(checks, stateSources)
        end,
        current = function(stateName: string): any
            return readCurrent(checks, states[stateName])
        end,
        makeSources = function(currentState: () -> string): any
            local derivedSources: { [string]: unknown } = {}
            const lookup = states :: { [string]: { [string]: (...unknown) -> unknown } }

            for _, fieldName in fieldNames do
                derivedSources[fieldName] = function(...)
                    -- A Vide source reads with no arguments and writes with one, so the call is forwarded as is.
                    return lookup[currentState()][fieldName](...)
                end
            end

            return table.freeze(derivedSources)
        end,
        transitionRules = nil,
        planOf = nil,
        defaults = table.freeze({}) :: { [string]: unknown },
    })
end

return table.freeze({
    fieldChecks = fieldChecks,
    fromSources = fromSources,
    fromValues = fromValues,
    fromFrozenValues = fromFrozenValues,
    fromUnchecked = fromUnchecked,
    freezeDeep = freezeDeep,
})
