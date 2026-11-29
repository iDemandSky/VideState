const VideState = require("@VideState")
const Vide = require("@packages/Vide")

local preset: VideState.TweenSettings = VideState.tween({
    duration = 0.2,
    easing = "quadOut",
    speed = Vide.source(1),
})
local custom: VideState.TweenSettings = VideState.tween({ easing = VideState.bezier(0.25, 0.1, 0.25, 1) })
local options: VideState.TransitionOptions = { tweenDefault = preset }
local override: VideState.TweenOverride = { to = { "Active" }, tween = preset }

VideState.debug.setFallbackWarnings(true)
local isOn: boolean = VideState.debug.isFallbackWarnings()

return { preset, custom, options, override, isOn }
