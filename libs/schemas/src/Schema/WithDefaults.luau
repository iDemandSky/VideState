const WithDefault = require("../Primitives/WithDefault")
const Object = require("./Object")

-- The schema type with `hasDefault` in the metadata of every field that `defaults` names, so a rule's states type lets
-- a state leave those fields out. The other fields keep their types.
type function defaultedSchema(fields: type, defaults: type)
    assert(fields:is("table"), "schemas.withDefaults expects a schema made with schemas.new")
    assert(defaults:is("table"), "schemas.withDefaults expects a table of default values by field name")

    local marked = types.newtable()

    for key, property in fields:properties() do
        local schema = property.read

        if schema == nil then
            continue
        end

        local isNamed = defaults:readproperty(key) ~= nil

        if not isNamed or not schema:is("table") then
            marked:setproperty(key, schema)

            continue
        end

        local metadata = types.newtable()
        metadata:setproperty(types.singleton("hasDefault"), types.singleton(true))

        local copy = types.newtable()

        for innerKey, innerProperty in schema:properties() do
            if innerProperty.read then
                copy:setproperty(innerKey, innerProperty.read)
            end
        end

        copy:setproperty(types.singleton("metadata"), metadata)
        marked:setproperty(key, copy)
    end

    local result = types.newtable()
    result:setreadproperty(types.singleton("_fields"), marked)

    return result
end

-- Makes a new schema where the named fields have a default. `defaults` maps a field name to its default, and each named
-- field is wrapped as `withDefault` would. `schema` does not change.
return function <Fields, Defaults>(schema: Object.RuleSchema<Fields>, defaults: Defaults): defaultedSchema<Fields, Defaults>
    Object.assertSchema(schema, "schemas.withDefaults", 2)

    if type(defaults) ~= "table" then
        error(`schemas.withDefaults expects a table of default values by field name, got {typeof(defaults)}`, 2)
    end

    const result = table.clone(schema._fields :: any) :: { [string]: unknown }
    local unknownNames: { string } = {}

    for fieldName, defaultValue in defaults :: { [unknown]: unknown } do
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

        error(`schemas.withDefaults names fields that do not exist: {table.concat(unknownNames, ", ")}`, 2)
    end

    return Object.make(result) :: any
end
