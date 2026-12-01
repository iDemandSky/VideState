const Types = require("../Core/Types")
const Helper = require("../Helper")

export type StringOptions = {
    read maxLength: number?,
    read truncate: boolean?,
}

return function(options: StringOptions?): Types.Schema<string>
    Helper.assertOptionsTable(options, "String")

    local maxLength = if options then options.maxLength else nil
    local truncate = if options then options.truncate else nil

    if maxLength ~= nil then
        Helper.assertInteger(maxLength, "String maxLength", 0)
    end

    local isTruncateMissing = truncate == nil
    local isTruncateBoolean = type(truncate) == "boolean"

    if not (isTruncateMissing or isTruncateBoolean) then
        error("String truncate must be a boolean", 2)
    end

    return Helper.createSchemaWithSource<<string, nil, nil>>(
        "String",
        function(value: unknown): (boolean, any)
            local ok, checked = Helper.checkType(value, "string", "String")

            if not ok then
                return false, checked
            end

            if maxLength == nil then
                return true, checked
            end

            local stringValue = checked
            local length, invalidByte = utf8.len(stringValue)

            if length == nil then
                return Helper.invalidValue(`String contains invalid UTF-8 at byte {invalidByte}`)
            end

            if length <= maxLength then
                return true, checked
            end

            if not truncate then
                return Helper.invalidValue(
                    `expected a String no longer than {maxLength} code points, got {length}`
                )
            end

            local nextCodePoint = utf8.offset(stringValue, maxLength + 1)
            local truncated = if nextCodePoint
                then string.sub(stringValue, 1, nextCodePoint - 1)
                else stringValue

            return true, truncated
        end,
        nil,
        nil
    )
end

