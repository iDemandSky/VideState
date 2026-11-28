const Types = require("../../../Types")
const Options = require("./Options")

-- Checks tween settings and returns a frozen copy, so a game can keep its presets as data and have a bad one fail
-- where it is written instead of when a connection is made. It runs the same checks as `tweenDefault`, so the
-- errors are the same. A source is checked once, with its current value.
const function tweenSettings(settings: Types.TweenSettings): Types.TweenSettings
    if typeof(settings) ~= "table" then
        error(`tweenSettings expects a table, got {typeof(settings)}`, 2)
    end

    Options.parseSettings(settings, nil)

    local copy: { [string]: unknown } = {}

    for key, value in settings :: { [string]: unknown } do
        copy[key] = value
    end

    return table.freeze(copy) :: any
end

return table.freeze({
    tweenSettings = tweenSettings,
})
