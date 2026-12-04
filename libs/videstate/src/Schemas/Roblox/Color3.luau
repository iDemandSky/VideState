const Types = require("../Core/Types")
const Helper = require("../Helper")

return function(): Types.Schema<Color3>
    return Helper.createSchemaWithSource<<Color3, nil, nil>>(
        "Color3",
        function(value: unknown): (boolean, any)
            return Helper.checkType(value, "Color3", "Color3")
        end,
        nil,
        nil
    )
end

