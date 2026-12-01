const Types = require("../Core/Types")
const CoreUnion = require("../Core/Union")
const Helper = require("../Helper")

-- Whether a value looks like a schema. The builder raises the error itself: the compiler can inline a small local function, which would move the level an error inside it blames.
const function isSchema(schema: unknown): boolean
    -- The table check comes first, because the parse check reads a field of the schema.
    if type(schema) ~= "table" then
        return false
    end

    return type((schema :: { parse: unknown }).parse) == "function"
end

-- Accepts a value that either schema accepts. The first schema is tried first. More than two schemas are written by
-- nesting, such as `union(a, union(b, c))`.
return function <A, B>(first: Types.Schema<A>, second: Types.Schema<B>): Types.Schema<A | B>
    if not isSchema(first) then
        error("expected the first union schema to be a schema", 2)
    end

    if not isSchema(second) then
        error("expected the second union schema to be a schema", 2)
    end

    const unionSchema = CoreUnion(first, second) :: any

    -- Helper tracks Vide sources, so a source that holds a value of either schema is accepted here.
    return Helper.createSchemaWithSource<<A | B, nil, nil>>("Union", unionSchema._validate, nil, nil)
end
