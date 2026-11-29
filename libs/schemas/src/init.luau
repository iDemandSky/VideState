const Types = require("@self/Types")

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
})
