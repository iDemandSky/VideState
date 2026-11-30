const Types = require("../Types")
const Static = require("./Static")
const Merge = require("./Merge")

type RuleMetadata = Types.RuleMetadata<string>

-- Makes a new static rule with every field, state name, transition, and tag of the static rule `base`, and the extra
-- fields, a schema made with `VideState.schemas.new`. The base rule does not change, and its handlers are not affected.
-- A dynamic rule is extended with `rules.extendDynamic`.
return function <Fields, Extra>(
    base: { read _fields: Fields, read _metadata: RuleMetadata, read isStatic: () -> boolean },
    extraFields: Extra,
    metadata: RuleMetadata
)
    Merge.check(base, metadata, "rules.extendStatic", "VideState.rules.static")

    if not base.isStatic() then
        error("rules.extendStatic expects a static rule. Use VideState.rules.extendDynamic to extend a dynamic rule", 2)
    end

    const mergedSchema, mergedMetadata = Merge.merge(base, extraFields, metadata, "rules.extendStatic")

    -- The generic is given, because inferring it through the type function loses the fields.
    return Static<<Merge.MergedFields<Fields, Extra>>>(mergedSchema :: any, mergedMetadata)
end
