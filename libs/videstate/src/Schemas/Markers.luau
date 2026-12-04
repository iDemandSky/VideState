-- Private facts about schemas that other schemas and the rule need to ask. They are kept in weak tables keyed by
-- the schema, so a schema carries no extra field and nothing here keeps a schema alive.
local optionalSchemas: { [unknown]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local defaults: { [unknown]: { value: unknown } } = setmetatable({}, { __mode = "k" }) :: any

local markers = {}

function markers.markOptional(schema: unknown)
    optionalSchemas[schema] = true
end

function markers.isOptional(schema: unknown): boolean
    return optionalSchemas[schema] == true
end

function markers.setDefault(schema: unknown, value: unknown)
    defaults[schema] = { value = value }
end

function markers.hasDefault(schema: unknown): boolean
    return defaults[schema] ~= nil
end

-- The default of a schema that has one. A default of `false` is a real value, so ask `hasDefault` first.
function markers.getDefault(schema: unknown): unknown
    const entry = defaults[schema]

    if entry == nil then
        error("the schema has no default value", 2)
    end

    return entry.value
end

return table.freeze(markers)
