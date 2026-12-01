--!nocheck

const Vide = require("@packages/Vide")
const VideState = require("@VideState")

local rule = VideState.rules.dynamic(VideState.schemas.new({ visible = VideState.schemas.boolean() }), { name = "InferenceInvalidCheckPanel" })

local invalidValue: VideState.Infer<typeof(rule._schema)> = { visible = "not a boolean" }
local invalidHandler = rule.new({
    Idle = { visible = Vide.source(true) },
    Active = { visible = Vide.source(false) },
}, "Idle")
local invalidSource: Vide.Source<string> = invalidHandler.sources.visible
local invalidAnimated: Vide.Source<string> = invalidHandler.animate().visible
local invalidTag: boolean = rule.hasTag(5)

-- With state names, a missing state, a misspelt one, and a wrong value are each reported.
local staticRule = VideState.rules.static(VideState.schemas.new({ visible = VideState.schemas.boolean() }), { name = "InferenceInvalidCheckNamed" })
local missingState: VideState.StaticStates<typeof(staticRule), "Idle" | "Hover"> = {
    Idle = { visible = true },
}
local misspeltState: VideState.StaticStates<typeof(staticRule), "Idle" | "Hover"> = {
    Idle = { visible = true },
    Hovr = { visible = true },
}
local wrongStateValue: VideState.StaticStates<typeof(staticRule), "Idle" | "Hover"> = {
    Idle = { visible = true },
    Hover = { visible = "yes" },
}

return { invalidValue, invalidSource, invalidAnimated, invalidTag, missingState, misspeltState, wrongStateValue }
