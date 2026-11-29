const TypedCore = require("../packages/luau/TypedCore")

-- Checks a table of named field schemas, as `record` and `schemas.new` take it. `level` is passed to `error`, so the
-- message points at the caller's call.
const function check(fields: unknown, label: string, level: number): { [string]: TypedCore.UnknownSchema }
    if type(fields) ~= "table" then
        error(`{label} expects a table of field schemas, got {typeof(fields)}`, level + 1)
    end

    const definitions = fields :: { [unknown]: unknown }

    for name, schema in definitions do
        if type(name) ~= "string" then
            error(`{label} expects string field names, got {typeof(name)}`, level + 1)
        end

        const message = `{label} expects a schema for field "{name}"`

        -- The table check comes first, because the other checks read fields of the schema.
        if type(schema) ~= "table" then
            error(message, level + 1)
        end

        const candidate = schema :: { [string]: unknown }
        const hasType = type(candidate.type) == "string"
        const hasParse = type(candidate.parse) == "function"
        const hasUnwrapParse = type(candidate.unwrapParse) == "function"
        const hasCast = type(candidate.cast) == "function"
        const isFieldSchema = hasType and hasParse and hasUnwrapParse and hasCast

        if not isFieldSchema then
            error(message, level + 1)
        end
    end

    return definitions :: any
end

return table.freeze({ check = check })
