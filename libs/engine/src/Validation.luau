const Schemas = require("../packages/roblox/Schemas")
const Vide = require("../packages/roblox/Vide")
const Constants = require("./Constants")

local validation = {}

type Source<T> = Vide.Source<T>

type function sourceRecord(value_type: type)
    assert(value_type:is("table"), "rule schemas must infer a table of named values")

    local source_type = types.newtable()

    for key, property in value_type:properties() do
        if property.read then
            source_type:setproperty(key, Source(property.read))
        end
    end

    return source_type
end

-- The same record with every property optional, for the sources of the fields that have a default.
type function partialSourceRecord(value_type: type)
    assert(value_type:is("table"), "rule schemas must infer a table of named values")

    local source_type = types.newtable()

    for key, property in value_type:properties() do
        if property.read then
            source_type:setproperty(key, types.unionof(Source(property.read), types.singleton(nil)))
        end
    end

    return source_type
end

-- The type of the states that `new` takes, read from the fields of a rule: a table keyed by state name, where each state
-- has every field of the rule. A field whose schema has `hasDefault` in its metadata, from `withDefault` or
-- `schemas.withDefaults`, may be left out. With `wrap` set to `true` each value is a Vide source, for a dynamic rule.
-- It is meant for annotating a table of states, because Luau's new solver does not check a table literal passed straight
-- to a parameter of this shape. `names` is `string` for any state names, or a string literal or a union of them for a table where each of those states is required.
type function statesRecord(rule: type, wrap: type, names: type)
    assert(rule:is("table"), "the states type expects a rule")

    local fields = rule:readproperty(types.singleton("_fields"))

    assert(fields ~= nil and fields:is("table"), "the states type expects a rule made with rules.dynamic or rules.static")

    local isDynamic = wrap:is("singleton") and wrap:value() == true
    local record = types.newtable()

    for key, property in fields:properties() do
        local schema = property.read

        if schema == nil or not schema:is("table") then
            continue
        end

        local inferred = schema:readproperty(types.singleton("infer"))

        if inferred == nil then
            continue
        end

        local metadata = schema:readproperty(types.singleton("metadata"))
        local hasDefault = metadata ~= nil and metadata:is("table") and metadata:readproperty(types.singleton("hasDefault")) ~= nil
        local value = if isDynamic then Source(inferred) else inferred

        record:setproperty(key, if hasDefault then types.optional(value) else value)
    end

    -- The literal names, when `names` lists them. Any other type, such as `string`, keeps a table keyed by any name.
    local literals = {}

    if names:is("singleton") then
        table.insert(literals, names)
    elseif names:is("union") then
        for _, component in names:components() do
            if not component:is("singleton") then
                literals = {}

                break
            end

            table.insert(literals, component)
        end
    end

    if #literals == 0 then
        return types.newtable(nil, { index = types.string, readresult = record, writeresult = record })
    end

    -- The names are required properties. The indexer stays, so the table is still accepted where any state names are, such as by `new`. A misspelt name is still caught, because the name it should have been is missing.
    local states = types.newtable(nil, { index = types.string, readresult = record, writeresult = record })

    for _, name in literals do
        assert(type(name:value()) == "string", "the state names must be strings")
        states:setproperty(name, record)
    end

    return states
end

-- The values of a table of states made of Vide sources, for `VideState.handler`: one property per field of a state, with the type its source holds. The fields are read from the states' indexer, as `HandlerStates` gives, or else from the first named state.
type function valuesOfStates(states: type)
    assert(states:is("table"), "VideState.handler expects a table of states")

    local record: type? = nil
    local indexer = states:indexer()

    if indexer ~= nil then
        record = indexer.readresult
    end

    if record == nil then
        for _, property in states:properties() do
            record = property.read

            break
        end
    end

    assert(record ~= nil and record:is("table"), "VideState.handler expects every state to be a table of Vide sources")

    local values = types.newtable()

    for key, property in record:properties() do
        local fieldType = property.read

        if fieldType == nil then
            continue
        end

        -- A Vide source is `(() -> T) & ((value: T) -> T)`, so the value type is the return of the part that takes nothing.
        local candidates = if fieldType:is("intersection") then fieldType:components() else { fieldType }
        local value: type = types.unknown

        for _, candidate in candidates do
            if not candidate:is("function") then
                continue
            end

            local parameters = candidate:parameters()
            local takesNothing = (parameters.head == nil or #parameters.head == 0) and parameters.tail == nil
            local returned = candidate:returns().head

            if takesNothing and returned ~= nil and returned[1] ~= nil then
                value = returned[1]
            end
        end

        values:setproperty(key, value)
    end

    return values
end

-- The states of `VideState.handler` for the value record `values`: a table keyed by state name, where each state has a Vide source for every field. `names` works as in `statesRecord`.
type function handlerStatesRecord(values: type, names: type)
    assert(values:is("table"), "HandlerStates expects a table of named values")

    local record = types.newtable()

    for key, property in values:properties() do
        if property.read then
            record:setproperty(key, Source(property.read))
        end
    end

    local states = types.newtable(nil, { index = types.string, readresult = record, writeresult = record })

    if names:is("singleton") then
        states:setproperty(names, record)
    elseif names:is("union") then
        for _, component in names:components() do
            if component:is("singleton") then
                states:setproperty(component, record)
            end
        end
    end

    return states
end

-- The values of a table of states made of plain values, for `VideState.staticHandler`: one property per field of a state, with the type of its value. A literal such as `"Play"` or `true` is widened to `string` or `boolean`, so every state can hold another value of that type. The fields are read from the states' indexer, as `StaticHandlerStates` gives, or else from the first named state.
type function staticValuesOfStates(states: type)
    assert(states:is("table"), "VideState.staticHandler expects a table of states")

    local record: type? = nil
    local indexer = states:indexer()

    if indexer ~= nil then
        record = indexer.readresult
    end

    if record == nil then
        for _, property in states:properties() do
            record = property.read

            break
        end
    end

    assert(record ~= nil and record:is("table"), "VideState.staticHandler expects every state to be a table of values")

    local values = types.newtable()

    for key, property in record:properties() do
        local fieldType = property.read

        if fieldType == nil then
            continue
        end

        if fieldType:is("singleton") then
            fieldType = if type(fieldType:value()) == "string" then types.string else types.boolean
        end

        values:setproperty(key, fieldType)
    end

    return values
end

-- The states of `VideState.staticHandler` for the value record `values`: a table keyed by state name, where each state has a value for every field. `names` works as in `statesRecord`.
type function staticHandlerStatesRecord(values: type, names: type)
    assert(values:is("table"), "StaticHandlerStates expects a table of named values")

    local record = types.newtable()

    for key, property in values:properties() do
        if property.read then
            record:setproperty(key, property.read)
        end
    end

    local states = types.newtable(nil, { index = types.string, readresult = record, writeresult = record })

    if names:is("singleton") then
        states:setproperty(names, record)
    elseif names:is("union") then
        for _, component in names:components() do
            if component:is("singleton") then
                states:setproperty(component, record)
            end
        end
    end

    return states
end

export type Sources<T> = sourceRecord<T>
export type ValuesOfStates<States> = valuesOfStates<States>
export type HandlerStates<T, Names = string> = handlerStatesRecord<T, Names>
export type StaticValuesOfStates<States> = staticValuesOfStates<States>
export type StaticHandlerStates<T, Names = string> = staticHandlerStatesRecord<T, Names>
export type DefaultSources<T> = partialSourceRecord<T>
export type DynamicStates<R, Names = string> = statesRecord<R, true, Names>
export type StaticStates<R, Names = string> = statesRecord<R, false, Names>

function validation.schema<S>(schema: S): Schemas.SchemaFromGeneric<S>
    local validator: Schemas.SchemaFromGeneric<S> = schema

    local message = "rule expects a schema"

    -- The table check comes first, because the parse check reads a field of the validator.
    if type(validator) ~= "table" then
        error(message, 2)
    end

    local hasParse = type(validator.parse) == "function"

    if not hasParse then
        error(message, 2)
    end

    return validator
end

-- `level` is the `error` level that blames the user's call. It defaults to the caller of this function.
function validation.stateName(stateName: unknown, context: string, level: number?): string
    if type(stateName) ~= "string" then
        error(`{context} must be a string, got {typeof(stateName)}`, level or 2)
    end

    return stateName
end

function validation.stateSources(stateName: string, sources: unknown, level: number?): { [string]: unknown }
    if type(sources) ~= "table" then
        error(`state "{stateName}" must be a table of sources`, level or 2)
    end

    local record = sources :: { [string]: unknown }
    for fieldName, source in record do
        if type(source) ~= "function" then
            error(`state "{stateName}" field "{fieldName}" must be a Vide source`, level or 2)
        end
    end

    return record
end

function validation.parseState<S>(
    schema: S,
    stateName: string,
    sources: Sources<Schemas.Infer<S>>,
    level: number?
): Schemas.Infer<S>
    const blame = level or 3
    -- The check itself, so a state that passes allocates only its table of values.
    local validate = Schemas.internal.validatorOf(validation.schema(schema))

    -- The schemas read each source untracked, so no reactive scope is needed. pcall adds the state name to the error.
    local called, ok, result = pcall(validate, sources)

    if not called then
        error(`Invalid state "{stateName}":\n{ok}`, blame)
    end

    if not ok then
        local issues = if #result > 0
            then Schemas.internal.formatIssues(result)
            else "the schema rejected the state without a parse issue"

        error(`Invalid state "{stateName}":\n{issues}`, blame)
    end

    if type(result) ~= "table" then
        error(`Invalid state "{stateName}": schema must produce a table of named values`, blame)
    end

    return result
end

function validation.states<S>(
    schema: S,
    states: { [string]: Sources<Schemas.Infer<S>> },
    initialState: string,
    allowedStateNames: { string }?
): { [string]: Sources<Schemas.Infer<S>> }
    -- `new` calls the state set, which calls this, so the user's call is four levels up from here and five from a function this calls.
    const here = 4
    const below = 5

    if type(states) ~= "table" then
        error("rule states must be a table", here)
    end

    validation.stateName(initialState, "initial state name", below)

    local validatedStates: { [string]: Sources<Schemas.Infer<S>> } = {}
    local stateCount = 0

    for stateName, sources in states do
        validation.stateName(stateName, "state name", below)

        local isNotAllowed = allowedStateNames ~= nil and not table.find(allowedStateNames, stateName)

        if isNotAllowed then
            error(`state "{stateName}" is not in allowedStateNames`, here)
        end

        local stateSources = validation.stateSources(stateName, sources, below)
        validatedStates[stateName] = table.freeze(table.clone(stateSources)) :: Sources<Schemas.Infer<S>>
        stateCount += 1
    end

    if stateCount < Constants.MIN_STATES then
        error(`rule requires at least {Constants.MIN_STATES} states`, here)
    end

    local initialSources =
        validation.state(validatedStates, initialState, "initial", below) :: { [string]: unknown }

    for stateName, sources in validatedStates do
        local fields = sources :: { [string]: unknown }

        for fieldName in initialSources do
            if fields[fieldName] == nil then
                error(`state "{stateName}" is missing source for field "{fieldName}"`, here)
            end
        end
    end

    for stateName, sources in validatedStates do
        validation.parseState(schema, stateName, sources, below)
    end

    return validatedStates
end

function validation.state(
    statesValue: unknown,
    stateName: string,
    context: string,
    level: number?
): unknown
    if type(statesValue) ~= "table" then
        error("validated states must be a table", level or 2)
    end

    local states = statesValue :: { [string]: unknown }
    local values = states[stateName]
    if values == nil then
        if context == "initial" then
            error(`unknown initial state "{stateName}"`, level or 2)
        end

        error(`unknown state "{stateName}"`, level or 2)
    end

    return values
end

return table.freeze(validation)
