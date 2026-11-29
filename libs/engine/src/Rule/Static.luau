const Types = require("../Types")
const Validation = require("../Validation")
const Handler = require("../Handler")
const StateSet = require("../Handler/StateSet")
const Info = require("../Info")
const Dependencies = require("../Dependencies")
const Tags = require("./Tags")

const Table = Dependencies.Schemas.table

export type StaticRuleMetadata = Types.StaticRuleMetadata<string>

-- A rule whose states are plain values, given once in `metadata.states` and shared by every handler. The states are
-- checked when the rule is made, so creating a handler and changing its state skip that work. A handler's `sources`
-- follow its active state like those of a normal rule, but cannot be written to.
return function <Fields>(fields: Fields, metadata: StaticRuleMetadata)
    if type(metadata) ~= "table" then
        error("staticRule expects metadata with a name and states", 2)
    end

    local schema = Table(fields)
    Validation.schema(schema)

    const stateSet = StateSet.fromValues(
        schema,
        fields :: any,
        metadata.states,
        metadata.allowedStateNames,
        metadata.allowedTransitions
    )

    -- The states are not part of the registered metadata, so `info` shows a static rule like any other.
    Info.register({
        name = metadata.name,
        description = metadata.description,
        tags = metadata.tags,
        allowedStateNames = metadata.allowedStateNames,
        allowedTransitions = metadata.allowedTransitions,
    })

    const ruleName = metadata.name
    const tags = Tags(ruleName)

    return table.freeze({
        _schema = schema,
        _fields = fields,
        _metadata = metadata,

        getTags = tags.getTags,
        hasTag = tags.hasTag,
        addTags = tags.addTags,
        removeTags = tags.removeTags,

        -- Whether the rule was made with `staticRule`.
        isStatic = function(): boolean
            return true
        end,

        -- Creates a handler that starts in `initialState`. The states come from the rule.
        new = function(initialState: string, ...: never)
            -- The type is checked first, so states passed as for a normal rule get the clearer message.
            if type(initialState) ~= "string" then
                error(`new of a static rule takes the initial state name, got {typeof(initialState)}. The states are in the rule's metadata`, 2)
            end

            if select("#", ...) > 0 then
                error("new of a static rule takes only the initial state. The states are in the rule's metadata", 2)
            end

            return Handler(schema, stateSet, initialState, ruleName)
        end,
    })
end
