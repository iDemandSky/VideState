const Types = require("../Core/Types")
const Helper = require("../Helper")

return function(): Types.Schema<UDim>
    return Helper.createSchemaWithSource<<UDim, nil, nil>>(
        "UDim",
        function(value: unknown): (boolean, any)
            return Helper.checkType(value, "UDim", "UDim")
        end,
        nil,
        nil
    )
end

