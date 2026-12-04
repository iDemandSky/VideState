const Types = require("../Types")
const Check = require("../Check")
const Interpolate = require("../Blend/Interpolate")

const isFiniteNumber = Check.isFiniteNumber

-- The easings that a game makes itself, with `VideState.bezier` and `VideState.easing`. A custom easing is a frozen
-- table, and only the tables made here are accepted, so a setting cannot hold a function that was never checked.
const custom: { [any]: boolean } = setmetatable({}, { __mode = "k" }) :: any
-- The functions of easings made with `VideState.easing`. VideState cannot see what they do, so their result is never
-- reused between transitions. The built-in easings, `bezier`, `spring`, and `bounce` depend only on the progress.
const userFunctions: { [any]: boolean } = setmetatable({}, { __mode = "k" }) :: any


-- A value that may be a Vide source, which is a function. Reading it inside a Vide effect or `derive` tracks it.
const function readValue(value: unknown): any
    if type(value) == "function" then
        return (value :: () -> any)()
    end

    return value
end

const function make(fn: (number) -> number): Types.CustomEasing
    -- The value between `from` and `to` for an alpha. A value that cannot be tweened, such as a string, switches to `to`
    -- as soon as the alpha leaves 0, like it does in a transition.
    const function lerp(from: any, to: any, alpha: any): any
        const fromValue = readValue(from)
        const toValue = readValue(to)
        const alphaValue = readValue(alpha)

        if not isFiniteNumber(alphaValue) then
            error("lerp alpha must be a finite number", 2)
        end

        const eased = fn(alphaValue)

        if not isFiniteNumber(eased) then
            error("a custom easing returned a value that is not a finite number", 2)
        end

        if eased == 0 then
            return fromValue
        end

        if eased == 1 then
            return toValue
        end

        local isTweenable = typeof(fromValue) == typeof(toValue) and Interpolate.isTweenable(fromValue, toValue)

        if not isTweenable then
            return toValue
        end

        return Interpolate.make(fromValue, toValue)(eased)
    end

    const easing = table.freeze({
        fn = fn,
        lerp = lerp,
    })

    custom[easing] = true

    return easing :: any
end

const function isCustom(value: unknown): boolean
    return custom[value] == true
end

-- Wraps a function of the progress from 0 to 1 that returns the eased progress. It is called with 0 and 1 once, to
-- check that it returns finite numbers. It can overshoot, and it should return 0 at 0 and 1 at 1.
const function fromFunction(fn: (number) -> number): Types.CustomEasing
    if type(fn) ~= "function" then
        error(`easing expects a function, got {typeof(fn)}`, 2)
    end

    const ok, first = pcall(fn, 0)
    const okEnd, last = pcall(fn, 1)
    local areNumbers = ok and okEnd and isFiniteNumber(first) and isFiniteNumber(last)

    if not areNumbers then
        error("easing must return a finite number for a progress of 0 and 1", 2)
    end

    -- A bad value in the middle of a transition ends it with the error, so the result is checked as it is used.
    const function checked(progress: number): number
        const eased = fn(progress)

        if not isFiniteNumber(eased) then
            error("a custom easing returned a value that is not a finite number", 0)
        end

        return eased
    end

    userFunctions[checked] = true

    return make(checked)
end

-- Whether an easing function came from `VideState.easing`, so its result may not depend only on the progress.
const function isUserFunction(fn: unknown): boolean
    return userFunctions[fn] == true
end

return table.freeze({
    make = make,
    isCustom = isCustom,
    fromFunction = fromFunction,
    isUserFunction = isUserFunction,
})
