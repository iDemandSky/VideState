const Types = require("@self/Types")
const Markers = require("@self/Markers")
const Object = require("@self/Schema/Object")
const CoreTypes = require("@self/Core/Types")
const Issue = require("@self/Core/Issue")

--- The Luau type that a schema accepts.
export type Infer<S> = Types.Infer<S>
--- A schema made with `schemas.new`, `schemas.extend`, or `schemas.withDefaults`, which `rules.dynamic` and `rules.static` take.
export type RuleSchema<Fields> = Object.RuleSchema<Fields>
--- A schema of values of type `T`.
export type Schema<T, S = nil, M = nil> = CoreTypes.Schema<T, S, M>
export type SchemaFromGeneric<S> = CoreTypes.SchemaFromGeneric<S>
export type ParseResult<T> = CoreTypes.ParseResult<T>
export type ParseIssue = CoreTypes.ParseIssue

return table.freeze({
    -- PRIMITIVE SCHEMAS --
    boolean = require("@self/Primitives/Boolean"),
    enum = require("@self/Primitives/Enum"),
    float = require("@self/Primitives/Float"),
    integer = require("@self/Primitives/Integer"),
    optional = require("@self/Primitives/Optional"),
    union = require("@self/Primitives/Union"),
    withDefault = require("@self/Primitives/WithDefault"),
    string = require("@self/Primitives/String"),
    table = require("@self/Primitives/Table"),
    record = require("@self/Record"),

    -- RULE SCHEMAS --
    new = require("@self/Schema/New"),
    extend = require("@self/Schema/Extend"),
    withDefaults = require("@self/Schema/WithDefaults"),

    -- ROBLOX SCHEMAS --
    color3 = require("@self/Roblox/Color3"),
    numberRange = require("@self/Roblox/NumberRange"),
    numberSequence = require("@self/Roblox/NumberSequence"),
    colorSequence = require("@self/Roblox/ColorSequence"),
    udim = require("@self/Roblox/Udim"),
    udim2 = require("@self/Roblox/Udim2"),
    vector2 = require("@self/Roblox/Vector2"),

    -- FOR THE ENGINE --
    -- These are used by `videstate/engine` to fill in default values and to tell a schema object from a plain table. They are not part of the public API and can change in any release.
    internal = table.freeze({
        hasDefault = Markers.hasDefault,
        getDefault = Markers.getDefault,
        isSchema = Object.isSchema,
        formatIssues = Issue.formatIssues,
        validatorOf = require("@self/Core/Schema").validatorOf,
    }),
})
