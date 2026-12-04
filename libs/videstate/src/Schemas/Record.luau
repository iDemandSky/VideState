const CoreTable = require("./Core/Table")
const FieldCheck = require("./Fields")

return function <Fields>(fields: Fields)
    const definitions = FieldCheck.check(fields, "record", 2)

    return CoreTable((table.clone(definitions) :: any) :: Fields, true)
end
