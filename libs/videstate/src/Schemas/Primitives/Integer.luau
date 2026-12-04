const Types = require("../Core/Types")
const Helper = require("../Helper")

export type IntegerOptions = {
    read min: number?,
    read max: number?,
}

return function(options: IntegerOptions?): Types.Schema<number>
    Helper.assertOptionsTable(options, "Integer")

    local min = if options then options.min else nil
    local max = if options then options.max else nil

    if min ~= nil then
        Helper.assertInteger(min, "Integer minimum")
    end
    if max ~= nil then
        Helper.assertInteger(max, "Integer maximum")
    end
    Helper.assertOrderedBounds(min, max, "Integer")

    return Helper.createSchemaWithSource<<number, nil, nil>>(
        "Integer",
        function(value: unknown): (boolean, any)
            local ok, checked = Helper.checkType(value, "number", "Integer")

            if not ok then
                return false, checked
            end

            local numberValue = checked

            local isFinite = Helper.isFinite(numberValue)
            local isWhole = numberValue % 1 == 0

            if not isFinite or not isWhole then
                return Helper.invalidValue(`expected a finite integer, got {numberValue}`)
            end

            local isBelowMinimum = min ~= nil and numberValue < min
            local isAboveMaximum = max ~= nil and numberValue > max

            if isBelowMinimum then
                return Helper.invalidValue(`expected an integer at least {min}, got {numberValue}`)
            end

            if isAboveMaximum then
                return Helper.invalidValue(`expected an integer at most {max}, got {numberValue}`)
            end

            return true, checked
        end,
        nil,
        nil
    )
end

