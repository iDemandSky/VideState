-- The core and the schemas, which the engine builds on. A module that is not an `init` requires them here, because an `init` cannot reach the `packages` folder with a relative path.
const Core = require("../Core")
const Schemas = require("../Schemas")

return table.freeze({
    Core = Core,
    Schemas = Schemas,
})
