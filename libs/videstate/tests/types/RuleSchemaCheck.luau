const Vide = require("@packages/Vide")
const VideState = require("@VideState")

-- The proposal example: a schema, defaults, schema inheritance, both kinds of rule, and rule inheritance.
const ButtonSchema = VideState.schemas.new({
    alpha = VideState.schemas.float({ min = 0, max = 1 }),
    size = VideState.schemas.udim2(),
    visible = VideState.schemas.boolean(),
})

const DefaultedButton = VideState.schemas.withDefaults(ButtonSchema, {
    alpha = 1,
    visible = true,
})

const IconButtonSchema = VideState.schemas.extend(DefaultedButton, {
    iconRotation = VideState.schemas.withDefault(VideState.schemas.float(), 0),
    iconColor = VideState.schemas.color3(),
})

const IconButtonRule = VideState.rules.dynamic(IconButtonSchema, {
    name = "RuleSchemaCheckIconButton",
    tags = { "Buttons" },
})
const FixedIconButtonRule = VideState.rules.static(IconButtonSchema, {
    name = "RuleSchemaCheckFixedIconButton",
})

const dynamicHandler = IconButtonRule.new({
    Idle = {
        size = Vide.source(UDim2.fromScale(1, 1)),
        iconColor = Vide.source(Color3.new(1, 1, 1)),
    },
    Hover = {
        alpha = Vide.source(0.8),
        size = Vide.source(UDim2.fromScale(1.1, 1.1)),
        iconColor = Vide.source(Color3.new(1, 1, 0)),
        iconRotation = Vide.source(15),
    },
}, "Idle")

const staticHandler = FixedIconButtonRule.new({
    Idle = { size = UDim2.fromScale(1, 1), iconColor = Color3.new(1, 1, 1) },
    Hover = { alpha = 0.8, size = UDim2.fromScale(1.1, 1.1), iconColor = Color3.new(1, 1, 0), iconRotation = 15 },
}, "Idle")

local _alpha: Vide.Source<number> = dynamicHandler.sources.alpha
local _size: Vide.Source<UDim2> = dynamicHandler.sources.size
local _visible: Vide.Source<boolean> = dynamicHandler.sources.visible
local _iconColor: Vide.Source<Color3> = dynamicHandler.sources.iconColor
local _iconRotation: Vide.Source<number> = dynamicHandler.sources.iconRotation
local _staticRotation: Vide.Source<number> = staticHandler.sources.iconRotation
local _staticColor: Vide.Source<Color3> = staticHandler.sources.iconColor

type IconButtonValues = VideState.InferRule<typeof(IconButtonRule)>
local _values: IconButtonValues = {
    alpha = 1,
    size = UDim2.new(),
    visible = true,
    iconRotation = 0,
    iconColor = Color3.new(),
}

-- Rule inheritance takes a schema of extra fields.
const ToggleRule = VideState.rules.extendDynamic(IconButtonRule, VideState.schemas.new({
    checked = VideState.schemas.withDefault(VideState.schemas.boolean(), false),
}), { name = "RuleSchemaCheckToggle" })
const toggle = ToggleRule.new({
    Idle = { size = Vide.source(UDim2.new()), iconColor = Vide.source(Color3.new()) },
    Checked = { size = Vide.source(UDim2.new()), iconColor = Vide.source(Color3.new()), checked = Vide.source(true) },
}, "Idle")
local _checked: Vide.Source<boolean> = toggle.sources.checked
local _toggleSize: Vide.Source<UDim2> = toggle.sources.size

const FixedToggleRule = VideState.rules.extendStatic(FixedIconButtonRule, VideState.schemas.new({
    checked = VideState.schemas.boolean(),
}), { name = "RuleSchemaCheckFixedToggle" })
const fixedToggle = FixedToggleRule.new({
    Idle = { size = UDim2.new(), iconColor = Color3.new(), checked = false },
    Checked = { size = UDim2.new(), iconColor = Color3.new(), checked = true },
}, "Idle")
local _fixedChecked: Vide.Source<boolean> = fixedToggle.sources.checked

-- The type of a schema object.
local _schemaType: VideState.RuleSchema<typeof(ButtonSchema._fields)> = ButtonSchema

-- Two schemas merged with `schemas.extend`: the rule infers the fields of both, with the defaults of both.
const CardFields = VideState.schemas.withDefaults(VideState.schemas.new({
    cornerRadius = VideState.schemas.udim(),
    strokeTransparency = VideState.schemas.float(),
}), { cornerRadius = UDim.new(0, 8) })
const ShopCardSchema = VideState.schemas.extend(VideState.schemas.new({
    priceColor = VideState.schemas.color3(),
}), CardFields)
const ShopCardRule = VideState.rules.static(ShopCardSchema, { name = "RuleSchemaCheckShopCard" })
const shopCardStates: VideState.StaticStates<typeof(ShopCardRule), "Idle" | "Hover"> = {
    Idle = { priceColor = Color3.new(), strokeTransparency = 1 },
    Hover = { priceColor = Color3.new(), strokeTransparency = 0, cornerRadius = UDim.new(0, 12) },
}
const shopCard = ShopCardRule.new(shopCardStates, "Idle")
local _priceColor: Vide.Source<Color3> = shopCard.sources.priceColor
local _cornerRadius: Vide.Source<UDim> = shopCard.sources.cornerRadius
local _strokeTransparency: Vide.Source<number> = shopCard.sources.strokeTransparency
