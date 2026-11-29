const Types = require("../Types")
const Info = require("../Info")
const Dependencies = require("../Dependencies")

const Schemas = Dependencies.Schemas

type RuleMetadata = Types.RuleMetadata<string>

-- One table type with the fields of the base rule and the extra ones, so the schema of the new rule is inferred like any other rule's. The extra fields are a schema object, whose `_fields` are read here, or a plain table of fields, which `extend` still takes with a deprecation warning. It is one type function, because the result of one passed to another reaches it as a bare `table`.
type function mergedFields(base: type, extra: type)
    assert(base:is("table"), "extend expects the base rule's fields to be a table")
    assert(extra:is("table"), "extend expects a schema of extra fields made with VideState.schema.new")

    local extraFields = extra:readproperty(types.singleton("_fields")) or extra

    assert(extraFields:is("table"), "extend expects a schema of named field schemas")

    local result = types.newtable()

    for key, property in base:properties() do
        if property.read then
            result:setproperty(key, property.read)
        end
    end

    for key, property in extraFields:properties() do
        if property.read then
            result:setproperty(key, property.read)
        end
    end

    return result
end

-- The names in either list, in order, without repeats. `nil` when neither has a list.
const function mergeNames(base: { string }?, extra: { string }?): { string }?
    if base == nil then
        return extra
    end

    if extra == nil then
        return base
    end

    local merged = table.clone(base)

    for _, name in extra do
        if table.find(merged, name) == nil then
            table.insert(merged, name)
        end
    end

    return merged
end

-- The transitions of both rules. A state the extension lists replaces the base rule's list for that state.
const function mergeTransitions(
    base: { [string]: { string } }?,
    extra: { [string]: { string } }?
): { [string]: { string } }?
    if base == nil then
        return extra
    end

    if extra == nil then
        return base
    end

    local merged = table.clone(base)

    for from, targets in extra do
        merged[from] = targets
    end

    return merged
end

-- Whether `extend` and `extendStatic` have warned that a plain table of extra fields is deprecated.
local hasWarned: { [string]: boolean } = {}

-- The schema of the new rule: the base rule's fields and the extra ones, merged with `schema.extend`. The extra fields
-- are a schema object, or a plain table, which still works and warns once per function. A field may not be defined
-- twice, because a schema that changes under the same name would break the states written for the base rule.
const function mergeFields(base: { [string]: unknown }, extra: unknown, baseName: string, label: string): unknown
    local fields: { [string]: unknown }

    if Schemas.internal.isSchema(extra) then
        fields = (extra :: any)._fields
    elseif type(extra) == "table" then
        if not hasWarned[label] then
            hasWarned[label] = true

            warn(`A plain table of extra fields in VideState.{label} is deprecated and will stop working in a later release. Wrap the fields with VideState.schema.new(fields)`)
        end

        fields = extra :: { [string]: unknown }
    else
        error(`{label} expects a schema of extra fields made with VideState.schema.new, got {typeof(extra)}`, 4)
    end

    for fieldName in fields do
        if base[fieldName] ~= nil then
            error(`{label} cannot redefine field "{fieldName}" of rule {baseName}`, 4)
        end
    end

    -- The casts keep the analyzer from running the schema's type function on these untyped tables.
    return (Schemas.schema.extend :: any)((Schemas.schema.new :: any)(base), fields)
end

export type MergedFields<Base, Extra> = mergedFields<Base, Extra>

-- Checks the arguments of `extend` or `extendStatic`. `label` is the function's name, and `maker` is the function that
-- makes the kind of rule it takes.
const function check(base: unknown, metadata: unknown, label: string, maker: string)
    local isRule = type(base) == "table" and type((base :: any)._metadata) == "table"

    if not isRule then
        error(`{label} expects a rule made with {maker} as its first argument`, 3)
    end

    if type(metadata) ~= "table" then
        error(`{label} expects metadata with a name`, 3)
    end
end

-- The schema and the metadata of a new rule with every field, state name, transition, and tag of `base`, and the ones
-- given here. The base rule does not change, and its handlers are not affected.
const function merge(
    base: { read _fields: unknown, read _metadata: RuleMetadata },
    extraFields: unknown,
    metadata: RuleMetadata,
    label: string
): (unknown, RuleMetadata)
    const baseMetadata = base._metadata
    const registered = Info.get(baseMetadata.name)
    -- The tags are read from the registry, because addTags and removeTags change them after the rule is made.
    const baseTags = if registered == nil then baseMetadata.tags else registered.tags
    const mergedSchema = mergeFields(base._fields :: any, extraFields, baseMetadata.name, label)
    const tags = mergeNames(baseTags, metadata.tags)
    const hasTags = tags ~= nil and #tags > 0

    const mergedMetadata: RuleMetadata = {
        name = metadata.name,
        description = metadata.description,
        tags = if hasTags then table.clone(tags :: { string }) else nil,
        allowedStateNames = mergeNames(baseMetadata.allowedStateNames, metadata.allowedStateNames),
        allowedTransitions = mergeTransitions(baseMetadata.allowedTransitions, metadata.allowedTransitions),
    }

    return mergedSchema, mergedMetadata
end

return table.freeze({
    check = check,
    merge = merge,
})
