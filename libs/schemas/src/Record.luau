const Typed = require("../packages/luau/Typed")
const FieldCheck = require("./Fields")

return function <Fields>(fields: Fields)
    const definitions = FieldCheck.check(fields, "record", 2)

    return Typed.table((table.clone(definitions) :: any) :: Fields, { strict = true })
end
