const Types = require("../Core/Types")
const CoreUnion = require("../Core/Union")
const Helper = require("../Helper")

const function assertSchema(schema: unknown, name: string)
    local message = `expected {name} to be a schema`

    -- The table check comes first, because the parse check reads a field of the schema.
    assert(type(schema) == "table", message)

    local hasParse = type((schema :: { parse: unknown }).parse) == "function"

    assert(hasParse, message)
end

-- Accepts a value that either schema accepts. The first schema is tried first. More than two schemas are written by
-- nesting, such as `union(a, union(b, c))`.
return function <A, B>(first: Types.Schema<A>, second: Types.Schema<B>): Types.Schema<A | B>
    assertSchema(first, "the first union schema")
    assertSchema(second, "the second union schema")

    const unionSchema = CoreUnion(first, second) :: any

    -- Helper tracks Vide sources, so a source that holds a value of either schema is accepted here.
    return Helper.createSchemaWithSource<<A | B, nil, nil>>("Union", unionSchema._validate, nil, nil)
end
