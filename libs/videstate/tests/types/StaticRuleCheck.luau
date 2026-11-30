const Vide = require("@packages/Vide")
const VideState = require("@VideState")

local rule = VideState.rules.static(VideState.schemas.new({
    alpha = VideState.schemas.float({ min = 0, max = 1 }),
    size = VideState.schemas.udim2(),
}), { name = "StaticRuleCheckPanel" })

local handler = rule.new({
    Idle = { alpha = 1, size = UDim2.fromScale(1, 1) },
    Hover = { alpha = 0.5, size = UDim2.fromScale(2, 2) },
}, "Idle")
local _alpha: Vide.Source<number> = handler.sources.alpha
local _size: Vide.Source<UDim2> = handler.sources.size
local _isStatic: boolean = rule.isStatic()

handler.onTransition(function(_from, to)
    local _target: number = to.alpha
end)

local child = VideState.rules.extendStatic(rule, VideState.schemas.new({
    rotation = VideState.schemas.float(),
}), { name = "StaticRuleCheckChild" })
local childHandler = child.new({
    Idle = { alpha = 1, size = UDim2.fromScale(1, 1), rotation = 0 },
    Hover = { alpha = 0.5, size = UDim2.fromScale(2, 2), rotation = 15 },
}, "Idle")
local _rotation: Vide.Source<number> = childHandler.sources.rotation
