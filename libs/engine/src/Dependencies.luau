-- The packages that the engine builds on. A module that is not an `init` requires them here, because an `init` cannot
-- reach the `packages` folder with a relative path.
const Core = require("../packages/roblox/Core")
const Schemas = require("../packages/roblox/Schemas")

return table.freeze({
    Core = Core,
    Schemas = Schemas,
})
