
const Typed = require("../../packages/luau/Typed")
const TypedCore = require("../../packages/luau/TypedCore")
const Helper = require("../Helper")
const Markers = require("../Markers")

return function <T>(schema: TypedCore.Schema<T>): TypedCore.Schema<T?>
    local message = "expected a schema to make optional"

    -- The table check comes first, because the parse check reads a field of the schema.
    assert(type(schema) == "table", message)

    local hasParse = type(schema.parse) == "function"

    assert(hasParse, message)

    const optionalSchema = Typed.optional(schema)

    -- Helper tracks Vide sources, so a source that reads nil is accepted here.
    const result = Helper.createSchemaWithSource(
        "Optional",
        function(value: unknown): TypedCore.ParseResult<T?>
            return optionalSchema.parse(value)
        end,
        nil,
        nil
    )

    Markers.markOptional(result)

    return result
end

