const Types = require("../Core/Types")
const Helper = require("../Helper")

return function(): Types.Schema<boolean>
    return Helper.createSchemaWithSource<<boolean, nil, nil>>(
        "Boolean",
        function(value: unknown): (boolean, any)
            return Helper.checkType(value, "boolean", "Boolean")
        end,
        nil,
        nil
    )
end

