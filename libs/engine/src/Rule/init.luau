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

type Infer<S> = Types.Infer<S>
type States<S> = { [string]: Types.Sources<Infer<S>> }

export type RuleMetadata = Types.RuleMetadata<string>

-- A rule whose handlers take Vide sources in their states. `fieldSchema` is a schema made with `VideState.schema.new`.
return function <Fields>(fieldSchema: { read _fields: Fields }, metadata: RuleMetadata)
    SchemaArgument.check(fieldSchema, "dynamicRule")

    const fields = fieldSchema._fields
    local schema = Table(fields)
    Validation.schema(schema)
    -- A mistake in the transitions is raised when the rule is made. The handler checks them against its own states.
    Transitions.parse(metadata.allowedTransitions, metadata.allowedStateNames, "the rule")
    Info.register(metadata)

    const ruleName = metadata.name
    const tags = Tags(ruleName)

    return table.freeze({
        _schema = schema,
        -- The fields of the rule's schema and its metadata. `VideState.extend` reads them.
        _fields = fields,
        _metadata = metadata,

        getTags = tags.getTags,
        hasTag = tags.hasTag,
        addTags = tags.addTags,
        removeTags = tags.removeTags,

        -- Whether the rule was made with `staticRule`. A rule made with `rule` takes Vide sources in its states.
        isStatic = function(): boolean
            return false
        end,

        new = function(states: States<typeof(schema)>, initialState: string, ...: never)
            -- The options of a handler were removed. Failing here is better than ignoring durations that were set.
            if select("#", ...) > 0 then
                error("new takes only the states and the initial state. Pass tweenDefault to onTransition or animate instead", 2)
            end

            const filled, defaultSources = Defaults.fill(fields :: any, states)
            const stateSet = StateSet.fromSources(
                schema,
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
