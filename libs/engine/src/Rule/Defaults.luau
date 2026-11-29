const Vide = require("../../packages/roblox/Vide")
const Dependencies = require("../Dependencies")

const Schemas = Dependencies.Schemas.internal

-- Fills in the fields that a state leaves out and that have a default. The handler has one source for each such field,
-- and every state that leaves the field out uses it, so a write to it changes the default for all of them. Returns the
-- states with the sources added, and those shared sources by field name. The states a caller passed are not changed.
const function fill(fields: { [string]: unknown }, states: unknown): (unknown, { [string]: unknown })
    local shared: { [string]: unknown } = {}

    if type(states) ~= "table" then
        return states, shared
    end

    local filled: { [unknown]: unknown } = {}

    for stateName, sources in states :: { [unknown]: unknown } do
        if type(sources) ~= "table" then
            filled[stateName] = sources

            continue
        end

        const copy = table.clone(sources :: { [string]: unknown })

        for fieldName, schema in fields do
            if copy[fieldName] ~= nil or not Schemas.hasDefault(schema) then
                continue
            end

            if shared[fieldName] == nil then
                shared[fieldName] = Vide.source(Schemas.getDefault(schema))
            end

            copy[fieldName] = shared[fieldName]
        end

        filled[stateName] = copy
    end

    return filled, shared
end

return table.freeze({ fill = fill })
