const Vide = require("@packages/Vide")
const VideState = require("@VideState")

local rule = VideState.dynamicRule(VideState.schema.new({
    alpha = VideState.withDefault(VideState.float({ min = 0, max = 1 }), 1),
    visible = VideState.boolean(),
}), { name = "DefaultsCheckPanel" })

type Values = VideState.Infer<typeof(rule._schema)>

-- A state may leave out a field that has a default.
local panel = rule.new({
    Idle = { visible = Vide.source(true) },
    Faded = { visible = Vide.source(true), alpha = Vide.source(0.5) },
}, "Idle")

local _alphaSource: Vide.Source<number> = panel.sources.alpha
local _values: Values = { alpha = 1, visible = true }

local many = VideState.dynamicRule(VideState.schema.withDefaults(VideState.schema.new({
    scale = VideState.float(),
    visible = VideState.boolean(),
}), { scale = 1 }), { name = "DefaultsManyCheckPanel" })
local manyPanel = many.new({ Idle = { visible = Vide.source(true) }, Active = { visible = Vide.source(false) } }, "Idle")
local _scaleSource: Vide.Source<number> = manyPanel.sources.scale

local _defaultSource: Vide.Source<number>? = panel.defaults.alpha
