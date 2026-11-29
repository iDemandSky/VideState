const Vide = require("@packages/Vide")
const VideState = require("@VideState")

local rule = VideState.staticRule({
    alpha = VideState.float({ min = 0, max = 1 }),
    size = VideState.udim2(),
}, {
    name = "StaticRuleCheckPanel",
    states = {
        Idle = { alpha = 1, size = UDim2.fromScale(1, 1) },
        Hover = { alpha = 0.5, size = UDim2.fromScale(2, 2) },
    },
})

local handler = rule.new("Idle")
local _alpha: Vide.Source<number> = handler.sources.alpha
local _size: Vide.Source<UDim2> = handler.sources.size
local _isStatic: boolean = rule.isStatic()

handler.onTransition(function(_from, to)
    local _target: number = to.alpha
end)
