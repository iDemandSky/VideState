const WithDefault = require("../Primitives/WithDefault")
const Object = require("./Object")

-- Makes a new schema where the named fields have a default. `defaults` maps a field name to its default, and each named
-- field is wrapped as `withDefault` would. `schema` does not change.
return function <Fields>(schema: Object.RuleSchema<Fields>, defaults: { [string]: unknown }): Object.RuleSchema<Fields>
    Object.assertSchema(schema, "schema.withDefaults", 2)

    if type(defaults) ~= "table" then
        error(`schema.withDefaults expects a table of default values by field name, got {typeof(defaults)}`, 2)
    end

    const result = table.clone(schema._fields :: any) :: { [string]: unknown }
    local unknownNames: { string } = {}

    for fieldName, defaultValue in defaults do
        if type(fieldName) ~= "string" then
            error(`default names must be strings, got {typeof(fieldName)}`, 2)
        end

        const fieldSchema = result[fieldName]

        if fieldSchema == nil then
            table.insert(unknownNames, fieldName)
            continue
        end

        -- pcall adds the field name to the message, because WithDefault only sees one schema.
        const ok, wrapped = pcall(WithDefault :: any, fieldSchema, defaultValue)

        if not ok then
            error(`field "{fieldName}": {wrapped}`, 2)
        end

        result[fieldName] = wrapped
    end

    if #unknownNames > 0 then
        table.sort(unknownNames)

        error(`schema.withDefaults names fields that do not exist: {table.concat(unknownNames, ", ")}`, 2)
    end

    return Object.make(result) :: any
end
