const Vide = require("../../packages/roblox/Vide")
const Dependencies = require("./Dependencies")
const Types = require("./Types")
const Validation = require("./Validation")
const Constants = require("./Constants")
const Handler = require("./Handler")
const StateSet = require("./Handler/StateSet")
const Frozen = require("./Utils/Frozen")

const isTweenable = Dependencies.Core.internal.interpolate.isTweenable

-- The names the handlers without a rule have in `everyHandler` errors and in the debug tools.
const LABEL = "VideState.handler"
const STATIC_LABEL = "VideState.staticHandler"

-- Value types that never tween but switch at the start of a transition, as a field of a rule does. `nil` is one, so a source may hold an optional value.
const SWITCHED_TYPES = table.freeze({
    ["nil"] = true,
    boolean = true,
    string = true,
    EnumItem = true,
} :: { [string]: boolean })

-- Whether a transition can use this value at all, by tweening it or by switching to it.
const function isSupported(value: unknown): boolean
    const switches = SWITCHED_TYPES[typeof(value)] == true

    return switches or isTweenable(value, value)
end

const function sortedKeys<V>(record: { [string]: V }): { string }
    const keys: { string } = {}

    for key in record do
        table.insert(keys, key)
    end

    table.sort(keys)

    return keys
end

-- Reads one field of one state for `findProblems`: whether the state has the field, and its value.
type ReadField = (stateName: string, fieldName: string) -> (boolean, unknown)

-- Lists what does not match between the states, compared with the initial state. Nothing here stops the handler: a field that cannot tween switches at the start of a transition. `noun` is what a state holds for a field, "source" or "value".
const function findProblems(
    states: { [string]: { [string]: unknown } },
    initialState: string,
    fieldNames: { string },
    readField: ReadField,
    noun: string
): { string }
    const problems: { string } = {}
    const initialFields = states[initialState]
    const stateNames = sortedKeys(states)

    for _, fieldName in fieldNames do
        const _, initialValue = readField(initialState, fieldName)
        const initialType = typeof(initialValue)

        if not isSupported(initialValue) then
            table.insert(problems, `field "{fieldName}" holds a value of type {initialType} in state "{initialState}", which a transition cannot tween`)

            continue
        end

        const canTweenItself = isTweenable(initialValue, initialValue)

        for _, stateName in stateNames do
            const isInitial = stateName == initialState
            const hasField, value = readField(stateName, fieldName)

            if isInitial or not hasField then
                continue
            end

            const valueType = typeof(value)
            const eitherIsNil = value == nil or initialValue == nil

            if valueType ~= initialType and not eitherIsNil then
                table.insert(problems, `field "{fieldName}" is of type {initialType} in state "{initialState}" but of type {valueType} in state "{stateName}", so it cannot tween between them`)
            elseif canTweenItself and not isTweenable(initialValue, value) then
                table.insert(problems, `field "{fieldName}" cannot tween from state "{initialState}" to state "{stateName}", such as sequences with different keypoint counts`)
            end
        end
    end

    for _, stateName in stateNames do
        const stateFields = states[stateName]

        for _, fieldName in fieldNames do
            if stateFields[fieldName] == nil then
                table.insert(problems, `state "{stateName}" has no {noun} for field "{fieldName}", so it uses the one of state "{initialState}"`)
            end
        end

        for _, fieldName in sortedKeys(stateFields) do
            if initialFields[fieldName] == nil then
                table.insert(problems, `state "{stateName}" has a field "{fieldName}" that state "{initialState}" does not have, so it is ignored`)
            end
        end
    end

    return problems
end

-- Warns once with every problem, if there is any.
const function warnProblems(label: string, problems: { string })
    if #problems > 0 then
        warn(`VideState: the states given to {label} do not match. The handler still works:\n- {table.concat(problems, "\n- ")}`)
    end
end

-- Checks one state and returns its fields. It is given the level that blames the user's call.
type CheckState = (stateName: string, state: unknown, level: number) -> { [string]: unknown }

-- Checks the table and the initial state that every handler without a rule takes, and returns the states by name, each checked by `checkState`. The user's call is three levels up from here, and four from a function this calls.
const function checkStates(
    label: string,
    states: unknown,
    initialState: string,
    checkState: CheckState
): { [string]: { [string]: unknown } }
    if type(states) ~= "table" then
        error(`{label} states must be a table, got {typeof(states)}`, 3)
    end

    Validation.stateName(initialState, "initial state name", 4)

    local checked: { [string]: { [string]: unknown } } = {}
    local stateCount = 0

    for stateName, state in states :: { [unknown]: unknown } do
        const name = Validation.stateName(stateName, "state name", 4)

        checked[name] = checkState(name, state, 4)
        stateCount += 1
    end

    if stateCount < Constants.MIN_STATES then
        error(`{label} requires at least {Constants.MIN_STATES} states`, 3)
    end

    if checked[initialState] == nil then
        error(`unknown initial state "{initialState}"`, 3)
    end

    return checked
end

-- Makes a handler without a rule. The fields come from the initial state, and the states are compared with it once, here: a mismatch is a warning, not an error. The state changes are not checked.
const function dynamicHandler<States>(states: States, initialState: string, ...: never): Types.Handler<Types.ValuesOfStates<States>>
    if select("#", ...) > 0 then
        error("VideState.handler takes only the states and the initial state. Pass tweenDefault to onTransition or animate instead", 2)
    end

    const sourcesOf = checkStates(LABEL, states, initialState, Validation.stateSources :: any) :: { [string]: { [string]: () -> unknown } }
    const initialSources = sourcesOf[initialState]
    const fieldNames = sortedKeys(initialSources)

    warnProblems(LABEL, findProblems(sourcesOf :: any, initialState, fieldNames, function(stateName, fieldName)
        const source = sourcesOf[stateName][fieldName]

        if source == nil then
            return false, nil
        end

        return true, Vide.untrack(source)
    end, "source"))

    -- Each state gets exactly the fields of the initial state, so a state change never reads a missing source. The caller's tables are not changed.
    local filled: { [string]: { [string]: () -> unknown } } = {}

    for stateName, stateSources in sourcesOf do
        local fields: { [string]: () -> unknown } = {}

        for _, fieldName in fieldNames do
            fields[fieldName] = stateSources[fieldName] or initialSources[fieldName]
        end

        filled[stateName] = table.freeze(fields)
    end

    return (Handler :: any)(nil, StateSet.fromUnchecked(filled, table.freeze(fieldNames)), initialState, LABEL) :: any
end

-- Checks one state of `VideState.staticHandler`: a table of plain values.
const function checkStaticState(stateName: string, state: unknown, level: number): { [string]: unknown }
    if type(state) ~= "table" then
        error(`state "{stateName}" must be a table of values`, level)
    end

    for fieldName, value in state :: { [unknown]: unknown } do
        if type(fieldName) ~= "string" then
            error(`state "{stateName}" field names must be strings, got {typeof(fieldName)}`, level)
        end

        if type(value) == "function" then
            error(`state "{stateName}" field "{fieldName}" is a function. {STATIC_LABEL} takes plain values, not Vide sources`, level)
        end
    end

    return state :: { [string]: unknown }
end

-- The state set of a static handler: the values of every state, with exactly the fields of the initial state, frozen all the way down. The caller's tables are not changed.
const function makeStaticSet(valuesOf: { [string]: { [string]: unknown } }, initialState: string): any
    const initialValues = valuesOf[initialState]
    const fieldNames = sortedKeys(initialValues)

    warnProblems(STATIC_LABEL, findProblems(valuesOf, initialState, fieldNames, function(stateName, fieldName)
        const value = valuesOf[stateName][fieldName]

        return value ~= nil, value
    end, "value"))

    local frozen: { [string]: { [string]: unknown } } = {}

    for stateName, stateValues in valuesOf do
        local fields: { [string]: unknown } = {}

        for _, fieldName in fieldNames do
            const value = stateValues[fieldName]

            fields[fieldName] = StateSet.freezeDeep(if value ~= nil then value else initialValues[fieldName])
        end

        frozen[stateName] = table.freeze(fields)
    end

    return StateSet.fromFrozenValues(frozen, table.freeze(fieldNames), nil, "a static handler")
end

-- The state sets of each states table that is frozen all the way down, by initial state, so handlers made from one shared table share one check, one warning, and one copy of the values. The keys are weak, so an entry goes away with its table, and an entry never holds its table, because the values are copies.
const sharedStatic: { [unknown]: { [string]: any } } = setmetatable({}, { __mode = "k" }) :: any

-- Makes a handler without a rule whose states hold plain values, which never change. The fields come from the initial state, and the states are compared with it once, here: a mismatch is a warning, not an error.
const function staticHandler<States>(states: States, initialState: string, ...: never): Types.Handler<Types.StaticValuesOfStates<States>>
    if select("#", ...) > 0 then
        error(`{STATIC_LABEL} takes only the states and the initial state. Pass tweenDefault to onTransition or animate instead`, 2)
    end

    const byInitial = sharedStatic[states]
    local stateSet = if byInitial == nil then nil else byInitial[initialState]

    if stateSet == nil then
        stateSet = makeStaticSet(checkStates(STATIC_LABEL, states, initialState, checkStaticState), initialState)

        -- A table that is not frozen all the way down can change, so it is checked again for the next handler.
        if Frozen.isFrozenAllTheWay(states) then
            local shared = byInitial

            if shared == nil then
                shared = {}
                sharedStatic[states] = shared
            end

            shared[initialState] = stateSet
        end
    end

    return (Handler :: any)(nil, stateSet, initialState, STATIC_LABEL) :: any
end

return table.freeze({
    dynamic = dynamicHandler,
    static = staticHandler,
})
