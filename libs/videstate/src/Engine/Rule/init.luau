const Types = require("./Types")
const Validation = require("./Validation")
const Handler = require("./Handler")
const StateSet = require("./Handler/StateSet")
const Info = require("./Info")
const Dependencies = require("./Dependencies")
const Defaults = require("@self/Defaults")
const Tags = require("@self/Tags")
const SchemaArgument = require("@self/SchemaArgument")

const Table = Dependencies.Schemas.table
const Transitions = require("./Transitions")


export type RuleMetadata = Types.RuleMetadata<string>

-- A rule whose handlers take Vide sources in their states. `fieldSchema` is a schema made with `VideState.schemas.new`.
return function <Fields>(fieldSchema: { read _fields: Fields }, metadata: RuleMetadata)
    SchemaArgument.check(fieldSchema, "rules.dynamic")

    const fields = fieldSchema._fields
    local schema = Table(fields)
    Validation.schema(schema)
    -- A mistake in the transitions is raised when the rule is made. The handler checks them against its own states.
    Transitions.parse(metadata.allowedTransitions, metadata.allowedStateNames, "the rule")

    -- Checked here, so the error blames the call that makes the rule.
    if type(metadata) == "table" and Info.get(metadata.name) ~= nil then
        error(`Duplicate rule name: {metadata.name}`, 2)
    end

    Info.register(metadata)

    const ruleName = metadata.name
    const tags = Tags(ruleName)
    const hasDefaults = Defaults.hasAny(fields :: any)
    -- The fields and their checks, made once for every handler of the rule.
    const checks = StateSet.fieldChecks(fields :: any)
    const noDefaults: { [string]: unknown } = table.freeze({}) :: any

    return table.freeze({
        _schema = schema,
        -- The fields of the rule's schema and its metadata. `VideState.rules.extendDynamic` reads them.
        _fields = fields,
        _metadata = metadata,

        getTags = tags.getTags,
        hasTag = tags.hasTag,
        addTags = tags.addTags,
        removeTags = tags.removeTags,

        -- Whether the rule was made with `rules.static`. A rule made with `rules.dynamic` takes Vide sources in its states.
        isStatic = function(): boolean
            return false
        end,

        -- The states type comes from the fields, so a field with a default may be left out, and a table annotated with
        -- `VideState.DynamicStates` is accepted.
        new = function(states: Types.DynamicStates<{ read _fields: Fields }>, initialState: string, ...: never)
            -- The options of a handler were removed. Failing here is better than ignoring durations that were set.
            if select("#", ...) > 0 then
                error("new takes only the states and the initial state. Pass tweenDefault to onTransition or animate instead", 2)
            end

            local filled: unknown = states
            local defaultSources: { [string]: unknown } = noDefaults

            if hasDefaults then
                filled, defaultSources = Defaults.fill(fields :: any, states)
            end

            const stateSet = StateSet.fromSources(
                schema,
                checks,
                filled :: any,
                initialState,
                metadata.allowedStateNames,
                metadata.allowedTransitions,
                defaultSources
            )

            return Handler(schema, stateSet, initialState, ruleName)
        end,
    })
end
