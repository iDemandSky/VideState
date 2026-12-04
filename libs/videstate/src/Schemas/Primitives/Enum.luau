const Types = require("../Core/Types")
const Helper = require("../Helper")

return function(...: string): Types.Schema<string>
    local enumValues = table.pack(...)

    Helper.assertMinimumCount(enumValues.n, 1, "Enum requires at least one string value")

    local allowedValues: { [string]: boolean } = {}
    local allowedValueList = {}

    for index = 1, enumValues.n do
        local value = enumValues[index]
        Helper.assertType(value, "string", "String", `Enum argument {index}`)

        allowedValues[value] = true
        table.insert(allowedValueList, string.format("%q", value))
    end

    return Helper.createSchemaWithSource<<string, nil, nil>>(
        "Enum",
        function(value: unknown): (boolean, any)
            local ok, checked = Helper.checkType(value, "string", "String")

            if not ok then
                return false, checked
            end

            if not allowedValues[checked] then
                return Helper.invalidValue(
                    `expected one of {table.concat(allowedValueList, ", ")}, got {string.format("%q", checked)}`
                )
            end

            return true, checked
        end,
        nil,
        nil
    )
end

