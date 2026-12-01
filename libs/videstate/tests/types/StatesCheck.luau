const Vide = require("@packages/Vide")
const VideState = require("@VideState")

-- A table of states annotated with `StaticStates` or `DynamicStates` is checked by the analyzer, and a field with a
-- default may be left out. A table passed straight to `new` is not checked by Luau's new solver, so the docs suggest
-- the annotation.
local Base = VideState.schemas.new({
    alpha = VideState.schemas.float({ min = 0, max = 1 }),
    visible = VideState.schemas.boolean(),
    scale = VideState.schemas.withDefault(VideState.schemas.float(), 1),
})
local Defaulted = VideState.schemas.withDefaults(Base, { alpha = 1 })
local Extended = VideState.schemas.extend(Defaulted, { rotation = VideState.schemas.float() })

local StaticPanel = VideState.rules.static(Extended, { name = "StatesCheckStatic" })
local DynamicPanel = VideState.rules.dynamic(Extended, { name = "StatesCheckDynamic" })

local staticStates: VideState.StaticStates<typeof(StaticPanel)> = {
    Idle = { visible = true, rotation = 0 },
    Hover = { visible = true, rotation = 15, alpha = 0.8, scale = 1.1 },
}
local dynamicStates: VideState.DynamicStates<typeof(DynamicPanel)> = {
    Idle = { visible = Vide.source(true), rotation = Vide.source(0) },
    Hover = { visible = Vide.source(true), rotation = Vide.source(15), alpha = Vide.source(0.8) },
}

local staticHandler = StaticPanel.new(staticStates, "Idle")
local dynamicHandler = DynamicPanel.new(dynamicStates, "Idle")
local _staticAlpha: Vide.Source<number> = staticHandler.sources.alpha
local _dynamicRotation: Vide.Source<number> = dynamicHandler.sources.rotation

-- With the state names as a second argument, the table has exactly those states, each required, and a literal name reads
-- as a field. It is still accepted by `new`.
local namedStatic: VideState.StaticStates<typeof(StaticPanel), "Idle" | "Hover"> = {
    Idle = { visible = true, rotation = 0 },
    Hover = { visible = false, rotation = 15 },
}
local namedDynamic: VideState.DynamicStates<typeof(DynamicPanel), "Idle" | "Hover"> = {
    Idle = { visible = Vide.source(true), rotation = Vide.source(0) },
    Hover = { visible = Vide.source(false), rotation = Vide.source(15) },
}
local oneState: VideState.StaticStates<typeof(StaticPanel), "Only"> = {
    Only = { visible = true, rotation = 0 },
}
-- A table that is annotated and then frozen in place is accepted by `new`, which is how a static rule's states are shared.
local sharedStates: VideState.StaticStates<typeof(StaticPanel), "Idle" | "Hover"> = {
    Idle = { visible = true, rotation = 0 },
    Hover = { visible = false, rotation = 15 },
}

for _, state in sharedStates do
    table.freeze(state)
end

table.freeze(sharedStates)

local _sharedHandler = StaticPanel.new(sharedStates, "Idle")
local anyNames: VideState.StaticStates<typeof(StaticPanel), string> = staticStates

local _hoverVisible: boolean = namedStatic.Hover.visible
local _idleRotation: Vide.Source<number> = namedDynamic.Idle.rotation
local _onlyRotation: number = oneState.Only.rotation
local _namedStaticHandler = StaticPanel.new(namedStatic, "Idle")
local _namedDynamicHandler = DynamicPanel.new(namedDynamic, "Idle")
local _anyNamesHandler = StaticPanel.new(anyNames, "Idle")
