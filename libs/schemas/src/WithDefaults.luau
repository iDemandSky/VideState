const WithDefault = require("./Primitives/WithDefault")

-- Gives a default to many fields of a rule at once. `defaults` maps a field name to its default, and each named field
-- is wrapped as `withDefault` would. The table of fields is not changed: the result is a new frozen table.
return function <Fields>(fields: Fields, defaults: { [string]: unknown }): Fields
    assert(type(fields) == "table", "expected a table of named field schemas")
    assert(type(defaults) == "table", "expected a table of default values by field name")

    const source = fields :: { [string]: unknown }
    const result = table.clone(source)
    local unknownNames: { string } = {}

    for fieldName, defaultValue in defaults do
        if type(fieldName) ~= "string" then
            error(`default names must be strings, got {typeof(fieldName)}`, 2)
        end

        const schema = source[fieldName]

        if schema == nil then
            table.insert(unknownNames, fieldName)
            continue
        end

        -- pcall adds the field name to the message, because WithDefault only sees one schema.
        const ok, wrapped = pcall(WithDefault :: any, schema, defaultValue)

        if not ok then
            error(`field "{fieldName}": {wrapped}`, 2)
        end

        result[fieldName] = wrapped
    end

    if #unknownNames > 0 then
        table.sort(unknownNames)

        error(`withDefaults names fields that do not exist: {table.concat(unknownNames, ", ")}`, 2)
    end

    return table.freeze(result) :: any
end
