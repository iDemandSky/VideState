const Types = require("../Types")
const Rule = require("../Rule")
const Dependencies = require("../Dependencies")

const newSchema = Dependencies.Schemas.schema.new

local hasWarned = false

-- `VideState.rule` is the old name of `dynamicRule`. It still takes a plain table of fields, as it did before
-- 0.8.0, wraps them with `schema.new`, and warns once per session that it is deprecated. It will be removed in a later
-- release.
return function <Fields>(fields: Fields, metadata: Types.RuleMetadata<string>)
    if not hasWarned then
        hasWarned = true

        warn("VideState.rule is deprecated and will be removed in a later release. Use VideState.dynamicRule(VideState.schema.new(fields), metadata)")
    end

    return Rule(newSchema(fields), metadata)
end
