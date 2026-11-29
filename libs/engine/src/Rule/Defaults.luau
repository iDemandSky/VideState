const Vide = require("../../packages/roblox/Vide")
const Dependencies = require("../Dependencies")

const Schemas = Dependencies.Schemas.internal

-- Fills in the fields that a state leaves out and that have a default. Each state gets its own source for the default,
-- so a write to one state's source never reaches another. The states a caller passed are not changed.
const function fill(fields: { [string]: unknown }, states: unknown): unknown
    if type(states) ~= "table" then
        return states
    end

    local filled: { [unknown]: unknown } = {}

    for stateName, sources in states :: { [unknown]: unknown } do
        if type(sources) ~= "table" then
            filled[stateName] = sources

            continue
        end

        const copy = table.clone(sources :: { [string]: unknown })

        for fieldName, schema in fields do
            if copy[fieldName] == nil and Schemas.hasDefault(schema) then
                copy[fieldName] = Vide.source(Schemas.getDefault(schema))
            end
        end

        filled[stateName] = copy
    end

    return filled
end

return table.freeze({ fill = fill })
