const CoreTable = require("../Core/Table")

return function <Fields>(fields: Fields)
    if type(fields) ~= "table" then
        error("expected a table of named field schemas", 2)
    end

    return CoreTable(fields, true)
end
