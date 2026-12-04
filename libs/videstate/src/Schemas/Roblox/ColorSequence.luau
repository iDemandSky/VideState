const Types = require("../Core/Types")
const Helper = require("../Helper")

return function(): Types.Schema<ColorSequence>
    return Helper.createSchemaWithSource<<ColorSequence, nil, nil>>(
        "ColorSequence",
        function(value: unknown): (boolean, any)
            return Helper.checkType(value, "ColorSequence", "ColorSequence")
        end,
        nil,
        nil
    )
end
