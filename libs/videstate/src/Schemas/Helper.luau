const Vide = require("../../packages/roblox/Vide")
const Types = require("./Core/Types")
const Issue = require("./Core/Issue")
const Schema = require("./Core/Schema")

type Source<T> = Vide.Source<T>
type Validate = Types.Validate

const untrack = Vide.untrack

local helper = {}

const function isFunction(value: unknown): boolean
    return typeof(value) == "function"
end

function helper.formatTypeMismatch(expected: string, value: unknown): string
    return `expected {expected}, got {typeof(value)}`
end

-- Checks the Luau type of a value, in the form `_validate` returns.
function helper.checkType(value: unknown, expectedType: string, expectedName: string): (boolean, any)
    if typeof(value) ~= expectedType then
        return Issue.fail("invalid_type", helper.formatTypeMismatch(expectedName, value))
    end

    return true, value
end

-- A failed check with an `invalid_value` issue, in the form `_validate` returns.
function helper.invalidValue(message: string): (boolean, any)
    return Issue.fail("invalid_value", message)
end

function helper.isFinite(value: number): boolean
    local isNotNaN = value == value
    local isBelowInfinity = math.abs(value) < math.huge

    return isNotNaN and isBelowInfinity
end

function helper.decimalPlaces(value: number): number
    local representation = string.format("%.15g", value)
    local mantissa, exponentText = string.match(representation, "^([^eE]+)[eE]([+-]?%d+)$")
    local exponent = 0
    local fraction: string

    if mantissa then
        exponent = tonumber(exponentText) or 0
        fraction = string.match(mantissa, "%.(%d+)") or ""
    else
        fraction = string.match(representation, "%.(%d+)") or ""
    end

    return math.max(0, #fraction - exponent)
end

function helper.assertOptionsTable(options: unknown, name: string)
    local isMissing = options == nil
    local isTable = type(options) == "table"

    if not (isMissing or isTable) then
        error(`expected {name} options to be a table`, 3)
    end
end

function helper.assertFiniteOption(value: unknown, name: string)
    local isMissing = value == nil
    -- The number check comes first because `isFinite` only accepts a number.
    local isFiniteNumber = type(value) == "number" and helper.isFinite(value)

    if not (isMissing or isFiniteNumber) then
        error(`{name} must be finite`, 3)
    end
end

function helper.assertInteger(value: unknown, name: string, minimum: number?)
    local message = `{name} must be a finite integer{if minimum then ` greater than or equal to {minimum}` else ""}`

    if type(value) ~= "number" then
        error(message, 3)
    end

    local isFinite = helper.isFinite(value)
    local isWhole = value % 1 == 0
    local isAtLeastMinimum = minimum == nil or value >= minimum

    if not (isFinite and isWhole and isAtLeastMinimum) then
        error(message, 3)
    end
end

function helper.assertOrderedBounds(min: number?, max: number?, name: string)
    if min == nil then
        return
    end

    if max == nil then
        return
    end

    if not (min <= max) then
        error(`{name} minimum must not exceed maximum`, 3)
    end
end

function helper.assertMinimumCount(count: number, minimum: number, message: string)
    if not (count >= minimum) then
        error(message, 3)
    end
end

function helper.assertType(value: unknown, expectedType: string, expectedName: string, context: string)
    if typeof(value) ~= expectedType then
        error(`expected {context} to be {expectedName}, got {typeof(value)}`, 3)
    end
end

-- Reads a Vide source once, without tracking it, and checks its value. Reading it untracked means a check inside a user's effect does not subscribe that effect to the source, and no reactive scope is needed.
function helper.validateSource(source: Source<unknown>, validate: Validate): any
    if not isFunction(source) then
        error(`Expected a source function, got {typeof(source)}`, 2)
    end

    const ok, result = validate(untrack(source))

    if not ok then
        const message = if #result > 0
            then Issue.formatIssues(result)
            else "the parser rejected the value without a parse issue"

        error(`Failed to validate the source: {message}`, 2)
    end

    return result
end

-- Makes a schema that also accepts a Vide source, whose current value is checked with `validate`. A source whose value fails raises an error instead of returning issues.
function helper.createSchemaWithSource<T, S, M>(name: string, validate: Validate, shape: S, metadata: M): Types.Schema<T, S, M>
    return Schema.create<<T, S, M>>(name, function(value: any): (boolean, any)
        if isFunction(value) then
            return true, helper.validateSource(value, validate)
        end

        return validate(value)
    end, shape, metadata)
end

return table.freeze(helper)
