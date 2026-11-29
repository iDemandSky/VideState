const TypedCore = require("../../packages/luau/TypedCore")
const Helper = require("../Helper")
const Markers = require("../Markers")

const function assertSchema(schema: unknown)
    local message = "expected a schema to give a default value"

    -- The table check comes first, because the parse check reads a field of the schema.
    assert(type(schema) == "table", message)

    local hasParse = type((schema :: { parse: unknown }).parse) == "function"

    assert(hasParse, message)
end

-- A copy of a table default with every nested table frozen, so no state can change the value that others share.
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

-- Gives a schema a default value. A state that leaves the field out gets a new source that holds the default, so the
-- value is never `nil`. The default is checked against the schema now, so a wrong one fails where it is written.
-- The metadata type of a schema with a default. The value is not used: it lets a rule's states type make the field optional.
export type DefaultMetadata = { hasDefault: true }

return function <T>(schema: TypedCore.Schema<T>, defaultValue: T): TypedCore.Schema<T, nil, DefaultMetadata>
    assertSchema(schema)

    if Markers.isOptional(schema) then
        error("withDefault cannot wrap an optional schema: optional allows nil, a default never leaves it nil", 2)
    end

    if Markers.hasDefault(schema) then
        error("withDefault cannot wrap a schema that already has a default", 2)
    end

    if type(defaultValue) == "function" then
        error("the default must be a plain value, not a Vide source", 2)
    end

    const result = schema.parse(defaultValue)

    if not result.ok then
        error(`the default does not match the schema:\n{TypedCore.parseIssue.formatIssues(result.issues)}`, 2)
    end

    const defaultSchema = Helper.createSchemaWithSource(
        "WithDefault",
        function(value: unknown): TypedCore.ParseResult<T>
            return schema.parse(value)
        end,
        schema.shape,
        schema.metadata
    )

    Markers.setDefault(defaultSchema, freezeDeep(result.value))

    return defaultSchema :: any
end
