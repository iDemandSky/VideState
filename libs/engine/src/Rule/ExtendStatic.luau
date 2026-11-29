const Types = require("../Types")
const Static = require("./Static")
const Merge = require("./Merge")

type RuleMetadata = Types.RuleMetadata<string>

-- Makes a new static rule with every field, state name, transition, and tag of the static rule `base`, and the ones
-- given here. The base rule does not change, and its handlers are not affected. A dynamic rule is extended with `extend`.
return function <Fields, Extra>(
    base: { read _fields: Fields, read _metadata: RuleMetadata, read isStatic: () -> boolean },
    extraFields: Extra,
    metadata: RuleMetadata
)
    Merge.check(base, metadata, "extendStatic", "VideState.staticRule")

    if not base.isStatic() then
        error("extendStatic expects a static rule. Use VideState.extend to extend a dynamic rule", 2)
    end

    const fields, mergedMetadata = Merge.merge(base, extraFields, metadata, "extendStatic")

    return Static((fields :: any) :: Merge.MergedFields<Fields, Extra>, mergedMetadata)
end
