const Types = require("./Types")
const Issue = require("./Issue")
const Schema = require("./Schema")
const Union = require("./Union")

-- Accepts only `nil`. Its message says "never", as Typed's did.
const none = Schema.create<<nil, nil, nil>>("none", function(value: any): (boolean, any)
    if value ~= nil then
        return Issue.fail("invalid_type", `expected never, got {typeof(value)}`)
    end

    return true, nil
end, nil, nil)

-- A schema that accepts `nil` or what `schema` accepts.
return function <S>(schema: S): Types.Schema<Types.infer<S>?>
    return Union(schema, none) :: any
end
