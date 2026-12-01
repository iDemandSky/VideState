const Object = require("./Object")

-- Makes a new schema with every field of `base` and the fields given here. A field that `base` already has raises an
-- error, because a schema that changes under the same name would break the states written for the base. `base` does
-- not change.
return function <Base, Extra>(base: Base, fields: Extra): Object.ExtendedSchema<Base, Extra>
    Object.assertSchema(base, "schemas.extend", 2)

    const extra = Object.checkFields(fields, "schemas.extend", 2)
    const merged = table.clone((base :: any)._fields) :: { [string]: unknown }
    local repeated: { string } = {}

    for fieldName, fieldSchema in extra do
        if merged[fieldName] ~= nil then
            table.insert(repeated, fieldName)

            continue
        end

        merged[fieldName] = fieldSchema
    end

    if #repeated > 0 then
        table.sort(repeated)

        error(`schemas.extend cannot redefine fields of the base schema: {table.concat(repeated, ", ")}`, 2)
    end

    return Object.make(merged) :: any
end
