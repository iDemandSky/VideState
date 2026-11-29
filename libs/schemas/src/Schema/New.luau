const Object = require("./Object")

-- Makes a schema from a table of named field builders. The fields are checked now, once, and copied, so a later change
-- to the table does not reach the schema.
return function <Fields>(fields: Fields): Object.RuleSchema<Fields>
    Object.checkFields(fields, "schemas.new", 2)

    return Object.make(fields)
end
