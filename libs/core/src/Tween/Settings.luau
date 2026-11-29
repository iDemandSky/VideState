const Types = require("../Types")
const Constants = require("../Constants")
const Make = require("../Easing/Make")
const Fallback = require("../Fallback")

-- The settings of one handler, read when a transition starts and again every frame.
export type Settings = {
    read getEasing: () -> Types.Easing,
    read getDuration: () -> number,
    read getSpeed: () -> number,
    -- Read once, when a transition starts.
    read getDelay: () -> number,
}

const function isValidEasing(value: unknown): boolean
    if Make.isCustom(value) then
        return true
    end

    if type(value) ~= "string" then
        return false
    end

    return Constants.TWEEN_NAMES[value] == true
end

-- A number that is not NaN, not infinite, and not negative.
const function isFiniteNonNegative(value: unknown): boolean
    if type(value) ~= "number" then
        return false
    end

    local isNotNaN = value == value
    local isNotNegative = value >= 0
    local isNotInfinite = value ~= math.huge

    return isNotNaN and isNotNegative and isNotInfinite
end

const function isNegativeNumber(value: unknown): boolean
    if type(value) ~= "number" then
        return false
    end

    return value < 0
end

const function isValidDuration(value: unknown): boolean
    return isFiniteNonNegative(value)
end

const function isValidSpeed(value: unknown): boolean
    return isFiniteNonNegative(value)
end

const function isValidDelay(value: unknown): boolean
    return isFiniteNonNegative(value)
end

const function checkSettings(settings: unknown)
    if typeof(settings) ~= "table" then
        error("onTransition tweenDefault must be a table", 0)
    end

    local fields = settings :: { [any]: unknown }

    for key in fields do
        if Constants.SETTING_KEYS[key :: any] ~= true then
            error("onTransition tweenDefault has an unknown key " .. tostring(key), 0)
        end
    end
end

-- Reads a plain value or a source. A source that later returns an invalid value falls back to `fallback`,
-- because an error inside the frame loop would stop the transition. When the fallback warnings are on, each
-- stretch of invalid values warns once, so a source that stays invalid does not warn every frame.
const function createReader<V>(
    name: string,
    value: unknown,
    isValid: (unknown) -> boolean,
    fallback: (unknown) -> V
): () -> V
    if typeof(value) == "function" then
        local source = value :: () -> unknown
        local hasWarned = false

        return function(): V
            local current = source()

            if isValid(current) then
                hasWarned = false

                return current :: V
            end

            local used = fallback(current)

            if Fallback.isEnabled() and not hasWarned then
                hasWarned = true
                Fallback.report(name, current, used)
            end

            return used
        end
    end

    return function(): V
        return value :: V
    end
end

const function validateEasing(value: unknown)
    local current = if typeof(value) == "function" then (value :: () -> unknown)() else value

    if not isValidEasing(current) then
        error("onTransition easing must be a known easing name, or a value made with bezier or easing", 0)
    end
end

const function validateDuration(value: unknown)
    local current = if typeof(value) == "function" then (value :: () -> unknown)() else value

    if not isValidDuration(current) then
        error("onTransition duration must be a finite non-negative number", 0)
    end
end

const function validateDelay(value: unknown)
    local current = if typeof(value) == "function" then (value :: () -> unknown)() else value

    if not isValidDelay(current) then
        error("onTransition delay must be a finite non-negative number", 0)
    end
end

const function validateSpeed(value: unknown)
    if typeof(value) ~= "function" then
        error("onTransition speed must be a source", 0)
    end

    local current = (value :: () -> unknown)()

    if isNegativeNumber(current) then
        error("onTransition speed must not be negative", 0)
    end

    if not isValidSpeed(current) then
        error("onTransition speed must be a finite non-negative number", 0)
    end
end

-- A negative speed is clamped to 0 so a transition never moves backwards. Any other invalid speed plays at normal speed.
const function fallbackSpeed(value: unknown): number
    if isNegativeNumber(value) then
        return 0
    end

    return Constants.DEFAULT_SPEED
end

-- Validates tween settings and returns readers for each one. A setting that `settings` leaves out is read from
-- `base`, which is how an override inherits the settings of its connection. With no `base`, it takes the
-- default.
const function parseSettings(settings: Types.TweenSettings?, base: Settings?): Settings
    local easing: unknown = nil
    local duration: unknown = nil
    local speed: unknown = nil
    local delay: unknown = nil

    if settings ~= nil then
        checkSettings(settings)

        if settings.easing ~= nil then
            validateEasing(settings.easing)
            easing = settings.easing
        end

        if settings.duration ~= nil then
            validateDuration(settings.duration)
            duration = settings.duration
        end

        if settings.speed ~= nil then
            validateSpeed(settings.speed)
            speed = settings.speed
        end

        if settings.delay ~= nil then
            validateDelay(settings.delay)
            delay = settings.delay
        end
    end

    local getEasing: () -> Types.Easing
    local getDuration: () -> number
    local getSpeed: () -> number
    local getDelay: () -> number

    if easing ~= nil then
        getEasing = createReader<<Types.Easing>>("easing", easing, isValidEasing, function(): Types.Easing
            return Constants.DEFAULT_EASING :: Types.Easing
        end)
    elseif base ~= nil then
        getEasing = base.getEasing
    else
        getEasing = function(): Types.Easing
            return Constants.DEFAULT_EASING :: Types.Easing
        end
    end

    if duration ~= nil then
        getDuration = createReader<<number>>("duration", duration, isValidDuration, function(): number
            return Constants.DEFAULT_DURATION
        end)
    elseif base ~= nil then
        getDuration = base.getDuration
    else
        getDuration = function(): number
            return Constants.DEFAULT_DURATION
        end
    end

    if speed ~= nil then
        getSpeed = createReader<<number>>("speed", speed, isValidSpeed, fallbackSpeed)
    elseif base ~= nil then
        getSpeed = base.getSpeed
    else
        getSpeed = function(): number
            return Constants.DEFAULT_SPEED
        end
    end

    if delay ~= nil then
        getDelay = createReader<<number>>("delay", delay, isValidDelay, function(): number
            return Constants.DEFAULT_DELAY
        end)
    elseif base ~= nil then
        getDelay = base.getDelay
    else
        getDelay = function(): number
            return Constants.DEFAULT_DELAY
        end
    end

    return table.freeze({
        getEasing = getEasing,
        getDuration = getDuration,
        getSpeed = getSpeed,
        getDelay = getDelay,
    })
end


const function copyInto(target: { [string]: unknown }, settings: unknown)
    for key, value in settings :: { [string]: unknown } do
        target[key] = value
    end
end

-- Checks tween settings and returns a frozen copy, so a game can keep its presets as data and have a bad one fail
-- where it is written instead of when a connection is made. It runs the same checks as `tweenDefault`, so the
-- errors are the same. A source is checked once, with its current value.
const function tween(settings: Types.TweenSettings): Types.TweenSettings
    if typeof(settings) ~= "table" then
        error(`tween expects a table, got {typeof(settings)}`, 2)
    end

    parseSettings(settings, nil)

    local copy: { [string]: unknown } = {}

    copyInto(copy, settings)

    return table.freeze(copy) :: any
end

-- Builds a variant of a preset: every setting of `base`, with the settings of `changes` on top. Both are checked,
-- and so is the result.
const function mergeTween(base: Types.TweenSettings, changes: Types.TweenSettings): Types.TweenSettings
    if typeof(base) ~= "table" then
        error(`mergeTween base must be a table, got {typeof(base)}`, 2)
    end

    if typeof(changes) ~= "table" then
        error(`mergeTween changes must be a table, got {typeof(changes)}`, 2)
    end

    local merged: { [string]: unknown } = {}

    copyInto(merged, base)
    copyInto(merged, changes)

    parseSettings(merged :: any, nil)

    return table.freeze(merged) :: any
end

return table.freeze({
    parseSettings = parseSettings,
    tween = tween,
    mergeTween = mergeTween,
})
