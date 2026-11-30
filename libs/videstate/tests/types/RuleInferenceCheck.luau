const Vide = require("@packages/Vide")
const VideState = require("@VideState")
const TypedCore = require("@luau-packages/TypedCore")

local rule = VideState.rules.dynamic(VideState.schemas.new({
    visible = VideState.schemas.boolean(),
    count = VideState.schemas.integer(),
}), { name = "InferenceCheckPanel" })

type Values = VideState.Infer<typeof(rule._schema)>
type Sources = VideState.Sources<Values>

local panel = rule.new(
    {
        Idle = { visible = Vide.source(true), count = Vide.source(2) },
        Active = { visible = Vide.source(false), count = Vide.source(0) },
    },
    "Idle"
)
local sources: Sources = panel.sources
local visibleSource: Vide.Source<boolean> = panel.sources.visible
local countSource: Vide.Source<number> = panel.sources.count
local values: Values = { visible = true, count = 2 }
local settings: VideState.TweenSettings = {
    easing = "quadOut",
    duration = 0.25,
    speed = Vide.source(1),
}
local override: VideState.TweenOverride = {
    from = {
        "Idle",
    },
    to = {
        "Active",
    },
    tween = {
        duration = 0.1,
    },
}
local options: VideState.TransitionOptions = {
    tweenDefault = settings,
    tweenOverrides = {
        override,
    },
}
local ruleValues: VideState.InferRule<typeof(rule)> = values
local typedHandler: VideState.Handler<VideState.InferRule<typeof(rule)>> = panel
local inferredSchema: TypedCore.infer<typeof(rule._schema)> = values
local disconnectChange: () -> () = panel.onChange(function(from, to)
    local _fromVisible: boolean = from.visible
    local _toVisible: boolean = to.visible
    local _fromCount: number = from.count
    local _toCount: number = to.count
end)

local disconnectTransition: () -> () = panel.onTransition(function(from, to, current, alpha)
    local _fromVisible: boolean = from.visible
    local _toVisible: boolean = to.visible
    local _currentVisible: boolean = current.visible
    local _alpha: number = alpha
end, options)

local animated, disconnectAnimated = panel.animate(options)
local animatedVisible: Vide.Source<boolean> = animated.visible
local animatedCount: Vide.Source<number> = animated.count
local animatedSources: Sources = animated
local defaultAnimated, disconnectDefaultAnimated = panel.animate()
local ruleTags: { string } = rule.getTags()
local ruleHasTag: boolean = rule.hasTag("ui")
local tagsAdded: boolean = rule.addTags("ui", "menu")
local tagsRemoved: boolean = rule.removeTags("ui")
local disconnectAnimatedFunction: () -> () = disconnectAnimated

disconnectChange()
disconnectTransition()


-- An extended rule has the fields of its base and its own.
local extendedRule = VideState.rules.extendDynamic(rule, VideState.schemas.new({
    label = VideState.schemas.string(),
}), { name = "InferenceCheckExtendedPanel" })

local extendedPanel = extendedRule.new(
    {
        Idle = { visible = Vide.source(true), count = Vide.source(2), label = Vide.source("Idle") },
        Active = { visible = Vide.source(false), count = Vide.source(0), label = Vide.source("Active") },
    },
    "Idle"
)
local extendedVisible: Vide.Source<boolean> = extendedPanel.sources.visible
local extendedLabel: Vide.Source<string> = extendedPanel.sources.label

return {
    sources,
    visibleSource,
    countSource,
    inferredSchema,
    ruleValues,
    typedHandler,
    disconnectChange,
    disconnectTransition,
    animatedVisible,
    animatedCount,
    animatedSources,
    defaultAnimated,
    disconnectDefaultAnimated,
    disconnectAnimatedFunction,
    ruleTags,
    ruleHasTag,
    tagsAdded,
    tagsRemoved,
    extendedVisible,
    extendedLabel,
}
