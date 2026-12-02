const Vide = require("../packages/roblox/Vide")
const Dependencies = require("./Dependencies")
const Types = require("./Types")
const Validation = require("./Validation")
const Constants = require("./Constants")
const Handler = require("./Handler")
const StateSet = require("./Handler/StateSet")

const isTweenable = Dependencies.Core.internal.interpolate.isTweenable

-- The name a handler without a rule has in `everyHandler` errors and in the debug tools.
const LABEL = "VideState.handler"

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

-- Lists what does not match between the states, compared with the initial state. Nothing here stops the handler: a field that cannot tween switches at the start of a transition.
const function findProblems(
    states: { [string]: { [string]: () -> unknown } },
    initialState: string,
    fieldNames: { string }
): { string }
    const problems: { string } = {}
    const initialSources = states[initialState]
    const stateNames = sortedKeys(states)

    for _, fieldName in fieldNames do
        const initialValue = Vide.untrack(initialSources[fieldName])
        const initialType = typeof(initialValue)

        if not isSupported(initialValue) then
            table.insert(problems, `field "{fieldName}" holds a value of type {initialType} in state "{initialState}", which a transition cannot tween`)

            continue
        end

        const canTweenItself = isTweenable(initialValue, initialValue)

        for _, stateName in stateNames do
            const source = states[stateName][fieldName]
            const isInitial = stateName == initialState

            if isInitial or source == nil then
                continue
            end

            const value = Vide.untrack(source)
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
        const stateSources = states[stateName]

        for _, fieldName in fieldNames do
            if stateSources[fieldName] == nil then
                table.insert(problems, `state "{stateName}" has no source for field "{fieldName}", so it uses the one of state "{initialState}"`)
            end
        end

        for _, fieldName in sortedKeys(stateSources) do
            if initialSources[fieldName] == nil then
                table.insert(problems, `state "{stateName}" has a field "{fieldName}" that state "{initialState}" does not have, so it is ignored`)
            end
        end
    end

    return problems
end

-- Makes a handler without a rule. The fields come from the initial state, and the states are compared with it once, here: a mismatch is a warning, not an error. The state changes are not checked.
return function <States>(states: States, initialState: string, ...: never): Types.Handler<Types.ValuesOfStates<States>>
    if select("#", ...) > 0 then
        error("VideState.handler takes only the states and the initial state. Pass tweenDefault to onTransition or animate instead", 2)
    end

    if type(states) ~= "table" then
        error(`VideState.handler states must be a table, got {typeof(states)}`, 2)
    end

    Validation.stateName(initialState, "initial state name", 3)

    const given = states :: { [unknown]: unknown }
    local sourcesOf: { [string]: { [string]: () -> unknown } } = {}
    local stateCount = 0

    for stateName, sources in given do
        const name = Validation.stateName(stateName, "state name", 3)

        sourcesOf[name] = Validation.stateSources(name, sources, 3) :: any
        stateCount += 1
    end

    if stateCount < Constants.MIN_STATES then
        error(`VideState.handler requires at least {Constants.MIN_STATES} states`, 2)
    end

    const initialSources = sourcesOf[initialState]

    if initialSources == nil then
        error(`unknown initial state "{initialState}"`, 2)
    end

    const fieldNames = sortedKeys(initialSources)
    const problems = findProblems(sourcesOf, initialState, fieldNames)

    if #problems > 0 then
        warn(`VideState: the states given to VideState.handler do not match. The handler still works:\n- {table.concat(problems, "\n- ")}`)
    end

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
