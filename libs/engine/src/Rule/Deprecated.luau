const Types = require("../Types")
const Rule = require("../Rule")

local hasWarned = false

-- `VideState.rule` is the old name of `dynamicRule`. It still works the same way, and warns once per session that it is
-- deprecated. It will be removed in a later release.
return function <Fields>(fields: Fields, metadata: Types.RuleMetadata<string>)
    if not hasWarned then
        hasWarned = true

        warn("VideState.rule is deprecated and will be removed in a later release. Use VideState.dynamicRule, which works the same way")
    end

    return Rule(fields, metadata)
end
