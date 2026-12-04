const FieldCheck = require("../Fields")

--- A schema made with `schemas.new`, `schemas.extend`, or `schemas.withDefaults`: the named fields of a rule, checked once
--- when it is made. `rules.dynamic` and `rules.static` take one.
export type RuleSchema<Fields> = { read _fields: Fields }

-- The schema that `schemas.extend` returns: `{ read _fields: ... }` with the fields of the base schema and the extra ones in one table type, so a rule made from it infers its values like any other. It reads `_fields` from the base itself, because a base inferred through `RuleSchema<Base>` reaches a type function as a bare `table`. The extra fields are a table of field schemas or another schema object. A schema object has `_fields` holding a table that is not a field schema, which has `parse`, so a field named `_fields` is still read as a field.
type function extendedSchema(base: type, extra: type)
    local baseFields = if base:is("table") then base:readproperty(types.singleton("_fields")) else nil

    assert(baseFields ~= nil and baseFields:is("table"), "schemas.extend expects a schema made with schemas.new as its base")
    assert(extra:is("table"), "schemas.extend expects a table of named field schemas or a schema made with schemas.new")

    local extraFields = extra
    local schemaFields = extra:readproperty(types.singleton("_fields"))

    if schemaFields ~= nil then
        local isSchemaObject = schemaFields:is("table") and schemaFields:readproperty(types.singleton("parse")) == nil

        if isSchemaObject then
            extraFields = schemaFields
        end
    end

    local merged = types.newtable()

    for key, property in baseFields:properties() do
        if property.read then
            merged:setproperty(key, property.read)
        end
    end

    for key, property in extraFields:properties() do
        if property.read then
            merged:setproperty(key, property.read)
        end
    end

    local result = types.newtable()
    result:setreadproperty(types.singleton("_fields"), merged)

    return result
end

export type ExtendedSchema<Base, Extra> = extendedSchema<Base, Extra>

-- Every schema object that was made here. Only these are accepted, so a table that looks like one is rejected. The
-- keys are weak, so this keeps no schema alive.
local made: { [unknown]: boolean } = setmetatable({}, { __mode = "k" }) :: any

const function isSchema(value: unknown): boolean
    return made[value] == true
end

-- A new frozen schema object around a copy of the fields. The fields must already be checked.
const function make<Fields>(fields: Fields): RuleSchema<Fields>
    const copy = table.freeze(table.clone(fields :: any))
    const object = table.freeze({ _fields = copy })

    made[object] = true

    return object :: any
end

-- Checks a table of fields for `label`. `level` is passed to `error`, so the message points at the caller's call.
const function checkFields(fields: unknown, label: string, level: number): { [string]: unknown }
    if isSchema(fields) then
        error(`{label} expects a table of fields, and this is already a schema`, level + 1)
    end

    return FieldCheck.check(fields, label, level + 1) :: any
end

-- Raises an error unless `value` is a schema object. `level` is passed to `error`.
const function assertSchema(value: unknown, label: string, level: number)
    if not isSchema(value) then
        error(`{label} expects a schema made with VideState.schemas.new, got {typeof(value)}`, level + 1)
    end
end

return table.freeze({
    isSchema = isSchema,
    make = make,
    checkFields = checkFields,
    assertSchema = assertSchema,
})
