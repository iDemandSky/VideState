const Types = require("../../../Types")
const Constants = require("../../../Constants")
const Core = require("../../../../packages/roblox/Core")

-- The settings of one handler, read when a transition starts and again every frame.
export type Settings = {
    read getEasing: () -> Types.Easing,
    read getDuration: () -> number,
    read getSpeed: () -> number,
    -- Read once, when a transition starts.
    read getDelay: () -> number,
    -- Whether the easing, the duration, or the speed can change during a transition. When false, they are read once.
    read isDynamic: boolean,
}

-- Checks the tween settings and returns a reader for each one. `videstate/core` owns the settings.
const parseSettings: (Types.TweenSettings?, Settings?) -> Settings = Core.internal.parseSettings

-- Rejects options with keys outside the allowed set, so a misspelled or outdated key fails instead of being ignored.
-- A setting that used to sit at the top level now belongs in `tweenDefault`, and the error says so.
const function checkOptions(options: unknown)
    if typeof(options) ~= "table" then
        error("onTransition options must be a table", 0)
    end

    local fields = options :: { [any]: unknown }

    for key in fields do
        local isOption = Constants.OPTION_KEYS[key :: any] == true
        local isSetting = Core.internal.constants.SETTING_KEYS[key :: any] == true

        if isOption then
            continue
        end

        if isSetting then
            error(`onTransition options has an unknown key {key}. Put {key} inside tweenDefault`, 0)
        end

        error("onTransition options has an unknown key " .. tostring(key), 0)
    end
end

-- Validates the options of `onTransition` and `animate` and returns the settings of `tweenDefault`.
const function parse(options: Types.TransitionOptions?, base: Settings?): Settings
    if options == nil then
        return parseSettings(nil, base)
    end

    checkOptions(options)

    return parseSettings(options.tweenDefault, base)
end

return table.freeze({
    parse = parse,
    parseSettings = parseSettings,
})
