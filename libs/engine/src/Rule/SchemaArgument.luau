const Dependencies = require("../Dependencies")

const isSchema = Dependencies.Schemas.internal.isSchema

-- Raises an error unless `value` is a schema made with `VideState.schemas.new`, `schemas.extend`, or
-- `schemas.withDefaults`. `label` is the name of the function that takes it, and the error points at that function's
-- caller.
const function check(value: unknown, label: string)
    if isSchema(value) then
        return
    end

    if type(value) == "table" then
        error(`{label} expects a schema, not a table of fields. Wrap the fields with VideState.schemas.new(fields)`, 3)
    end

    error(`{label} expects a schema made with VideState.schemas.new, got {typeof(value)}`, 3)
end

return table.freeze({ check = check })
