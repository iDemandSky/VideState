-- Shared checks for the easings that a game makes itself.

const function isFiniteNumber(value: unknown): boolean
    if type(value) ~= "number" then
        return false
    end

    local isNotNaN = value == value
    local isNotInfinite = math.abs(value) ~= math.huge

    return isNotNaN and isNotInfinite
end

-- The most bounces that a spring or a bounce can have.
const MAX_BOUNCES = 10

-- The limits of an option that is a number. A limit is only allowed as a value when its `includes` is true.
type Range = {
    minimum: number,
    includesMinimum: boolean,
    maximum: number,
    includesMaximum: boolean,
}

-- Reads one option that is a number inside a range, and returns nil when the option is left out. The error level of 4
-- points at the user's call.
const function readNumber(value: unknown, message: string, range: Range): number?
    if value == nil then
        return nil
    end

    -- The type check comes first, because the range checks compare the value as a number.
    if type(value) ~= "number" then
        error(message, 4)
    end

    const isAboveMinimum = if range.includesMinimum then value >= range.minimum else value > range.minimum
    const isBelowMaximum = if range.includesMaximum then value <= range.maximum else value < range.maximum

    if not (isAboveMinimum and isBelowMaximum) then
        error(message, 4)
    end

    return value
end

return table.freeze({
    isFiniteNumber = isFiniteNumber,
    readNumber = readNumber,
    MAX_BOUNCES = MAX_BOUNCES,
})
