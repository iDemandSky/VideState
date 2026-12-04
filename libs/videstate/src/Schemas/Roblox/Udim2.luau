const Types = require("../Core/Types")
const Helper = require("../Helper")

return function(): Types.Schema<UDim2>
    return Helper.createSchemaWithSource<<UDim2, nil, nil>>(
        "UDim2",
        function(value: unknown): (boolean, any)
            return Helper.checkType(value, "UDim2", "UDim2")
        end,
        nil,
        nil
    )
end

