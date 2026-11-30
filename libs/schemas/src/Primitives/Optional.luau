const Types = require("../Core/Types")
const CoreOptional = require("../Core/Optional")
const Helper = require("../Helper")
const Markers = require("../Markers")

return function <T>(schema: Types.Schema<T>): Types.Schema<T?>
    local message = "expected a schema to make optional"

    -- The table check comes first, because the parse check reads a field of the schema.
    assert(type(schema) == "table", message)

    local hasParse = type(schema.parse) == "function"

    assert(hasParse, message)

    const optionalSchema = CoreOptional(schema) :: any

    -- Helper tracks Vide sources, so a source that reads nil is accepted here.
    const result = Helper.createSchemaWithSource<<T?, nil, nil>>("Optional", optionalSchema._validate, nil, nil)

    Markers.markOptional(result)

    return result
end
