-- `VideState.schema`: the functions that make the schema of a rule. They are plain functions in a namespace, not methods
-- of the schema object, so the object holds only its fields.
return table.freeze({
    new = require("@self/New"),
    extend = require("@self/Extend"),
    withDefaults = require("@self/WithDefaults"),
})
