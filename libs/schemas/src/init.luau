const Types = require("@self/Types")
const Markers = require("@self/Markers")

--- The Luau type that a schema accepts.
export type Infer<S> = Types.Infer<S>

return table.freeze({
    -- PRIMITIVE SCHEMAS --
    boolean = require("@self/Primitives/Boolean"),
    enum = require("@self/Primitives/Enum"),
    float = require("@self/Primitives/Float"),
    integer = require("@self/Primitives/Integer"),
    optional = require("@self/Primitives/Optional"),
    union = require("@self/Primitives/Union"),
    withDefault = require("@self/Primitives/WithDefault"),
    withDefaults = require("@self/WithDefaults"),
    string = require("@self/Primitives/String"),
    table = require("@self/Primitives/Table"),
    record = require("@self/Record"),

    -- ROBLOX SCHEMAS --
    color3 = require("@self/Roblox/Color3"),
    numberRange = require("@self/Roblox/NumberRange"),
    numberSequence = require("@self/Roblox/NumberSequence"),
    colorSequence = require("@self/Roblox/ColorSequence"),
    udim = require("@self/Roblox/Udim"),
    udim2 = require("@self/Roblox/Udim2"),
    vector2 = require("@self/Roblox/Vector2"),

    -- FOR THE ENGINE --
    -- These are used by `videstate/engine` to fill in default values. They are not part of the public API and can change in any release.
    internal = table.freeze({
        hasDefault = Markers.hasDefault,
        getDefault = Markers.getDefault,
    }),
})
