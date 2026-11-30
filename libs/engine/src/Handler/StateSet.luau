const SchemaTypes = require("../../packages/roblox/Schemas")

const Types = require("../Types")
const Validation = require("../Validation")
const Transitions = require("../Transitions")
const Constants = require("../Constants")
const Dependencies = require("../Dependencies")

const Schemas = Dependencies.Schemas.internal

type Sources<T> = Types.Sources<T>

-- Where a handler gets the values of its states. A rule made with `rules.dynamic` builds one from the Vide sources it is
-- given, and reads them on every state change. A rule made with `rules.static` builds one from plain values, which are
-- checked once and frozen, so a state change reads them without checking them again.
export type StateSet<T> = {
    -- The state names, sorted.
    read names: { string },
    read has: (stateName: string) -> boolean,
    -- The checked values of a state. Raises an error for an unknown state.
    read read: (stateName: string) -> T,
    -- The `sources` of one handler, which follow its active state.
    read makeSources: (currentState: () -> string) -> Sources<T>,
    read transitionRules: Transitions.Rules?,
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

-- The states of one handler of a rule made with `rules.dynamic`. Each field of a state is a Vide source.
const function fromSources<S>(
    schema: S,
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

    return table.freeze({
        names = table.freeze(names),
        has = function(stateName: string): boolean
            return validatedStates[stateName] ~= nil
        end,
        read = function(stateName: string): Values
            local stateSources = Validation.state(validatedStates, stateName, "selected")

            return Validation.parseState(schema, stateName, stateSources :: Sources<Values>)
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
        const name = Validation.stateName(stateName, "state name")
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

    const names = sortedNames(values)
    const fieldNames: { string } = {}

    for fieldName in fields do
        table.insert(fieldNames, fieldName)
    end

    return table.freeze({
        names = table.freeze(names),
        has = function(stateName: string): boolean
            return values[stateName] ~= nil
        end,
        read = function(stateName: string): Values
            const stateValues = values[stateName]

            if stateValues == nil then
                error(`unknown state "{stateName}"`, 2)
            end

            return stateValues
        end,
        makeSources = function(currentState: () -> string): Sources<Values>
            local readers: { [string]: unknown } = {}

            for _, fieldName in fieldNames do
                -- Reading `currentState` makes a binding follow the active state, as with a normal rule.
                readers[fieldName] = function(...)
                    if select("#", ...) > 0 then
                        error(`cannot write to "{fieldName}": the states of a static rule are fixed`, 2)
                    end

                    return (values[currentState()] :: any)[fieldName]
                end
            end

            return table.freeze(readers) :: Sources<Values>
        end,
        transitionRules = Transitions.parse(allowedTransitions, names, "the handler"),
        defaults = table.freeze({}) :: { [string]: unknown },
    })
end

return table.freeze({
    fromSources = fromSources,
    fromValues = fromValues,
})
