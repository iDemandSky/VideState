const Types = require("../../../Types")
const Options = require("./Options")

const function copyInto(target: { [string]: unknown }, settings: unknown)
    for key, value in settings :: { [string]: unknown } do
        target[key] = value
    end
end

-- Checks tween settings and returns a frozen copy, so a game can keep its presets as data and have a bad one fail
-- where it is written instead of when a connection is made. It runs the same checks as `tweenDefault`, so the
-- errors are the same. A source is checked once, with its current value.
const function tweenSettings(settings: Types.TweenSettings): Types.TweenSettings
    if typeof(settings) ~= "table" then
        error(`tweenSettings expects a table, got {typeof(settings)}`, 2)
    end

    Options.parseSettings(settings, nil)

    local copy: { [string]: unknown } = {}

    copyInto(copy, settings)

    return table.freeze(copy) :: any
end

-- Builds a variant of a preset: every setting of `base`, with the settings of `changes` on top. Both are checked,
-- and so is the result.
const function mergeTweenSettings(base: Types.TweenSettings, changes: Types.TweenSettings): Types.TweenSettings
    if typeof(base) ~= "table" then
        error(`mergeTweenSettings base must be a table, got {typeof(base)}`, 2)
    end

    if typeof(changes) ~= "table" then
        error(`mergeTweenSettings changes must be a table, got {typeof(changes)}`, 2)
    end

    local merged: { [string]: unknown } = {}

    copyInto(merged, base)
    copyInto(merged, changes)

    Options.parseSettings(merged :: any, nil)

    return table.freeze(merged) :: any
end

return table.freeze({
    tweenSettings = tweenSettings,
    mergeTweenSettings = mergeTweenSettings,
})
