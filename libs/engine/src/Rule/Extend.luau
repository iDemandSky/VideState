const Types = require("../Types")
const Rule = require("../Rule")
const Merge = require("./Merge")

type RuleMetadata = Types.RuleMetadata<string>

-- Makes a new dynamic rule with every field, state name, transition, and tag of `base`, and the extra fields, a schema
-- made with `VideState.schemas.new`. The base rule does not change, and its handlers are not affected. A static rule is
-- extended with `rules.extendStatic`.
return function <Fields, Extra>(
    base: { read _fields: Fields, read _metadata: RuleMetadata, read isStatic: () -> boolean },
    extraFields: Extra,
    metadata: RuleMetadata
)
    Merge.check(base, metadata, "rules.extendDynamic", "VideState.rules.dynamic")

    if base.isStatic() then
        error("rules.extendDynamic expects a dynamic rule. Use VideState.rules.extendStatic to extend a static rule", 2)
    end

    const mergedSchema, mergedMetadata = Merge.merge(base, extraFields, metadata, "rules.extendDynamic")

    -- The generic is given, because inferring it through the type function loses the fields.
    return Rule<<Merge.MergedFields<Fields, Extra>>>(mergedSchema :: any, mergedMetadata)
end
