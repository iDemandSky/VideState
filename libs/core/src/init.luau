const Bezier = require("@self/Easing/Bezier")
const Spring = require("@self/Easing/Spring")
const Bounce = require("@self/Easing/Bounce")
const Make = require("@self/Easing/Make")
const Builtin = require("@self/Easing/Builtin")
const Settings = require("@self/Tween/Settings")
const Group = require("@self/Tween/Group")
const Interpolate = require("@self/Blend/Interpolate")
const Constants = require("@self/Constants")
const Fallback = require("@self/Fallback")

const Types = require("@self/Types")

export type TweenName = Types.TweenName
export type CustomEasing = Types.CustomEasing
export type Easing = Types.Easing
export type TweenSettings = Types.TweenSettings

--[[
	VideState core: the easings and the tween settings. It has no dependencies, and it holds no state of its own except
	the opt-in fallback warning.
]]
return table.freeze({
    -- EASING --
    bezier = Bezier.bezier,
    spring = Spring.spring,
    bounce = Bounce.bounce,
    easing = Make.fromFunction,

    -- TWEEN SETTINGS --
    tween = Settings.tween,
    mergeTween = Settings.mergeTween,

    -- FOR THE ENGINE --
    -- These are used by `videstate/engine` to run transitions. They are not part of the public API and can change in any
    -- release.
    internal = table.freeze({
        isCustom = Make.isCustom,
        builtinEasings = Builtin,
        parseSettings = Settings.parseSettings,
        group = Group,
        interpolate = Interpolate,
        constants = Constants,
        fallback = Fallback,
    }),
})
