const Types = require("../Types")
const Validation = require("../Validation")
const Handler = require("../Handler")
const StateSet = require("../Handler/StateSet")
const Info = require("../Info")
const Transitions = require("../Transitions")
const Dependencies = require("../Dependencies")
const Tags = require("./Tags")
const SchemaArgument = require("./SchemaArgument")

const Table = Dependencies.Schemas.table

export type RuleMetadata = Types.RuleMetadata<string>

-- Whether a value and every table inside it are frozen, so it can never change. A frozen table can hold one that is not, so every level is checked.
const function isFrozenAllTheWay(value: unknown): boolean
    if type(value) ~= "table" then
        return true
    end

    if not table.isfrozen(value :: any) then
        return false
    end

    for _, inner in value :: { [unknown]: unknown } do
        if not isFrozenAllTheWay(inner) then
            return false
        end
    end

    return true
end

-- A rule whose handlers take plain values in their states instead of Vide sources. Each handler's states are checked once,
-- when `new` runs, and never change after that, so `setState` does not check them again. A handler's `sources` follow its
-- active state like those of a dynamic rule, but cannot be written to.
-- `fieldSchema` is a schema made with `VideState.schemas.new`.
return function <Fields>(fieldSchema: { read _fields: Fields }, metadata: RuleMetadata)
    SchemaArgument.check(fieldSchema, "rules.static")

    const fields = fieldSchema._fields
    local schema = Table(fields)
    Validation.schema(schema)
    -- A mistake in the transitions is raised when the rule is made. Each handler checks them against its own states.
    Transitions.parse(metadata.allowedTransitions, metadata.allowedStateNames, "the rule")

    -- Checked here, so the error blames the call that makes the rule.
    if type(metadata) == "table" and Info.get(metadata.name) ~= nil then
        error(`Duplicate rule name: {metadata.name}`, 2)
    end

    Info.register(metadata)

    const ruleName = metadata.name
    const tags = Tags(ruleName)
    -- The checked states of each states table that is frozen all the way down, so handlers that share one table share one check. The keys are weak, so an entry goes away with its table. An entry never holds its table, because the values are copies.
    const checkedStates: { [unknown]: any } = setmetatable({}, { __mode = "k" }) :: any

    return table.freeze({
        _schema = schema,
        -- The fields of the rule's schema and its metadata. `VideState.rules.extendStatic` reads them.
        _fields = fields,
        _metadata = metadata,

        getTags = tags.getTags,
        hasTag = tags.hasTag,
        addTags = tags.addTags,
        removeTags = tags.removeTags,

        -- Whether the rule was made with `rules.static`.
        isStatic = function(): boolean
            return true
        end,

        -- Creates a handler from states of plain values. They are checked here, once, and cannot change afterwards.
        -- The states type comes from the fields, so a field with a default may be left out, and a table annotated with
        -- `VideState.StaticStates` is accepted.
        new = function(states: Types.StaticStates<{ read _fields: Fields }>, initialState: string, ...: never)
            if select("#", ...) > 0 then
                error("new takes only the states and the initial state", 2)
            end

            local stateSet = checkedStates[states]

            if stateSet == nil then
                stateSet = StateSet.fromValues(
                    schema,
                    fields :: any,
                    states,
                    metadata.allowedStateNames,
                    metadata.allowedTransitions
                )

                -- A table that is not frozen all the way down can change, so it is checked again for the next handler.
                if isFrozenAllTheWay(states) then
                    checkedStates[states] = stateSet
                end
            end

            return Handler(schema, stateSet, initialState, ruleName)
        end,
    })
end
