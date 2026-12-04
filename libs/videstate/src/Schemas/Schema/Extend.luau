const Object = require("./Object")

-- Makes a new schema with every field of `base` and the fields given here, either a table of field schemas or another schema made with `schemas.new`. A field that `base` already has raises an error, because a schema that changes under the same name would break the states written for the base. Neither argument changes.
return function <Base, Extra>(base: Base, fields: Extra): Object.ExtendedSchema<Base, Extra>
    Object.assertSchema(base, "schemas.extend", 2)

    -- The fields of a schema were checked when it was made.
    const extra = if Object.isSchema(fields)
        then (fields :: any)._fields :: { [string]: unknown }
        else Object.checkFields(fields, "schemas.extend", 2)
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
