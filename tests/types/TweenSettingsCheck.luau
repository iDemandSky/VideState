const VideState = require("@VideState")
const Vide = require("@packages/Vide")

local preset: VideState.TweenSettings = VideState.tweenSettings({
    duration = 0.2,
    easing = "quadOut",
    speed = Vide.source(1),
})
local variant: VideState.TweenSettings = VideState.mergeTweenSettings(preset, { easing = "backOut" })
local custom: VideState.TweenSettings = VideState.tweenSettings({ easing = VideState.bezier(0.25, 0.1, 0.25, 1) })
local options: VideState.TransitionOptions = { tweenDefault = variant }
local override: VideState.TweenOverride = { to = { "Active" }, tween = preset }

VideState.debug.setFallbackWarnings(true)
local isOn: boolean = VideState.debug.isFallbackWarnings()

return { preset, variant, custom, options, override, isOn }
