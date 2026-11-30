const CoreTable = require("../Core/Table")

return function <Fields>(fields: Fields)
    assert(type(fields) == "table", "expected a table of named field schemas")

    return CoreTable(fields, true)
end
